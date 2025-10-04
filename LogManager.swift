import Foundation
import CoreData

final class LogManager {
    static let shared = LogManager()
    private init() {}

    private var cal: Calendar { Calendar.current }

    /// Belirli bir gün (startOfDay) için log oluşturur/günceller
    func set(habit: Habit, done: Bool, on date: Date = Date(), context: NSManagedObjectContext) {
        let day = cal.startOfDay(for: date)

        let req: NSFetchRequest<HabitLog> = HabitLog.fetchRequest()
        req.fetchLimit = 1
        req.predicate = NSPredicate(format: "habit == %@ AND date == %@", habit, day as NSDate)

        do {
            if let existing = try context.fetch(req).first {
                existing.done = done
            } else {
                let log = HabitLog(context: context)
                log.id = UUID()
                log.date = day
                log.done = done
                log.habit = habit
            }
            try context.save()
        } catch {
            print("Log set error: \(error.localizedDescription)")
        }
    }

    /// Bir alışkanlık için bugünden geriye doğru kesintisiz done==true gün sayısı (streak)
    func streak(for habit: Habit, maxDays: Int = 60, context: NSManagedObjectContext) -> Int {
        var count = 0
        for i in 0..<maxDays {
            guard let d = cal.date(byAdding: .day, value: -i, to: Date()) else { break }
            let day = cal.startOfDay(for: d)
            if hasDoneLog(habit: habit, on: day, context: context) {
                count += 1
            } else {
                break
            }
        }
        return count
    }

    private func hasDoneLog(habit: Habit, on day: Date, context: NSManagedObjectContext) -> Bool {
        let req: NSFetchRequest<HabitLog> = HabitLog.fetchRequest()
        req.fetchLimit = 1
        req.predicate = NSPredicate(format: "habit == %@ AND date == %@ AND done == YES", habit, day as NSDate)
        return (try? context.fetch(req).first) != nil
    }
}
