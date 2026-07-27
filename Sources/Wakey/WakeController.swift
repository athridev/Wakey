import Foundation
import IOKit.pwr_mgt
import ServiceManagement

@MainActor
final class WakeController: ObservableObject {
    enum DurationOption: String, CaseIterable, Identifiable {
        case forever = "Until turned off"
        case thirtyMinutes = "30 min"
        case oneHour = "1 hour"
        case twoHours = "2 hours"

        var id: String { rawValue }

        var interval: TimeInterval? {
            switch self {
            case .forever: nil
            case .thirtyMinutes: 30 * 60
            case .oneHour: 60 * 60
            case .twoHours: 2 * 60 * 60
            }
        }
    }

    @Published private(set) var isAwake = false
    @Published private(set) var startedAt: Date?
    @Published private(set) var lastError: String?
    @Published var duration: DurationOption = .forever
    @Published var launchAtLogin = false

    private var systemAssertion: IOPMAssertionID = 0
    private var displayAssertion: IOPMAssertionID = 0
    private var stopTimer: Timer?

    var elapsed: TimeInterval {
        guard let startedAt else { return 0 }
        return Date().timeIntervalSince(startedAt)
    }

    func refreshLaunchAtLoginStatus() {
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func toggle() {
        isAwake ? stop() : start()
    }

    func start() {
        guard !isAwake else { return }
        lastError = nil

        let reason = "Wakey is enabled by the user" as CFString
        var newSystemAssertion: IOPMAssertionID = 0
        var newDisplayAssertion: IOPMAssertionID = 0

        let systemResult = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason,
            &newSystemAssertion
        )

        guard systemResult == kIOReturnSuccess else {
            lastError = "macOS did not allow the keep-awake request."
            return
        }

        let displayResult = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            reason,
            &newDisplayAssertion
        )

        guard displayResult == kIOReturnSuccess else {
            IOPMAssertionRelease(newSystemAssertion)
            lastError = "macOS did not allow the display-awake request."
            return
        }

        systemAssertion = newSystemAssertion
        displayAssertion = newDisplayAssertion
        startedAt = Date()
        isAwake = true
        scheduleAutomaticStop()
    }

    func stop() {
        stopTimer?.invalidate()
        stopTimer = nil

        if systemAssertion != 0 {
            IOPMAssertionRelease(systemAssertion)
            systemAssertion = 0
        }
        if displayAssertion != 0 {
            IOPMAssertionRelease(displayAssertion)
            displayAssertion = 0
        }

        isAwake = false
        startedAt = nil
    }

    func durationChanged() {
        if isAwake {
            scheduleAutomaticStop()
        }
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
            lastError = nil
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            lastError = "Launch at login requires Wakey to be in your Applications folder."
        }
    }

    private func scheduleAutomaticStop() {
        stopTimer?.invalidate()
        stopTimer = nil

        guard let interval = duration.interval else { return }
        stopTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.stop()
            }
        }
    }

    deinit {
        if systemAssertion != 0 {
            IOPMAssertionRelease(systemAssertion)
        }
        if displayAssertion != 0 {
            IOPMAssertionRelease(displayAssertion)
        }
    }
}
