import AppKit
import MeeterCore
import SwiftUI

struct PopoverView: View {
    @ObservedObject var store: MeetingStore

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
            Divider()
            footer
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Today")
                    .font(.headline)
                Text(store.statusLine)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                Task { await store.refresh() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.borderless)
            .help("Refresh")

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.borderless)
            .help("Quit Meeter")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private var content: some View {
        switch store.accessState {
        case .fullAccess:
            agenda
        case .notDetermined:
            permissionView(
                title: "Calendar Access",
                message: "Allow Meeter to read Calendar events.",
                primaryTitle: "Allow Access",
                primarySystemImage: "checkmark.circle"
            ) {
                Task { await store.requestCalendarAccessAndRefresh() }
            }
        case .denied, .restricted, .writeOnly, .unknown:
            permissionView(
                title: "Calendar Access",
                message: "Enable full Calendar access in System Settings.",
                primaryTitle: "Open Settings",
                primarySystemImage: "gearshape"
            ) {
                store.openCalendarSettings()
            }
        }
    }

    private var agenda: some View {
        Group {
            if store.meetings.isEmpty {
                VStack(spacing: 12) {
                    Spacer()

                    Image(systemName: "calendar")
                        .font(.system(size: 34))
                        .foregroundStyle(.secondary)

                    Text("No meetings today")
                        .font(.headline)

                    Button {
                        store.openCalendarApp()
                    } label: {
                        Label("Open Calendar", systemImage: "calendar")
                    }

                    Spacer()
                }
                .frame(maxWidth: .infinity)
                .padding(24)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.meetings) { meeting in
                            MeetingRow(meeting: meeting) {
                                store.open(meeting)
                            }

                            if meeting.id != store.meetings.last?.id {
                                Divider()
                                    .padding(.leading, 76)
                            }
                        }
                    }
                }
            }
        }
    }

    private func permissionView(
        title: String,
        message: String,
        primaryTitle: String,
        primarySystemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 12) {
            Spacer()

            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 34))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.headline)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 260)

            Button(action: action) {
                Label(primaryTitle, systemImage: primarySystemImage)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(24)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            switch store.launchAtLoginStatus {
            case .requiresApproval:
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(.orange)
                    Text("Login item needs approval")
                        .font(.caption)
                    Spacer()
                    Button("Settings") {
                        store.openLoginItemsSettings()
                    }
                    Button {
                        store.retryLaunchAtLogin()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .help("Retry")
                }
            case .failed(let message):
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                    Text(message)
                        .font(.caption)
                        .lineLimit(1)
                    Spacer()
                    Button {
                        store.retryLaunchAtLogin()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .help("Retry")
                }
            default:
                EmptyView()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

private struct MeetingRow: View {
    let meeting: Meeting
    let action: () -> Void

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Self.timeFormatter.string(from: meeting.startDate))
                        .font(.system(.callout, design: .rounded).weight(.semibold))
                    Text(Self.timeFormatter.string(from: meeting.endDate))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 52, alignment: .trailing)

                Circle()
                    .fill(Color(calendarColor: meeting.calendarColor))
                    .frame(width: 9, height: 9)
                    .padding(.top, 6)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text(meeting.title)
                            .font(.callout.weight(meeting.isNext ? .semibold : .regular))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 4)

                        if meeting.isCurrent {
                            StatusPill(text: "Now", color: .green)
                        } else if meeting.isNext {
                            StatusPill(text: "Next", color: .blue)
                        }
                    }

                    HStack(spacing: 7) {
                        Text(meeting.calendarTitle)
                            .lineLimit(1)

                        if meeting.attendeeCount > 0 {
                            Label("\(meeting.attendeeCount)", systemImage: "person.2")
                        }

                        if meeting.joinURL != nil {
                            Image(systemName: "video")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(meeting.isNext ? Color.accentColor.opacity(0.08) : Color.clear)
        }
        .buttonStyle(.plain)
        .help(meeting.joinURL == nil ? "Open Calendar" : "Open meeting link")
    }
}

private struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(color.opacity(0.14), in: Capsule())
            .foregroundStyle(color)
    }
}

private extension Color {
    init(calendarColor: CalendarColor) {
        self.init(
            red: calendarColor.red,
            green: calendarColor.green,
            blue: calendarColor.blue,
            opacity: calendarColor.alpha
        )
    }
}
