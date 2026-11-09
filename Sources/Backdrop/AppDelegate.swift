import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let wallpaper = WallpaperController()
    private var power: PowerMonitor!
    private var statusItem: NSStatusItem!

    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let pauseItem = NSMenuItem(title: "Pause", action: #selector(togglePause), keyEquivalent: "p")
    private let muteItem = NSMenuItem(title: "Mute", action: #selector(toggleMute), keyEquivalent: "m")
    private let batteryItem = NSMenuItem(title: "Pause on Battery", action: #selector(toggleBattery), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        power = PowerMonitor { [weak self] reason, active in
            self?.wallpaper.setAutoPause(reason, active)
        }
        setUpMenu()
        // A video path on the command line (handy for testing) wins over the saved one.
        if let path = CommandLine.arguments.dropFirst().first(where: { !$0.hasPrefix("-") }) {
            wallpaper.setVideo(URL(fileURLWithPath: (path as NSString).expandingTildeInPath))
        } else if let url = VideoBookmark.restore() {
            wallpaper.setVideo(url)
        }
    }

    private func setUpMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "play.rectangle.on.rectangle",
                                           accessibilityDescription: "Backdrop")

        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false   // we set isEnabled ourselves in menuNeedsUpdate
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Choose Video…", action: #selector(chooseVideo), keyEquivalent: "o"))
        menu.addItem(.separator())
        menu.addItem(pauseItem)
        menu.addItem(muteItem)
        menu.addItem(batteryItem)
        menu.addItem(.separator())
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Backdrop", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        for item in menu.items where item.action != #selector(NSApplication.terminate(_:)) {
            item.target = self
        }
        statusItem.menu = menu
    }

    // Refresh titles and checkmarks every time the menu opens.
    func menuNeedsUpdate(_ menu: NSMenu) {
        let hasVideo = wallpaper.videoURL != nil
        statusLine.title = statusText()
        pauseItem.title = wallpaper.isPaused ? "Resume" : "Pause"
        pauseItem.isEnabled = hasVideo
        muteItem.state = wallpaper.isMuted ? .on : .off
        muteItem.isEnabled = hasVideo
        batteryItem.state = power.pauseOnBattery ? .on : .off
        updateLoginItem()
    }

    private func statusText() -> String {
        guard let url = wallpaper.videoURL else { return "No video chosen" }
        if wallpaper.isPaused { return "Paused" }
        let reasons = PauseReason.allCases.filter(wallpaper.autoPauseReasons.contains)
        if !reasons.isEmpty { return "Auto-paused: " + reasons.map(\.rawValue).joined(separator: ", ") }
        return "Playing \(url.lastPathComponent)"
    }

    @objc private func chooseVideo() {
        let panel = NSOpenPanel()
        panel.title = "Choose a Video"
        panel.allowedContentTypes = [.movie]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        NSApp.activate()
        if panel.runModal() == .OK, let url = panel.url {
            wallpaper.setVideo(url)
            VideoBookmark.save(url)
        }
    }

    // MARK: Launch at Login

    /// Reflects the real registration state, which the user can also change in System Settings.
    private func updateLoginItem() {
        switch SMAppService.mainApp.status {
        case .enabled:
            loginItem.title = "Launch at Login"
            loginItem.state = .on
        case .requiresApproval:
            loginItem.title = "Launch at Login (approve in System Settings…)"
            loginItem.state = .mixed
        default:
            loginItem.title = "Launch at Login"
            loginItem.state = .off
        }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled:
                try service.unregister()
            case .requiresApproval:
                SMAppService.openSystemSettingsLoginItems()
            default:
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            NSApp.activate()
            let alert = NSAlert(error: error)
            alert.messageText = "Couldn’t change Launch at Login"
            alert.runModal()
        }
    }

    @objc private func togglePause() { wallpaper.isPaused.toggle() }
    @objc private func toggleMute() { wallpaper.isMuted.toggle() }
    @objc private func toggleBattery() { power.pauseOnBattery.toggle() }
}
