import Foundation
import UserNotifications

public enum NotificationAuthorizationState: Equatable {
    case notDetermined
    case denied
    case authorized
    case provisional
    case unknown
}

public final class NotificationScheduler {
    private let center: UNUserNotificationCenter
    private let planner: NotificationSchedulePlanner

    public init(
        center: UNUserNotificationCenter = .current(),
        planner: NotificationSchedulePlanner = NotificationSchedulePlanner()
    ) {
        self.center = center
        self.planner = planner
    }

    public func requestAuthorization() async -> NotificationAuthorizationState {
        let current = await authorizationState()

        guard current == .notDetermined else {
            return current
        }

        _ = try? await center.meeterRequestAuthorization(options: [.alert, .sound])
        return await authorizationState()
    }

    public func authorizationState() async -> NotificationAuthorizationState {
        let settings = await center.meeterNotificationSettings()
        return Self.mapAuthorizationStatus(settings.authorizationStatus)
    }

    public func syncNotifications(for meetings: [Meeting], now: Date = Date()) async throws {
        let plans = planner.plans(for: meetings, now: now)
        let pending = await center.meeterPendingNotificationRequests()
        let meeterPendingIDs = pending
            .map(\.identifier)
            .filter { $0.hasPrefix("meeter.") }

        if !meeterPendingIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: meeterPendingIDs)
        }

        for plan in plans {
            try await addNotification(for: plan)
        }
    }

    private func addNotification(for plan: NotificationPlan) async throws {
        let content = UNMutableNotificationContent()
        content.title = plan.title
        content.body = plan.body
        content.sound = .default
        content.userInfo = plan.userInfo

        let components = planner.calendar.dateComponents(
            [.calendar, .timeZone, .year, .month, .day, .hour, .minute, .second],
            from: plan.deliveryDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: plan.identifier,
            content: content,
            trigger: trigger
        )

        try await center.meeterAdd(request)
    }

    private static func mapAuthorizationStatus(_ status: UNAuthorizationStatus) -> NotificationAuthorizationState {
        switch status {
        case .notDetermined:
            return .notDetermined
        case .denied:
            return .denied
        case .authorized:
            return .authorized
        case .provisional:
            return .provisional
        @unknown default:
            return .unknown
        }
    }
}

private extension UNUserNotificationCenter {
    func meeterRequestAuthorization(options: UNAuthorizationOptions) async throws -> Bool {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Bool, Error>) in
            requestAuthorization(options: options) { granted, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(returning: granted)
                }
            }
        }
    }

    func meeterNotificationSettings() async -> UNNotificationSettings {
        await withCheckedContinuation { continuation in
            getNotificationSettings { settings in
                continuation.resume(returning: settings)
            }
        }
    }

    func meeterPendingNotificationRequests() async -> [UNNotificationRequest] {
        await withCheckedContinuation { continuation in
            getPendingNotificationRequests { requests in
                continuation.resume(returning: requests)
            }
        }
    }

    func meeterAdd(_ request: UNNotificationRequest) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            add(request) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }
}
