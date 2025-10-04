import SwiftUI

struct ReminderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var time: Date
    
    let onSave: (Date) -> Void
    let onCancelAll: () -> Void
    
    init(initialTime: Date, onSave: @escaping (Date) -> Void, onCancelAll: @escaping () -> Void) {
        _time = State(initialValue: initialTime)
        self.onSave = onSave
        self.onCancelAll = onCancelAll
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Günlük Hatırlatma")
                .font(.title3).bold()
            
            DatePicker("Saat", selection: $time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
            
            HStack {
                Button("Hatırlatmayı Kapat") {
                    onCancelAll()
                    dismiss()
                }
                Spacer()
                Button("Kaydet") {
                    onSave(time)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding()
    }
}
