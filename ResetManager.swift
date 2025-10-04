import Foundation
import CoreData

final class ResetManager {
    static let shared = ResetManager()
    private init() {}

    private let lastResetKey = "lastResetDay" // UserDefaults anahtarı

    /// Gün değiştiyse, tüm Habit'lerde `isCompletedToday = false` yapar.
    func resetIfNeeded(context: NSManagedObjectContext) {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())

        // Son reset tarihi
        let lastResetDate = UserDefaults.standard.object(forKey: lastResetKey) as? Date

        // Eğer daha önce reset yapılmadıysa veya gün değiştiyse
        if lastResetDate == nil || calendar.compare(calendar.startOfDay(for: lastResetDate!), to: todayStart, toGranularity: .day) != .orderedSame {
            do {
                let fetch: NSFetchRequest<Habit> = Habit.fetchRequest()
                let habits = try context.fetch(fetch)
                for habit in habits {
                    habit.isCompletedToday = false
                }
                try context.save()
                UserDefaults.standard.set(todayStart, forKey: lastResetKey)
                // Debug log:
                print("✅ Günlük reset uygulandı: \(todayStart)")
            } catch {
                print("❌ Günlük reset sırasında hata: \(error.localizedDescription)")
            }
        }
    }
}
