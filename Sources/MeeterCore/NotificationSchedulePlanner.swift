import Foundation

public enum NotificationKind: String, Equatable {
    case reminder
    case start
}

public struct NotificationPlan: Equatable {
    public var identifier: String
    public var kind: NotificationKind
    public var meetingID: String
    public var deliveryDate: Date
    public var title: String
    public var body: String
    public var userInfo: [String: String]
}

public struct NotificationSchedulePlanner {
    public var reminderLeadTime: TimeInterval
    public var calendar: Calendar

    public init(reminderLeadTime: TimeInterval = 10 * 60, calendar: Calendar = .current) {
        self.reminderLeadTime = reminderLeadTime
        self.calendar = calendar
    }

    public func plans(for meetings: [Meeting], now: Date = Date()) -> [NotificationPlan] {
        meetings.flatMap { meeting -> [NotificationPlan] in
            var plans: [NotificationPlan] = []
            let reminderDate = meeting.startDate.addingTimeInterval(-reminderLeadTime)

            if reminderDate > now {
                plans.append(makePlan(
                    kind: .reminder,
                    meeting: meeting,
                    deliveryDate: reminderDate,
                    body: "Starts in 10 minutes"
                ))
            }

            if meeting.startDate > now {
                plans.append(makePlan(
                    kind: .start,
                    meeting: meeting,
                    deliveryDate: meeting.startDate,
                    body: "Starting now"
                ))
            }

            return plans
        }
    }

    public func identifier(for kind: NotificationKind, meetingID: String) -> String {
        "meeter.\(kind.rawValue).\(Self.fnv1a64(meetingID))"
    }

    private func makePlan(
        kind: NotificationKind,
        meeting: Meeting,
        deliveryDate: Date,
        body: String
    ) -> NotificationPlan {
        var userInfo = [
            "meetingID": meeting.id,
            "kind": kind.rawValue
        ]

        if let joinURL = meeting.joinURL {
            userInfo["joinURL"] = joinURL.absoluteString
        }

        return NotificationPlan(
            identifier: identifier(for: kind, meetingID: meeting.id),
            kind: kind,
            meetingID: meeting.id,
            deliveryDate: deliveryDate,
            title: meeting.title,
            body: body,
            userInfo: userInfo
        )
    }

    private static func fnv1a64(_ value: String) -> String {
        var hash: UInt64 = 0xcbf29ce484222325
        let prime: UInt64 = 0x100000001b3

        for byte in value.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* prime
        }

        return String(hash, radix: 16)
    }
}
