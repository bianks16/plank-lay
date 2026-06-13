import Foundation
import UserNotifications

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var isAuthorized = false

    init() { refreshStatus() }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = (settings.authorizationStatus == .authorized
                                     || settings.authorizationStatus == .provisional)
            }
        }
    }

    func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.isAuthorized = granted
                completion?(granted)
            }
        }
    }

    // MARK: - Generic reminder scheduling (drives the ReminderItem list)

    func schedule(_ reminder: ReminderItem) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminder.notificationID])
        guard reminder.isEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = reminder.title.isEmpty ? "Plank Lay" : reminder.title
        content.body = reminder.body.isEmpty ? reminder.kind.defaultBody : reminder.body
        content.sound = .default

        let trigger: UNNotificationTrigger
        if reminder.repeatsDaily {
            var comps = DateComponents()
            comps.hour = reminder.hour
            comps.minute = reminder.minute
            trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        } else {
            let interval = reminder.fireDate.timeIntervalSinceNow
            guard interval > 1 else { return }
            trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        }
        center.add(UNNotificationRequest(identifier: reminder.notificationID, content: content, trigger: trigger))
    }

    func cancel(_ reminder: ReminderItem) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [reminder.notificationID])
    }

    func cancel(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    // MARK: - Acclimation one-shot (scheduled from the room's acclimation screen)

    func scheduleAcclimation(roomID: UUID, roomName: String, fireDate: Date) {
        let id = "planklay.acclimation.\(roomID.uuidString)"
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        let interval = fireDate.timeIntervalSinceNow
        guard interval > 1 else { return }

        let content = UNMutableNotificationContent()
        content.title = "\(roomName): boards acclimated"
        content.body = "The boards have rested long enough — you can start laying."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    func cancelAcclimation(roomID: UUID) {
        cancel(id: "planklay.acclimation.\(roomID.uuidString)")
    }

    // MARK: - Test

    func sendTest() {
        let content = UNMutableNotificationContent()
        content.title = "Plank Lay"
        content.body = "Notifications are on — we'll nudge you about acclimation and gaps."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger))
    }
}
