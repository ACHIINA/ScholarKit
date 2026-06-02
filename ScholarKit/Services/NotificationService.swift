import Foundation
import UserNotifications

struct NotificationService {

    // MARK: - Permission

    @discardableResult
    static func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    // MARK: - Schedule

    static func scheduleTaskDeadline(task: ResearchTask) async {
        guard let deadline = task.deadline else { return }

        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized else { return }

        // 1日前 8:00
        if let oneDayBefore = Calendar.current.date(byAdding: .day, value: -1, to: deadline) {
            let trigger = triggerAt8AM(for: oneDayBefore)
            let content = makeContent(
                title: "タスク締切 1日前",
                body: "\(task.title) の締切は明日です"
            )
            let request = UNNotificationRequest(
                identifier: "task-\(task.id)-1day",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }

        // 当日 8:00
        let todayTrigger = triggerAt8AM(for: deadline)
        let todayContent = makeContent(
            title: "タスク締切 当日",
            body: "\(task.title) の締切は今日です"
        )
        let todayRequest = UNNotificationRequest(
            identifier: "task-\(task.id)-today",
            content: todayContent,
            trigger: todayTrigger
        )
        try? await center.add(todayRequest)
    }

    // MARK: - Cancel

    static func cancelTaskNotifications(taskId: UUID) {
        let identifiers = [
            "task-\(taskId)-1day",
            "task-\(taskId)-today"
        ]
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    // MARK: - Helpers

    private static func triggerAt8AM(for date: Date) -> UNCalendarNotificationTrigger {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        components.hour = 8
        components.minute = 0
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    private static func makeContent(title: String, body: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        return content
    }
}
