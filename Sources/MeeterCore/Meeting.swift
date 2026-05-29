import Foundation

#if canImport(AppKit)
import AppKit
#endif

public struct CalendarColor: Codable, Equatable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    public static let fallback = CalendarColor(red: 0.12, green: 0.44, blue: 0.92)

    #if canImport(AppKit)
    public init(nsColor: NSColor?) {
        guard
            let nsColor,
            let color = nsColor.usingColorSpace(.sRGB)
        else {
            self = .fallback
            return
        }

        self.init(
            red: Double(color.redComponent),
            green: Double(color.greenComponent),
            blue: Double(color.blueComponent),
            alpha: Double(color.alphaComponent)
        )
    }
    #endif
}

public enum CalendarAccessState: Equatable {
    case notDetermined
    case restricted
    case denied
    case fullAccess
    case writeOnly
    case unknown

    public var canReadEvents: Bool {
        self == .fullAccess
    }
}

public enum EventStatus: Equatable {
    case none
    case confirmed
    case tentative
    case canceled
}

public enum ParticipantStatus: Equatable {
    case unknown
    case pending
    case accepted
    case declined
    case tentative
    case delegated
    case completed
    case inProcess
}

public struct Meeting: Identifiable, Equatable {
    public var id: String
    public var title: String
    public var calendarTitle: String
    public var calendarColor: CalendarColor
    public var startDate: Date
    public var endDate: Date
    public var joinURL: URL?
    public var location: String?
    public var attendeeCount: Int
    public var isCurrent: Bool
    public var isNext: Bool

    public init(
        id: String,
        title: String,
        calendarTitle: String,
        calendarColor: CalendarColor,
        startDate: Date,
        endDate: Date,
        joinURL: URL?,
        location: String?,
        attendeeCount: Int,
        isCurrent: Bool,
        isNext: Bool
    ) {
        self.id = id
        self.title = title
        self.calendarTitle = calendarTitle
        self.calendarColor = calendarColor
        self.startDate = startDate
        self.endDate = endDate
        self.joinURL = joinURL
        self.location = location
        self.attendeeCount = attendeeCount
        self.isCurrent = isCurrent
        self.isNext = isNext
    }
}

public struct EventCandidate: Equatable {
    public var id: String
    public var externalID: String?
    public var calendarIdentifier: String
    public var title: String
    public var calendarTitle: String
    public var calendarColor: CalendarColor
    public var startDate: Date
    public var endDate: Date
    public var isAllDay: Bool
    public var status: EventStatus
    public var calendarAllowsContentModifications: Bool
    public var calendarIsSubscribed: Bool
    public var hasAttendees: Bool
    public var attendeeCount: Int
    public var currentUserParticipantStatus: ParticipantStatus?
    public var explicitURL: URL?
    public var location: String?
    public var notes: String?

    public init(
        id: String,
        externalID: String? = nil,
        calendarIdentifier: String,
        title: String,
        calendarTitle: String,
        calendarColor: CalendarColor = .fallback,
        startDate: Date,
        endDate: Date,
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
    ) {
        self.id = id
        self.externalID = externalID
        self.calendarIdentifier = calendarIdentifier
        self.title = title
        self.calendarTitle = calendarTitle
        self.calendarColor = calendarColor
        self.startDate = startDate
        self.endDate = endDate
        self.isAllDay = isAllDay
        self.status = status
        self.calendarAllowsContentModifications = calendarAllowsContentModifications
        self.calendarIsSubscribed = calendarIsSubscribed
        self.hasAttendees = hasAttendees
        self.attendeeCount = attendeeCount
        self.currentUserParticipantStatus = currentUserParticipantStatus
        self.explicitURL = explicitURL
        self.location = location
        self.notes = notes
    }
}
