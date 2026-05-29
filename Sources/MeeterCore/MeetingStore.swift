import AppKit
import Combine
import EventKit
import Foundation

@MainActor
public final class MeetingStore: ObservableObject {
    @Published public private(set) var accessState: CalendarAccessState = .notDetermined
    @Published public private(set) var notificationAuthorization: NotificationAuthorizationState = .notDetermined
    @Published public private(set) var launchAtLoginStatus: LaunchAtLoginState = .notRegistered
    @Published public private(set) var meetings: [Meeting] = []
    @Published public private(set) var refreshError: String?
    @Published public private(set) var isRefreshing = false

    private let calendarService: CalendarService
    private let notificationScheduler: NotificationScheduler
    private let launchAtLoginService: LaunchAtLoginService
    private var refreshTimer: Timer?
    private var eventStoreObserver: NSObjectProtocol?
    private var didStart = false

    private static let menuBarFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    public init(
        calendarService: CalendarService,
        notificationScheduler: NotificationScheduler,
        launchAtLoginService: LaunchAtLoginService
    ) {
        self.calendarService = calendarService
        self.notificationScheduler = notificationScheduler
        self.launchAtLoginService = launchAtLoginService
    }

    public var nextMeeting: Meeting? {
        meetings.first(where: \.isNext)
    }

    public var menuBarTitle: String {
        guard accessState.canReadEvents else {
            return "Meeter"
        }

        guard let nextMeeting else {
            return "Meeter"
        }

        return Self.menuBarFormatter.string(from: nextMeeting.startDate)
    }

    public var statusLine: String {
        if isRefreshing {
            return "Refreshing"
        }

        if let refreshError {
            return refreshError
        }

        switch accessState {
        case .fullAccess:
            if let nextMeeting {
                return nextMeeting.isCurrent ? "In a meeting" : "Next meeting ready"
            }
            return "No more meetings today"
        case .notDetermined:
            return "Calendar access not requested"
        case .denied, .restricted:
            return "Calendar access needed"
        case .writeOnly:
            return "Calendar read access needed"
        case .unknown:
            return "Calendar status unknown"
        }
    }

    public func start() async {
        guard !didStart else {
            return
        }

        didStart = true
        launchAtLoginStatus = launchAtLoginService.enableAtLoginIfNeeded()
        notificationAuthorization = await notificationScheduler.requestAuthorization()

        await requestCalendarAccessAndRefresh()
        startRefreshTimer()
        observeCalendarChanges()
    }

    public func requestCalendarAccessAndRefresh() async {
        do {
            accessState = try await calendarService.requestAccess()
            if accessState.canReadEvents {
                await refresh()
            }
        } catch {
            refreshError = error.localizedDescription
        }
    }

    public func refresh() async {
        guard accessState.canReadEvents else {
            meetings = []
            return
        }

        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let fetchedMeetings = try calendarService.fetchTodayMeetings()
            meetings = fetchedMeetings
            refreshError = nil
            try await notificationScheduler.syncNotifications(for: fetchedMeetings)
        } catch {
            refreshError = error.localizedDescription
        }
    }

    public func retryLaunchAtLogin() {
        launchAtLoginStatus = launchAtLoginService.enableAtLoginIfNeeded()
    }

    public func open(_ meeting: Meeting) {
        if let joinURL = meeting.joinURL {
            NSWorkspace.shared.open(joinURL)
            return
        }

        openCalendarApp()
    }

    public func openCalendarSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }

    public func openLoginItemsSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    public func openCalendarApp() {
        if let calendarURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
            NSWorkspace.shared.open(calendarURL)
        }
    }

    private func startRefreshTimer() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refresh()
            }
        }
    }

    private func observeCalendarChanges() {
        if let eventStoreObserver {
            NotificationCenter.default.removeObserver(eventStoreObserver)
        }

        eventStoreObserver = NotificationCenter.default.addObserver(
            forName: .EKEventStoreChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refresh()
            }
        }
    }
}
