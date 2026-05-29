import Foundation
import MeeterCore

struct MeetingFilterTests {
    private let now = Date(timeIntervalSince1970: 2_000)

    func run(_ suite: inout TestSuite) {
        testIncludesAttendeeEvents(&suite)
        testIncludesJoinLinkOnlyEvents(&suite)
        testExcludesNonMeetingCalendarBlocks(&suite)
        testExcludesAllDayCanceledDeclinedSubscribedAndReadOnlyEvents(&suite)
        testMarksCurrentMeetingBeforeNextFutureMeeting(&suite)
        testMarksNextFutureMeetingWhenNothingIsCurrent(&suite)
    }

    private func testIncludesAttendeeEvents(_ suite: inout TestSuite) {
        let meetings = MeetingFilter.meetings(from: [
            candidate(id: "attendee", hasAttendees: true, attendeeCount: 3)
        ], now: now)

        suite.expectEqual(meetings.map(\.id), ["attendee|calendar|2100"])
        suite.expectEqual(meetings.first?.attendeeCount, 3)
    }

    private func testIncludesJoinLinkOnlyEvents(_ suite: inout TestSuite) {
        let meetings = MeetingFilter.meetings(from: [
            candidate(
                id: "joinable",
                notes: "Join https://meet.google.com/abc-defg-hij"
            )
        ], now: now)

        suite.expectEqual(meetings.count, 1)
        suite.expectEqual(meetings.first?.joinURL?.host, "meet.google.com")
    }

    private func testExcludesNonMeetingCalendarBlocks(_ suite: inout TestSuite) {
        let meetings = MeetingFilter.meetings(from: [
            candidate(id: "focus")
        ], now: now)

        suite.expectTrue(meetings.isEmpty)
    }

    private func testExcludesAllDayCanceledDeclinedSubscribedAndReadOnlyEvents(_ suite: inout TestSuite) {
        let events = [
            candidate(id: "all-day", isAllDay: true, hasAttendees: true),
            candidate(id: "canceled", status: .canceled, hasAttendees: true),
            candidate(id: "declined", hasAttendees: true, currentUserParticipantStatus: .declined),
            candidate(id: "subscribed", calendarIsSubscribed: true, hasAttendees: true),
            candidate(id: "readonly", calendarAllowsContentModifications: false, hasAttendees: true)
        ]

        suite.expectTrue(MeetingFilter.meetings(from: events, now: now).isEmpty)
    }

    private func testMarksCurrentMeetingBeforeNextFutureMeeting(_ suite: inout TestSuite) {
        let events = [
            candidate(id: "future", start: 2_400, end: 2_700, hasAttendees: true),
            candidate(id: "current", start: 1_900, end: 2_300, hasAttendees: true)
        ]

        let meetings = MeetingFilter.meetings(from: events, now: now)

        suite.expectEqual(meetings.first(where: \.isNext)?.title, "current")
        suite.expectTrue(meetings.first(where: { $0.title == "current" })?.isCurrent == true)
    }

    private func testMarksNextFutureMeetingWhenNothingIsCurrent(_ suite: inout TestSuite) {
        let events = [
            candidate(id: "later", start: 2_800, end: 3_000, hasAttendees: true),
            candidate(id: "sooner", start: 2_200, end: 2_500, hasAttendees: true)
        ]

        let meetings = MeetingFilter.meetings(from: events, now: now)

        suite.expectEqual(meetings.first(where: \.isNext)?.title, "sooner")
    }

    private func candidate(
        id: String,
        start: TimeInterval = 2_100,
        end: TimeInterval = 2_400,
        isAllDay: Bool = false,
        status: EventStatus = .confirmed,
        calendarAllowsContentModifications: Bool = true,
        calendarIsSubscribed: Bool = false,
        hasAttendees: Bool = false,
        attendeeCount: Int = 0,
        currentUserParticipantStatus: ParticipantStatus? = nil,
        explicitURL: URL? = nil,
        location: String? = nil,
        notes: String? = nil
    ) -> EventCandidate {
        EventCandidate(
            id: id,
            calendarIdentifier: "calendar",
            title: id,
            calendarTitle: "Work",
            startDate: Date(timeIntervalSince1970: start),
            endDate: Date(timeIntervalSince1970: end),
            isAllDay: isAllDay,
            status: status,
            calendarAllowsContentModifications: calendarAllowsContentModifications,
            calendarIsSubscribed: calendarIsSubscribed,
            hasAttendees: hasAttendees,
            attendeeCount: attendeeCount,
            currentUserParticipantStatus: currentUserParticipantStatus,
            explicitURL: explicitURL,
            location: location,
            notes: notes
        )
    }
}
