//
//  NotificationManager.swift
//  BuildingCoat
//
//  Thin wrapper over UNUserNotificationCenter for real local reminders.
//

import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    private let center = UNUserNotificationCenter.current()

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async { completion?(granted) }
        }
    }

    func authorizationStatus(_ completion: @escaping (UNAuthorizationStatus) -> Void) {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async { completion(settings.authorizationStatus) }
        }
    }

    /// Schedule a reminder item at its fire date.
    func schedule(_ r: ReminderItem) {
        requestAuthorization { granted in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = r.type.rawValue
            content.body = r.wallTitle.isEmpty ? "Building Coat reminder" : r.wallTitle
            content.sound = .default

            let comps: DateComponents
            let trigger: UNNotificationTrigger
            if r.repeats {
                comps = Calendar.current.dateComponents([.hour, .minute], from: r.fireDate)
                trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            } else {
                let interval = max(2, r.fireDate.timeIntervalSinceNow)
                trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            }
            let req = UNNotificationRequest(identifier: r.notificationID, content: content, trigger: trigger)
            self.center.add(req, withCompletionHandler: nil)
        }
    }

    /// Fire a notification when a coat finishes curing.
    func scheduleCureDone(wallTitle: String, coatName: String, fireDate: Date, id: String) {
        requestAuthorization { granted in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "\(coatName) is cured"
            content.body = "\(wallTitle): drying time is up — you can apply the next coat."
            content.sound = .default
            let interval = max(2, fireDate.timeIntervalSinceNow)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            let req = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
            self.center.add(req, withCompletionHandler: nil)
        }
    }

    func cancel(id: String) {
        center.removePendingNotificationRequests(withIdentifiers: [id])
    }
}
