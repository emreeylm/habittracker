import SwiftUI

struct EditHabitSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var selectedIcon: String
    
    var onSave: (String, String) -> Void
    
    private let icons = ["💧", "📚", "🏃", "🧘", "🍎", "🛏️", "📝", "☀️", "✅", "🔥", "🎯", "🧠", "⌛️", "💻"]
    
    init(initialTitle: String, initialIcon: String, onSave: @escaping (String, String) -> Void) {
        _title = State(initialValue: initialTitle)
        _selectedIcon = State(initialValue: initialIcon)
        self.onSave = onSave
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Alışkanlığı Düzenle")
                .font(.title2).bold()
            
            TextField("Başlık", text: $title)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
                .onSubmit { save() }
            
            Text("İkon")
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
                Button("Kaydet") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding()
    }
    
    private func save() {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        onSave(t, selectedIcon)
        dismiss()
    }
}
