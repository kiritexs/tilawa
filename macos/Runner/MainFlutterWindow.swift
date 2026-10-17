import Cocoa
import FlutterMacOS
import MediaPlayer
import window_manager

class MainFlutterWindow: NSWindow {
  private var nowPlaying: NowPlaying?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    nowPlaying = NowPlaying(messenger: flutterViewController.engine.binaryMessenger)

    super.awakeFromNib()
  }

  // Stay hidden until Dart shows the window (window_manager's
  // waitUntilReadyToShow), so a start at login can stay in the menu bar.
  override public func order(_ place: NSWindow.OrderingMode, relativeTo otherWin: Int) {
    super.order(place, relativeTo: otherWin)
    hiddenWindowAtLaunch()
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
