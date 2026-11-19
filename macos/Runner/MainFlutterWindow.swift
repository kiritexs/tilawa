import ApplicationServices
import Cocoa
import FlutterMacOS
import IOKit.pwr_mgt
import MediaPlayer
import window_manager

class MainFlutterWindow: NSWindow {
  private var nowPlaying: NowPlaying?
  private var windowChannel: WindowChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    // Black by default; clear, so the floating lyrics' see-through parts
    // show the desktop. The normal window paints its own background.
    flutterViewController.backgroundColor = NSColor.clear
    // Hover even when another app is active, so the floating lyrics'
    // toolbar appears while the user works elsewhere. By value (3 is
    // kFlutterMouseTrackingModeAlways): the header has a current and a
    // deprecated name for it.
    if let always = FlutterMouseTrackingMode(rawValue: 3) {
      flutterViewController.mouseTrackingMode = always
    }
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    let messenger = flutterViewController.engine.binaryMessenger
    nowPlaying = NowPlaying(messenger: messenger)
    windowChannel = WindowChannel(window: self, messenger: messenger)

    super.awakeFromNib()
  }

  // Stay hidden until Dart shows the window (window_manager's
  // waitUntilReadyToShow), so a start at login can stay in the menu bar.
  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
    super.order(place, relativeTo: otherWin)
    hiddenWindowAtLaunch()
  }

  // No native full screen: it moves the window into a Space of its own,
  // and the floating lyrics (the same window) would be stuck there alone.
  // The player's layout is fixed-size anyway. Every way in (the green
  // button, ⌃⌘F, the Window menu, a trackpad gesture) comes through here.
  // The collection behavior's fullScreenNone would conflict with the
  // floating lyrics' fullScreenAuxiliary, so it isn't used.
  override func toggleFullScreen(_ sender: Any?) {}
}

/// What window_manager can't do on macOS: show the window without taking
/// focus (its show() always activates the app), hide the app so focus
/// returns to the app the user was in, and float the floating lyrics over
/// other apps' full-screen Spaces, and keep the display awake while
/// reciting. Dart side: WindowService, ScreenAwake.
final class WindowChannel {
  private let channel: FlutterMethodChannel
  private weak var window: NSWindow?

  /// The power assertion keeping the display on; 0 when there is none.
  private var awakeAssertion: IOPMAssertionID = 0

  /// When the Dock icon last came back (see [floatEverywhere]).
  private var lastDockShow: Date?

  /// Bumped on every call, so a delayed Dock-icon return from an earlier
  /// "off" can tell the lyrics came back on meanwhile.
  private var generation = 0

