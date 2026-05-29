import MeeterCore
import SwiftUI
import UserNotifications

@main
struct MeeterApp: App {
    @StateObject private var store: MeetingStore

    init() {
        let meetingStore = MeetingStore(
            calendarService: CalendarService(),
            notificationScheduler: NotificationScheduler(),
            launchAtLoginService: LaunchAtLoginService()
        )

        _store = StateObject(wrappedValue: meetingStore)
        UNUserNotificationCenter.current().delegate = NotificationDelegate.shared

        Task { @MainActor in
            await meetingStore.start()
        }
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView(store: store)
                .frame(width: 360, height: 480)
        } label: {
            Label(store.menuBarTitle, systemImage: "calendar.badge.clock")
        }
        .menuBarExtraStyle(.window)
    }
}
