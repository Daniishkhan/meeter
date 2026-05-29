import Foundation

public enum MeetingFilter {
    public static func meetings(from candidates: [EventCandidate], now: Date = Date()) -> [Meeting] {
        let filtered = candidates
            .compactMap { meeting(from: $0, now: now) }
            .sorted {
                if $0.startDate == $1.startDate {
                    return $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
                }
                return $0.startDate < $1.startDate
            }

        return markNextMeeting(in: filtered, now: now)
    }

    public static func meeting(from candidate: EventCandidate, now: Date = Date()) -> Meeting? {
        guard candidate.calendarAllowsContentModifications else {
            return nil
        }

        guard !candidate.calendarIsSubscribed else {
            return nil
        }

        guard !candidate.isAllDay else {
            return nil
        }

        guard candidate.status != .canceled else {
            return nil
        }

        guard candidate.endDate > candidate.startDate else {
            return nil
        }

        guard candidate.currentUserParticipantStatus != .declined else {
            return nil
        }

        let joinURL = MeetingLinkExtractor.extract(
            explicitURL: candidate.explicitURL,
            location: candidate.location,
            notes: candidate.notes
        )
        let hasAttendees = candidate.hasAttendees || candidate.attendeeCount > 0

        guard hasAttendees || joinURL != nil else {
            return nil
        }

        let stableID = [
            candidate.externalID,
            candidate.id,
            candidate.calendarIdentifier,
            String(Int(candidate.startDate.timeIntervalSince1970))
        ]
            .compactMap { $0 }
            .joined(separator: "|")

        let title = candidate.title.trimmingCharacters(in: .whitespacesAndNewlines)

        return Meeting(
            id: stableID,
            title: title.isEmpty ? "Untitled Meeting" : title,
            calendarTitle: candidate.calendarTitle,
            calendarColor: candidate.calendarColor,
            startDate: candidate.startDate,
            endDate: candidate.endDate,
            joinURL: joinURL,
            location: candidate.location,
            attendeeCount: candidate.attendeeCount,
            isCurrent: candidate.startDate <= now && now < candidate.endDate,
            isNext: false
        )
    }

    private static func markNextMeeting(in meetings: [Meeting], now: Date) -> [Meeting] {
        var marked = meetings
        let nextIndex = marked.firstIndex(where: { $0.isCurrent })
            ?? marked.firstIndex(where: { $0.startDate > now })

        guard let nextIndex else {
            return marked
        }

        marked[nextIndex].isNext = true
        return marked
    }
}
