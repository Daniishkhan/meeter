import Foundation
import ServiceManagement

public enum LaunchAtLoginState: Equatable {
    case notRegistered
    case enabled
    case requiresApproval
    case notFound
    case failed(String)
    case unknown
}

public final class LaunchAtLoginService {
    public init() {}

    public func enableAtLoginIfNeeded() -> LaunchAtLoginState {
        let service = SMAppService.mainApp
        let current = Self.mapStatus(service.status)

        switch current {
        case .enabled, .requiresApproval:
            return current
        case .notRegistered, .notFound, .unknown, .failed:
            do {
                try service.register()
                return Self.mapStatus(service.status)
            } catch {
                return .failed(error.localizedDescription)
            }
        }
    }

    public func status() -> LaunchAtLoginState {
        Self.mapStatus(SMAppService.mainApp.status)
    }

    private static func mapStatus(_ status: SMAppService.Status) -> LaunchAtLoginState {
        switch status {
        case .notRegistered:
            return .notRegistered
        case .enabled:
            return .enabled
        case .requiresApproval:
            return .requiresApproval
        case .notFound:
            return .notFound
        @unknown default:
            return .unknown
        }
    }
}
