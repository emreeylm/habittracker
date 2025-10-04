import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    // 1) Kullanıcıdan bildirim izni iste
    func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                completion?(granted)
            }
        }
    }

    // 2) Günlük hatırlatma planla (ör: her gün 09:00)
    func scheduleDailyReminder(hour: Int, minute: Int, identifier: String = "daily_habit_reminder") {
        // Eski bekleyen hatırlatmayı kaldır (aynı kimlik varsa çakışmasın)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = "Alışkanlık Hatırlatma"
        content.body  = "Bugünkü alışkanlıklarını tamamladın mı?"
        content.sound = .default

        var date = DateComponents()
        date.hour = hour
        date.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Bildirim planlama hatası: \(error)")
            }
        }
    }

    // 3) Tüm bekleyen hatırlatmaları iptal et
    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    // (Opsiyonel) Debug için: bekleyenleri listele
    func printPending() {
        UNUserNotificationCenter.current().getPendingNotificationRequests { reqs in
            print("Pending notifications:", reqs.map { $0.identifier })
        }
    }
}
