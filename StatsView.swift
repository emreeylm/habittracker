import SwiftUI
import Charts
import CoreData

struct StatsView: View {
    @Environment(\.managedObjectContext) private var viewContext

    // Tüm alışkanlıklar (streak listesi için)
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Habit.createdAt, ascending: true)],
        animation: .default
    )
    private var habits: FetchedResults<Habit>

    // Son 60 günün loglarını çek (7/30 gün için yeter)
    @FetchRequest private var logs: FetchedResults<HabitLog>

    @State private var rangeDays: Int = 7

    init() {
        let cal = Calendar.current
        let start = cal.startOfDay(for: cal.date(byAdding: .day, value: -60, to: Date())!)
        _logs = FetchRequest(
            entity: HabitLog.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \HabitLog.date, ascending: true)],
            predicate: NSPredicate(format: "date >= %@", start as NSDate),
            animation: .default
        )
    }

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Aralık", selection: $rangeDays) {
                    Text("7 Gün").tag(7)
                    Text("30 Gün").tag(30)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Toplam tamamlanma grafiği (tüm alışkanlıkların toplamı)
                let series = dailyTotals(days: rangeDays)
                Chart(series) { point in
                    BarMark(
                        x: .value("Gün", point.date, unit: .day),
                        y: .value("Tamamlananlar", point.count)
                    )
                }
                .frame(height: 240)
                .padding(.horizontal)

                // Streak listesi
                List {
                    Section("Streak (üst üste gün)") {
                        ForEach(habits) { habit in
                            HStack {
                                Text(habit.icon ?? "✨")
                                Text(habit.title ?? "Adsız")
                                Spacer()
                                Text("\(LogManager.shared.streak(for: habit, context: viewContext))")
                                    .bold()
                            }
                        }
                    }
                }
            }
            .navigationTitle("İstatistikler")
        }
    }

    // MARK: - Aggregation

    private func dailyTotals(days: Int) -> [DayCount] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        guard let start = cal.date(byAdding: .day, value: -(days - 1), to: today) else { return [] }

        // Gün -> 0 başlangıç değeri
        var map: [Date: Int] = [:]
        var cursor = start
        while cursor <= today {
            map[cursor] = 0
            guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }

        // Loglardan sayım (done == true olanlar)
        for log in logs {
            guard let d = log.date else { continue }
            let day = cal.startOfDay(for: d)
            if day >= start && day <= today && log.done {
                map[day, default: 0] += 1
            }
        }

        // Tarihe göre sıralı dizi
        return map.keys.sorted().map { DayCount(date: $0, count: map[$0] ?? 0) }
    }

    private struct DayCount: Identifiable {
        let date: Date
        let count: Int
        var id: Date { date }
    }
}
