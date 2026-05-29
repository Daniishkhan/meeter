import EventKit
import Foundation

public enum CalendarServiceError: LocalizedError {
    case accessDenied(CalendarAccessState)

    public var errorDescription: String? {
        switch self {
        case .accessDenied(let state):
            return "Calendar access is \(state)."
        }
    }
}

public final class CalendarService {
    private let eventStore: EKEventStore
    private let calendar: Foundation.Calendar

    public init(eventStore: EKEventStore = EKEventStore(), calendar: Foundation.Calendar = .current) {
        self.eventStore = eventStore
        self.calendar = calendar
    }

    public func requestAccess() async throws -> CalendarAccessState {
        let status = Self.currentAccessState()

        guard status == .notDetermined else {
            return status
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            eventStore.requestFullAccessToEvents { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }

        return Self.currentAccessState()
    }

    public func fetchTodayMeetings(now: Date = Date()) throws -> [Meeting] {
        let status = Self.currentAccessState()
        guard status.canReadEvents else {
            throw CalendarServiceError.accessDenied(status)
        }

        let startOfDay = calendar.startOfDay(for: now)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            return []
        }

        let calendars = eventStore
            .calendars(for: .event)
            .filter { $0.allowsContentModifications && !$0.isSubscribed }

        let predicate = eventStore.predicateForEvents(
            withStart: startOfDay,
            end: endOfDay,
            calendars: calendars
        )

        let candidates = eventStore
            .events(matching: predicate)
            .map(makeCandidate(from:))

        return MeetingFilter.meetings(from: candidates, now: now)
    }

    public static func currentAccessState() -> CalendarAccessState {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .notDetermined:
            return .notDetermined
        case .restricted:
            return .restricted
        case .denied:
            return .denied
        case .fullAccess:
            return .fullAccess
        case .writeOnly:
            return .writeOnly
        @unknown default:
            return .unknown
        }
    }

    private func makeCandidate(from event: EKEvent) -> EventCandidate {
        let attendees = event.attendees ?? []
        let currentUserStatus = attendees
            .first(where: { $0.isCurrentUser })
            .map { Self.mapParticipantStatus($0.participantStatus) }

        let eventIdentifier = event.eventIdentifier ?? event.calendarItemIdentifier
        let externalIdentifier = event.calendarItemExternalIdentifier

        return EventCandidate(
            id: eventIdentifier,
            externalID: externalIdentifier,
            calendarIdentifier: event.calendar.calendarIdentifier,
            title: event.title ?? "",
            calendarTitle: event.calendar.title,
            calendarColor: CalendarColor(nsColor: event.calendar.color),
            startDate: event.startDate,
            endDate: event.endDate,
            isAllDay: event.isAllDay,
            status: Self.mapEventStatus(event.status),
            calendarAllowsContentModifications: event.calendar.allowsContentModifications,
            calendarIsSubscribed: event.calendar.isSubscribed,
            hasAttendees: event.hasAttendees,
            attendeeCount: attendees.count,
            currentUserParticipantStatus: currentUserStatus,
            explicitURL: event.url,
            location: event.location,
            notes: event.notes
        )
    }

    private static func mapEventStatus(_ status: EKEventStatus) -> EventStatus {
        switch status {
        case .none:
            return .none
        case .confirmed:
            return .confirmed
        case .tentative:
            return .tentative
        case .canceled:
            return .canceled
        @unknown default:
            return .none
        }
    }

    private static func mapParticipantStatus(_ status: EKParticipantStatus) -> ParticipantStatus {
        switch status {
        case .unknown:
            return .unknown
        case .pending:
            return .pending
        case .accepted:
            return .accepted
        case .declined:
            return .declined
        case .tentative:
            return .tentative
        case .delegated:
            return .delegated
        case .completed:
            return .completed
        case .inProcess:
            return .inProcess
        @unknown default:
            return .unknown
        }
    }
}
