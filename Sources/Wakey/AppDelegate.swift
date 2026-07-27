import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let controller = WakeController()
    private let popover = NSPopover()
    private var statusItem: NSStatusItem!
    private var eventMonitor: Any?
    private var stateObserver: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let previewIndex = CommandLine.arguments.firstIndex(of: "--render-preview"),
           CommandLine.arguments.indices.contains(previewIndex + 1) {
            renderPreview(at: CommandLine.arguments[previewIndex + 1])
            return
        }

        if CommandLine.arguments.contains("--self-test") {
            runSelfTest()
            return
        }

        controller.refreshLaunchAtLoginStatus()
        NSApplication.shared.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        configureStatusButton()

        popover.behavior = .transient
        popover.animates = true
        popover.contentSize = NSSize(width: 360, height: 510)
        popover.contentViewController = NSHostingController(rootView: WakeyView(controller: controller))
        popover.delegate = self

        stateObserver = controller.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.updateStatusButton()
            }
        }

        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) {
            [weak self] _ in
            guard let self, self.popover.isShown else { return }
            self.popover.performClose(nil)
        }

        let isPreview = ProcessInfo.processInfo.environment["WAKEY_PREVIEW"] == "1"
        let isFirstLaunch = !UserDefaults.standard.bool(forKey: "hasShownWelcome")
        if isPreview || isFirstLaunch {
            if !isPreview {
                UserDefaults.standard.set(true, forKey: "hasShownWelcome")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                self?.togglePopover()
            }
        }
    }

    private func runSelfTest() {
        controller.start()
        guard controller.isAwake, controller.startedAt != nil, controller.lastError == nil else {
            fputs("SELF-TEST FAILED: \(controller.lastError ?? "power assertions were not active")\n", stderr)
            controller.stop()
            exit(1)
        }

        controller.stop()
        guard !controller.isAwake, controller.startedAt == nil else {
            fputs("SELF-TEST FAILED: power assertions were not released\n", stderr)
            exit(1)
        }

        print("SELF-TEST PASSED: power assertions activate and release cleanly")
        exit(0)
    }

    private func renderPreview(at path: String) {
        controller.start()
        defer { controller.stop() }

        let view = NSHostingView(rootView: WakeyView(controller: controller))
        view.frame = NSRect(x: 0, y: 0, width: 360, height: 510)
        view.appearance = NSAppearance(named: .darkAqua)
        view.layoutSubtreeIfNeeded()

        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            fputs("PREVIEW FAILED: could not create bitmap\n", stderr)
            exit(1)
        }
        view.cacheDisplay(in: view.bounds, to: bitmap)

        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            fputs("PREVIEW FAILED: could not encode PNG\n", stderr)
            exit(1)
        }

        do {
            try png.write(to: URL(fileURLWithPath: path))
            print("PREVIEW WRITTEN: \(path)")
            exit(0)
        } catch {
            fputs("PREVIEW FAILED: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller.stop()
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
        stateObserver = nil
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        if !popover.isShown {
            DispatchQueue.main.async { [weak self] in
                self?.togglePopover()
            }
        }
        return true
    }

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }
        button.target = self
        button.action = #selector(togglePopover)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .imageLeading
        updateStatusButton()
    }

    private func updateStatusButton() {
        guard let button = statusItem?.button else { return }
        let symbol = controller.isAwake ? "sparkles" : "moon.zzz"
        let image = NSImage(
            systemSymbolName: symbol,
            accessibilityDescription: controller.isAwake ? "Wakey is on" : "Wakey is off"
        )
        image?.isTemplate = true
        button.image = image
        button.title = controller.isAwake ? " Awake" : " Wakey"
        button.toolTip = controller.isAwake
            ? "Wakey is keeping your Mac awake"
            : "Wakey is off"
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            NSApplication.shared.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
