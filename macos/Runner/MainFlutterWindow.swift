import Cocoa
import FlutterMacOS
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
/// other apps' full-screen Spaces. Dart side: WindowService.
final class WindowChannel {
  private let channel: FlutterMethodChannel

  init(window: NSWindow, messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "tilawa/window", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak window] call, result in
      switch call.method {
      case "showInactive":
        // Above the other windows, without making Tilawa the active app.
        window?.orderFrontRegardless()
        result(nil)
      case "hideApp":
        NSApp.hide(nil)
        result(nil)
      case "floatEverywhere":
        WindowChannel.floatEverywhere(window, call.arguments as? Bool ?? false)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// On: the window joins every Space, including another app's full
  /// screen. macOS keeps a Dock app's windows out of other apps'
  /// full-screen Spaces, so Tilawa becomes a menu-bar-only app meanwhile
  /// (no Dock icon). Off: the Dock icon and normal Spaces come back.
  private static func floatEverywhere(_ window: NSWindow?, _ on: Bool) {
    let everywhere: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    if on {
      NSApp.setActivationPolicy(.accessory)
      window?.collectionBehavior.insert(everywhere)
    } else {
      window?.collectionBehavior.remove(everywhere)
      NSApp.setActivationPolicy(.regular)
    }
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