  init(window: NSWindow, messenger: FlutterBinaryMessenger) {
    self.window = window
    channel = FlutterMethodChannel(name: "tilawa/window", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "showInactive":
        // Above the other windows, without making Tilawa the active app.
        self.window?.orderFrontRegardless()
        result(nil)
      case "hideApp":
        NSApp.hide(nil)
        result(nil)
      case "cursorInWindow":
        // From the window's top-left corner (macOS counts from the bottom),
        // for the locked floating views' unlock corner.
        guard let w = self.window else { return result(nil) }
        let p = w.mouseLocationOutsideOfEventStream
        let height = w.contentView?.bounds.height ?? w.frame.height
        result(["dx": Double(p.x), "dy": Double(height - p.y)])
      case "floatEverywhere":
        self.floatEverywhere(call.arguments as? Bool ?? false)
        result(nil)
      case "keepAwake":
        self.keepAwake(call.arguments as? Bool ?? false)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Keeps the display from sleeping (an IOKit power assertion, as video
  /// players take), or lets it sleep again. The system drops the
  /// assertion if the app quits.
  private func keepAwake(_ on: Bool) {
    if on {
      guard awakeAssertion == 0 else { return }
      var id: IOPMAssertionID = 0
      let made = IOPMAssertionCreateWithName(
        kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
        IOPMAssertionLevel(kIOPMAssertionLevelOn),
        "Tilawa is reciting" as CFString,
        &id
      )
      if made == kIOReturnSuccess { awakeAssertion = id }
    } else if awakeAssertion != 0 {
      IOPMAssertionRelease(awakeAssertion)
      awakeAssertion = 0
    }
  }

  /// On: the window joins every Space, including another app's full
  /// screen. Off: back to a normal window and app.
  ///
  /// Apple's recipe (DTS, developer forums thread 826308, tested on
  /// macOS 26): an app without a Dock icon, a window that joins all Spaces
  /// and applications as a full-screen auxiliary, at the screen-saver
  /// level. The floating level window_manager's setAlwaysOnTop uses sits
  /// below full-screen content, which is why the lyrics stayed behind.
  ///
  /// The Dock icon goes the way Electron's setVisibleOnAllWorkspaces does
  /// it (Browser::DockHide / DockShow): the process becomes a UI element
  /// while the lyrics are up, with its windows kept from hiding, and turns
  /// back into a normal app afterwards.
  private func floatEverywhere(_ on: Bool) {
    var everywhere: NSWindow.CollectionBehavior = [
      .canJoinAllSpaces, .fullScreenAuxiliary, .stationary,
    ]
    if #available(macOS 13.0, *) { everywhere.insert(.canJoinAllApplications) }
    generation += 1
    if on {
      window?.level = .screenSaver
      // Turning back into a UI element within a second of becoming a
      // normal app again leaves extra Dock icons behind (a macOS bug), so
      // that one time the lyrics stay out of full-screen apps.
      if let shown = lastDockShow, Date().timeIntervalSince(shown) < 1 {
        window?.collectionBehavior.insert(.canJoinAllSpaces)
        return
      }
      for w in NSApp.windows { w.canHide = false }
      WindowChannel.transform(to: ProcessApplicationTransformState(kProcessTransformToUIElementApplication))
      window?.collectionBehavior.insert(everywhere)
    } else {
      // Dart sets the normal window's level next (setAlwaysOnTop).
      window?.level = .normal
      window?.collectionBehavior.remove(everywhere)
      for w in NSApp.windows { w.canHide = true }
      if NSRunningApplication.current.isActive {
        // TransformProcessType misbehaves for the active app: hand focus
        // to the Dock, transform, then take it back (Electron's workaround).
        // Skipped if the lyrics came back on within that second: the
        // process is still a UI element, as they need.
        let current = generation
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock")
          .first?.activate(options: .activateIgnoringOtherApps)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
          guard let self = self, self.generation == current else { return }
          self.showDockIcon()
          DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            NSRunningApplication.current.activate(options: .activateIgnoringOtherApps)
          }
        }
      } else {
        showDockIcon()
      }
    }
  }

  private func showDockIcon() {
    WindowChannel.transform(to: ProcessApplicationTransformState(kProcessTransformToForegroundApplication))
    lastDockShow = Date()
  }

  private static func transform(to state: ProcessApplicationTransformState) {
    var psn = ProcessSerialNumber(highLongOfPSN: 0, lowLongOfPSN: UInt32(kCurrentProcess))
    TransformProcessType(&psn, state)
  }
}

/// Now Playing for Tilawa: what's playing in Control Center and the
/// menu-bar media widget, and the media keys / AirPods buttons back to
/// Dart. The Dart side is lib/core/platform/media/macos_now_playing.dart.
final class NowPlaying {
  private let channel: FlutterMethodChannel
  private var targets: [(MPRemoteCommand, Any)] = []
  private var info: [String: Any] = [:]

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "tilawa/now_playing", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return result(nil) }
      switch call.method {
      case "start":
        self.start()
        result(nil)
      case "stop":
        self.removeTargets()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        result(nil)
      case "nowPlaying":
        let args = call.arguments as? [String: Any] ?? [:]
        self.info[MPMediaItemPropertyTitle] = args["title"] as? String ?? ""
        self.info[MPMediaItemPropertyArtist] = args["artist"] as? String ?? ""
        self.info[MPMediaItemPropertyAlbumTitle] = args["album"] as? String ?? ""
        MPNowPlayingInfoCenter.default().nowPlayingInfo = self.info
        result(nil)
      case "setPlaying":
        let playing = call.arguments as? Bool ?? false
        MPNowPlayingInfoCenter.default().playbackState = playing ? .playing : .paused
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func start() {
    removeTargets()
    let center = MPRemoteCommandCenter.shared()
    let commands: [(MPRemoteCommand, String)] = [
      (center.playCommand, "play"),
      (center.pauseCommand, "pause"),
      (center.togglePlayPauseCommand, "toggle"),
      (center.nextTrackCommand, "next"),
      (center.previousTrackCommand, "previous"),
    ]
    for (command, name) in commands {
      command.isEnabled = true
      let target = command.addTarget { [weak self] _ in
        self?.channel.invokeMethod("button", arguments: name)
        return .success
      }
      targets.append((command, target))
    }
  }

  private func removeTargets() {
    for (command, target) in targets {
      command.removeTarget(target)
    }
    targets.removeAll()
  }
}
