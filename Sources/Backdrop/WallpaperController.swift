import AppKit
import AVFoundation

/// Owns one looping player and one wallpaper window per screen.
/// A single AVPlayer drives every window's AVPlayerLayer, so the video is decoded once.
@MainActor
final class WallpaperController {
    private let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    private var windows: [WallpaperWindow] = []
    private(set) var videoURL: URL?

    /// Manual pause from the menu. Kept separate from automatic pauses,
    /// so conditions clearing never resume a video the user paused.
    var isPaused = false { didSet { updatePlayback() } }
    private(set) var autoPauseReasons: Set<PauseReason> = []

    var isMuted: Bool {
        get { player.isMuted }
        set { player.isMuted = newValue }
    }
    var isPlaying: Bool { videoURL != nil && !isPaused && autoPauseReasons.isEmpty }

    init() {
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        let center = NotificationCenter.default
        center.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                           object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuildWindows() }
        }
        center.addObserver(forName: NSWindow.didChangeOcclusionStateNotification,
                           object: nil, queue: .main) { [weak self] note in
            MainActor.assumeIsolated {
                guard let self, let window = note.object as? WallpaperWindow,
                      self.windows.contains(window) else { return }
                self.updateOcclusion()
            }
        }
    }

    func setVideo(_ url: URL) {
        videoURL?.stopAccessingSecurityScopedResource()   // no-op unless it was scoped
        videoURL = url
        looper?.disableLooping()
        player.removeAllItems()
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
        rebuildWindows()
        updatePlayback()
    }

    func setAutoPause(_ reason: PauseReason, _ active: Bool) {
        let changed = active ? autoPauseReasons.insert(reason).inserted
                             : autoPauseReasons.remove(reason) != nil
        if changed {
            NSLog("Backdrop: \(reason.rawValue) \(active ? "→ pause" : "cleared")")
            updatePlayback()
        }
    }

    private func updatePlayback() {
        if isPlaying { player.play() } else { player.pause() }
    }

    /// Paused as "covered" only when every wallpaper window is fully hidden (e.g. fullscreen apps on all screens).
    private func updateOcclusion() {
        let covered = !windows.isEmpty && windows.allSatisfy { !$0.occlusionState.contains(.visible) }
        setAutoPause(.covered, covered)
    }

    func rebuildWindows() {
        windows.forEach { $0.close() }
        windows = []
        if videoURL != nil {
            for screen in NSScreen.screens {
                let window = WallpaperWindow(screen: screen, player: player)
                window.orderFront(nil)
                windows.append(window)
            }
        }
        updateOcclusion()
    }
}
