import Foundation
import MeeterCore

struct NotificationSchedulePlannerTests {
    func run(_ suite: inout TestSuite) {
        testSchedulesTenMinuteAndStartNotifications(&suite)
        testSkipsReminderWhenLeadTimeAlreadyPassed(&suite)
        testSkipsPastMeetings(&suite)
        testNotificationIdentifiersAreStable(&suite)
    }

    private func testSchedulesTenMinuteAndStartNotifications(_ suite: inout TestSuite) {
        let now = Date(timeIntervalSince1970: 1_000)
        let meeting = makeMeeting(id: "meeting-a", start: 1_900, end: 2_200)
        let planner = NotificationSchedulePlanner(reminderLeadTime: 600)

        let plans = planner.plans(for: [meeting], now: now)

        suite.expectEqual(plans.map(\.kind), [.reminder, .start])
        suite.expectEqual(plans.map(\.deliveryDate), [
            Date(timeIntervalSince1970: 1_300),
            Date(timeIntervalSince1970: 1_900)
        ])
        suite.expectEqual(plans.first?.userInfo["joinURL"], "https://meet.google.com/abc-defg-hij")
    }

    private func testSkipsReminderWhenLeadTimeAlreadyPassed(_ suite: inout TestSuite) {
        let now = Date(timeIntervalSince1970: 1_500)
        let meeting = makeMeeting(id: "meeting-b", start: 1_900, end: 2_200)
        let planner = NotificationSchedulePlanner(reminderLeadTime: 600)

        let plans = planner.plans(for: [meeting], now: now)

        suite.expectEqual(plans.map(\.kind), [.start])
    }

    private func testSkipsPastMeetings(_ suite: inout TestSuite) {
        let now = Date(timeIntervalSince1970: 2_500)
        let meeting = makeMeeting(id: "meeting-c", start: 1_900, end: 2_200)
        let planner = NotificationSchedulePlanner(reminderLeadTime: 600)

        suite.expectTrue(planner.plans(for: [meeting], now: now).isEmpty)
    }

    private func testNotificationIdentifiersAreStable(_ suite: inout TestSuite) {
        let planner = NotificationSchedulePlanner()

        suite.expectEqual(
            planner.identifier(for: .reminder, meetingID: "same-meeting"),
            planner.identifier(for: .reminder, meetingID: "same-meeting")
        )
        suite.expectNotEqual(
            planner.identifier(for: .reminder, meetingID: "same-meeting"),
            planner.identifier(for: .start, meetingID: "same-meeting")
        )
    }

    private func makeMeeting(id: String, start: TimeInterval, end: TimeInterval) -> Meeting {
        Meeting(
            id: id,
            title: "Design Review",
            calendarTitle: "Work",
            calendarColor: .fallback,
            startDate: Date(timeIntervalSince1970: start),
            endDate: Date(timeIntervalSince1970: end),
            joinURL: URL(string: "https://meet.google.com/abc-defg-hij"),
            location: nil,
            attendeeCount: 4,
            isCurrent: false,
            isNext: false
        )
    }
}
