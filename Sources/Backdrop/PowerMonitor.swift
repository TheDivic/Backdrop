import AppKit
import IOKit.ps

/// Why playback is automatically paused. Several can be active at once.
enum PauseReason: String, CaseIterable {
    case covered = "desktop covered"
    case locked = "screen locked"
    case displaysAsleep = "displays asleep"
    case onBattery = "on battery"
}

/// Watches lock state, display sleep and power source, and reports each change.
/// (Desktop occlusion is tracked by WallpaperController, which owns the windows.)
@MainActor
final class PowerMonitor {
    private let onChange: (PauseReason, Bool) -> Void
    private var powerSource: CFRunLoopSource?
    private static let batteryKey = "pauseOnBattery"

    var pauseOnBattery: Bool {
        get { UserDefaults.standard.bool(forKey: Self.batteryKey) }
        set { UserDefaults.standard.set(newValue, forKey: Self.batteryKey); checkPowerSource() }
    }

    init(onChange: @escaping (PauseReason, Bool) -> Void) {
        self.onChange = onChange

        let distributed = DistributedNotificationCenter.default()
        observe(distributed, "com.apple.screenIsLocked") { $0.onChange(.locked, true) }
        observe(distributed, "com.apple.screenIsUnlocked") { $0.onChange(.locked, false) }

        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.screensDidSleepNotification.rawValue) { $0.onChange(.displaysAsleep, true) }
        observe(workspace, NSWorkspace.screensDidWakeNotification.rawValue) { $0.onChange(.displaysAsleep, false) }

        // IOKit calls this C callback on the main run loop whenever the power source changes.
        let context = Unmanaged.passUnretained(self).toOpaque()
        if let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let monitor = Unmanaged<PowerMonitor>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { monitor.checkPowerSource() }
        }, context)?.takeRetainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
            powerSource = source
        }
        checkPowerSource()
    }

    private func observe(_ center: NotificationCenter, _ name: String, _ handler: @escaping (PowerMonitor) -> Void) {
        center.addObserver(forName: Notification.Name(name), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { handler(self) } }
        }
    }

    private func checkPowerSource() {
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        onChange(.onBattery, pauseOnBattery && type == kIOPSBatteryPowerValue)
    }
}
