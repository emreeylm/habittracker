import SwiftUI

struct AddHabitSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title: String = ""
    @State private var selectedIcon: String = "✅"
    
    var onSave: (String, String) -> Void
    
    // Basit emoji seti
    private let icons = ["💧", "📚", "🏃", "🧘", "🍎", "🛏️", "📝", "☀️", "✅", "🔥", "🎯"]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Yeni Alışkanlık")
                .font(.title2).bold()
            
            TextField("Örn: 30 dk kitap oku", text: $title)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
                .onSubmit { save() }
            
            Text("Bir ikon seç:")
                .font(.subheadline)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(icons, id: \.self) { icon in
                        Text(icon)
                            .font(.system(size: 28))
                            .frame(width: 44, height: 44)
                            .background(selectedIcon == icon ? Color.blue.opacity(0.2) : Color.clear)
                            .cornerRadius(8)
                            .onTapGesture { selectedIcon = icon }
                    }
                }
                .padding(.vertical, 4)
            }
            
            HStack {
                Spacer()
                Button("İptal") { dismiss() }
                Button("Kaydet") {
                    save()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding()
    }
    
    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        onSave(trimmed, selectedIcon)
        dismiss()
    }
}
