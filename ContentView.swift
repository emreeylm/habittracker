import SwiftUI
import CoreData

// MARK: - ContentView

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Habit.createdAt, ascending: true)],
        animation: .default
    )
    private var habits: FetchedResults<Habit>
    
    @State private var showingAddHabit = false
    @State private var showingReminderSheet = false
    @State private var showingStatsSheet = false
    
    // .sheet(item:) için Optional Identifiable
    @State private var editingHabit: Habit? = nil
    
    @State private var reminderTime: Date = {
        var comps = DateComponents(); comps.hour = 9; comps.minute = 0
        return Calendar.current.date(from: comps) ?? Date()
    }()
    @State private var errorMessage: String?
    
    // UI
    @State private var searchText: String = ""
    @State private var filter: HabitFilter = .all
    @State private var sort: HabitSort = .byDateAsc
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    SummaryHeaderView(
                        completedCount: completedCount,
                        totalCount: totalCount
                    )
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
                    
                    FilterSortBar(filter: $filter, sort: $sort)
                        .padding(.horizontal)
                        .padding(.bottom, 6)
                    
                    if displayedHabits.isEmpty {
                        Spacer(minLength: 24)
                        EmptyStateView()
                        Spacer()
                    } else {
                        List {
                            ForEach(displayedHabits) { habit in
                                HabitRowCard(
                                    habit: habit,
                                    accent: colorForHabit(habit),
                                    onToggle: { toggleHabit(habit) }
                                )
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    // TAMAMLA / GERİ AL
                                    Button {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                            toggleHabit(habit)
                                        }
                                    } label: {
                                        Text(habit.isCompletedToday ? "Geri Al" : "Tamamla")
                                    }
                                    .tint(.green)
                                    
                                    // DÜZENLE
                                    Button {
                                        editingHabit = habit   // ✅ sadece bunu ayarla, sheet otomatik açılır
                                    } label: {
                                        Text("Düzenle")
                                    }
                                    .tint(.orange)
                                    
                                    // SİL
                                    Button(role: .destructive) {
                                        deleteHabit(habit)
                                    } label: {
                                        Text("Sil")
                                    }
                                }
                            }
                        }
                        .listStyle(.plain)
                    }
                }
            }
            .navigationTitle("Alışkanlıklarım")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    HStack(spacing: 14) {
                        if !habits.isEmpty { EditButton() }
                        Button { showingReminderSheet = true } label: {
                            Image(systemName: "bell")
                        }
                        Button { showingStatsSheet = true } label: {
                            Image(systemName: "chart.bar.fill")
                        }
                        .accessibilityLabel("İstatistikler")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showingAddHabit = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.blue)
                    }
                    .accessibilityLabel("Yeni alışkanlık ekle")
                }
            }
            // Yeni alışkanlık
            .sheet(isPresented: $showingAddHabit) {
                AddHabitSheet { title, icon in
                    addHabit(title: title, icon: icon)
                }
                .presentationDetents([.height(320), .medium])
            }
            // Düzenle — .sheet(item:) ile (boş ekran sorununu çözer)
            .sheet(item: $editingHabit) { habit in
                EditHabitSheet(
                    initialTitle: habit.title ?? "",
                    initialIcon: habit.icon ?? "✨",
                    onSave: { newTitle, newIcon in
                        updateHabit(habit, title: newTitle, icon: newIcon)
                    }
                )
                .presentationDetents([.height(320), .medium])
            }
            // Hatırlatma
            .sheet(isPresented: $showingReminderSheet) {
                ReminderSheet(
                    initialTime: reminderTime,
                    onSave: { newTime in
                        reminderTime = newTime
                        let comps = Calendar.current.dateComponents([.hour, .minute], from: newTime)
                        NotificationManager.shared.requestAuthorization { granted in
                            if granted {
                                NotificationManager.shared.scheduleDailyReminder(
                                    hour: comps.hour ?? 9,
                                    minute: comps.minute ?? 0
                                )
                            } else {
                                errorMessage = "Bildirim izni verilmedi. Ayarlar > Bildirimler'den açabilirsin."
                            }
                        }
                    },
                    onCancelAll: {
                        NotificationManager.shared.cancelAll()
                    }
                )
                .presentationDetents([.height(260)])
            }
            // İstatistikler
            .sheet(isPresented: $showingStatsSheet) {
                StatsView()
            }
            // Hata uyarısı
            .alert("Hata", isPresented: .constant(errorMessage != nil), actions: {
                Button("Tamam") { errorMessage = nil }
            }, message: {
                Text(errorMessage ?? "")
            })
            // Arama
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Alışkanlık ara")
        }
        .onAppear {
            ResetManager.shared.resetIfNeeded(context: viewContext)
        }
    }
    
    // MARK: - Derived
    
    private var totalCount: Int { habits.count }
    private var completedCount: Int { habits.filter { $0.isCompletedToday }.count }
    
    private var displayedHabits: [Habit] {
        var list = Array(habits)
        // Filter
        switch filter {
        case .all: break
        case .active: list = list.filter { !$0.isCompletedToday }
        case .done: list = list.filter { $0.isCompletedToday }
        }
        // Search
        if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let q = searchText.lowercased()
            list = list.filter { ($0.title ?? "").lowercased().contains(q) }
        }
        // Sort
        switch sort {
        case .byDateAsc:
            list.sort { ($0.createdAt ?? .distantPast) < ($1.createdAt ?? .distantPast) }
        case .byDateDesc:
            list.sort { ($0.createdAt ?? .distantPast) > ($1.createdAt ?? .distantPast) }
        case .byTitleAsc:
            list.sort { ($0.title ?? "") < ($1.title ?? "") }
        case .byTitleDesc:
            list.sort { ($0.title ?? "") > ($1.title ?? "") }
        }
        return list
    }
    
    // MARK: - Actions
    
    private func addHabit(title: String, icon: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = "Lütfen geçerli bir başlık gir."
            return
        }
        let newHabit = Habit(context: viewContext)
        newHabit.id = UUID()
        newHabit.title = trimmed
        newHabit.icon = icon
        newHabit.createdAt = Date()
        newHabit.isCompletedToday = false
        saveContext()
    }
    
    private func updateHabit(_ habit: Habit, title: String, icon: String) {
        habit.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        habit.icon = icon
        saveContext()
    }
    
    private func toggleHabit(_ habit: Habit) {
        habit.isCompletedToday.toggle()
        LogManager.shared.set(habit: habit, done: habit.isCompletedToday, context: viewContext)
        saveContext()
    }
    
    private func deleteHabit(_ habit: Habit) {
        withAnimation {
            viewContext.delete(habit)
            saveContext()
        }
    }
    
    private func saveContext() {
        do { try viewContext.save() }
        catch { errorMessage = error.localizedDescription }
    }
    
    // MARK: - Utils
    
    private func colorForHabit(_ habit: Habit) -> Color {
        let palette: [Color] = [.blue, .purple, .teal, .orange, .pink, .indigo, .green]
        let key = (habit.title ?? "").hashValue
        let idx = abs(key) % palette.count
        return palette[idx]
    }
}

// MARK: - Header

private struct SummaryHeaderView: View {
    let completedCount: Int
    let totalCount: Int
    
    private var progress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Bugün")
                    .font(.title2).bold()
                Spacer()
                Text(Date(), style: .date)
                    .foregroundColor(.secondary)
                    .font(.subheadline)
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(completedCount)/\(totalCount) tamamlandı")
                        .font(.subheadline).bold()
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                GradientProgressBar(progress: progress)
                    .frame(height: 10)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .animation(.easeInOut(duration: 0.25), value: progress)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white)
                    .shadow(color: .gray.opacity(0.15), radius: 6, x: 0, y: 3)
            )
        }
    }
}

private struct GradientProgressBar: View {
    let progress: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Color(.systemGray5)
                LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                    .frame(width: max(0, min(geo.size.width * progress, geo.size.width)))
            }
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }
}

// MARK: - Filter & Sort

private enum HabitFilter: String, CaseIterable, Identifiable {
    case all = "Tümü"
    case active = "Aktif"
    case done = "Tamamlanan"
    var id: String { rawValue }
}

private enum HabitSort: String, CaseIterable, Identifiable {
    case byDateAsc = "Tarihe göre ↑"
    case byDateDesc = "Tarihe göre ↓"
    case byTitleAsc = "Ada göre A→Z"
    case byTitleDesc = "Ada göre Z→A"
    var id: String { rawValue }
}

private struct FilterSortBar: View {
    @Binding var filter: HabitFilter
    @Binding var sort: HabitSort
    
    var body: some View {
        HStack {
            Picker("Filtre", selection: $filter) {
                ForEach(HabitFilter.allCases) { f in
                    Text(f.rawValue).tag(f)
                }
            }
            .pickerStyle(.segmented)
            
            Menu {
                ForEach(HabitSort.allCases) { s in
                    Button {
                        sort = s
                    } label: {
                        Label(s.rawValue, systemImage: s == sort ? "checkmark" : "")
                    }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down.circle.fill")
                    .font(.title3)
            }
            .padding(.leading, 6)
        }
    }
}

// MARK: - Row Card

private struct HabitRowCard: View {
    let habit: Habit
    let accent: Color
    let onToggle: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(accent.opacity(0.2))
                .frame(width: 8)
            
            Text(habit.icon ?? "✨")
                .font(.system(size: 26))
            
            VStack(alignment: .leading, spacing: 6) {
                Text(habit.title ?? "Adsız")
                    .font(.headline)
                if let date = habit.createdAt {
                    Text("Oluşturulma: \(date, formatter: dateFormatter)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            Button {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                    onToggle()
                }
            } label: {
                Image(systemName: habit.isCompletedToday ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(habit.isCompletedToday ? .green : .gray)
                    .font(.system(size: 28))
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white)
                .shadow(color: .gray.opacity(0.15), radius: 6, x: 0, y: 3)
        )
        .padding(.vertical, 4)
    }
}

// MARK: - Empty

private struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            Text("Henüz alışkanlık eklenmedi")
                .font(.headline)
                .foregroundColor(.gray)
            Text("Yeni bir alışkanlık eklemek için + butonuna tıkla")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .multilineTextAlignment(.center)
        .padding()
    }
}

// MARK: - Date Formatter

let dateFormatter: DateFormatter = {
    let df = DateFormatter()
    df.dateStyle = .short
    df.timeStyle = .short
    return df
}()
