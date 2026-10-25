import 'package:dbus/dbus.dart';
import 'package:tilawa/core/platform/media_controls_service.dart';

/// Linux: MPRIS over the session D-Bus, the standard every desktop's
/// media applet, the media keys and `playerctl` speak. Pure Dart: nothing
/// native to build.
class MprisBackend implements MediaBackend {
  DBusClient? _client;
  MprisPlayerObject? _object;

  @override
  Future<void> start(void Function(MediaButton) onButton) async {
    final client = DBusClient.session();
    final object = MprisPlayerObject(onButton);
    // The object first: applets query it the moment the name appears.
    await client.registerObject(object);
    final reply = await client.requestName('org.mpris.MediaPlayer2.tilawa');
    if (reply != DBusRequestNameReply.primaryOwner) {
      throw StateError('MPRIS name not ours: $reply');
    }
    _client = client;
    _object = object;
  }

  @override
  Future<void> nowPlaying({
    required String title,
    required String artist,
    required String album,
  }) async {
    final o = _object;
    if (o == null) return;
    o.metadata = {
      'mpris:trackid': DBusObjectPath('/org/tilawa/track/current'),
      'xesam:title': DBusString(title),
      'xesam:artist': DBusArray.string([if (artist.isNotEmpty) artist]),
      'xesam:album': DBusString(album),
    };
    await o.emitPropertiesChanged(
      _player,
      changedProperties: {'Metadata': DBusDict.stringVariant(o.metadata)},
    );
  }

  @override
  Future<void> setPlaying(bool playing) async {
    final o = _object;
    if (o == null) return;
    o.playing = playing;
    await o.emitPropertiesChanged(
      _player,
      changedProperties: {'PlaybackStatus': DBusString(o.status)},
    );
  }

  @override
  Future<void> stop() async {
    await _client?.close();
    _client = null;
    _object = null;
  }
}

const _root = 'org.mpris.MediaPlayer2';
const _player = 'org.mpris.MediaPlayer2.Player';

/// The `/org/mpris/MediaPlayer2` object: Tilawa's state as MPRIS
/// properties, and MPRIS method calls back as [MediaButton]s.
class MprisPlayerObject extends DBusObject {
  MprisPlayerObject(this.onButton)
    : super(DBusObjectPath('/org/mpris/MediaPlayer2'));

  final void Function(MediaButton) onButton;
  bool playing = false;
  Map<String, DBusValue> metadata = {
    'mpris:trackid': DBusObjectPath('/org/tilawa/track/current'),
    'xesam:title': const DBusString('Tilawa'),
  };

  String get status => playing ? 'Playing' : 'Paused';

  Map<String, DBusValue> _properties(String interface) => switch (interface) {
    _root => {
      'CanQuit': const DBusBoolean(false),
      'CanRaise': const DBusBoolean(true),
      'HasTrackList': const DBusBoolean(false),
      'Identity': const DBusString('Tilawa'),
      // The installed .desktop file's name (installer/linux/install.sh).
      'DesktopEntry': const DBusString('com.kiritex.tilawa'),
      'SupportedUriSchemes': DBusArray.string(const []),
      'SupportedMimeTypes': DBusArray.string(const []),
    },
    _player => {
      'PlaybackStatus': DBusString(status),
      'Metadata': DBusDict.stringVariant(metadata),
      'Rate': const DBusDouble(1),
      'MinimumRate': const DBusDouble(1),
      'MaximumRate': const DBusDouble(1),
      'Volume': const DBusDouble(1),
      'Position': const DBusInt64(0),
      'CanGoNext': const DBusBoolean(true),
      'CanGoPrevious': const DBusBoolean(true),
      'CanPlay': const DBusBoolean(true),
      'CanPause': const DBusBoolean(true),
      'CanSeek': const DBusBoolean(false),
      'CanControl': const DBusBoolean(true),
    },
    _ => {},
  };

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall methodCall) async {
    if (methodCall.interface == _root) {
      // Quit isn't offered (CanQuit is false): Tilawa lives in the tray.
      if (methodCall.name == 'Raise') onButton(MediaButton.raise);
      return DBusMethodSuccessResponse();
    }
    if (methodCall.interface != _player) {
      return DBusMethodErrorResponse.unknownInterface();
    }
    final button = switch (methodCall.name) {
      'PlayPause' => MediaButton.toggle,
      'Play' => MediaButton.play,
      'Pause' || 'Stop' => MediaButton.pause,
      'Next' => MediaButton.next,
      'Previous' => MediaButton.previous,
      _ => null,
    };
    if (button != null) {
      onButton(button);
      return DBusMethodSuccessResponse();
    }
    // Seek, SetPosition, OpenUri: not supported (CanSeek is false).
    return DBusMethodSuccessResponse();
  }

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async {
    final value = _properties(interface)[name];
    return value == null
        ? DBusMethodErrorResponse.unknownProperty()
        : DBusGetPropertyResponse(value);
  }

  @override
  Future<DBusMethodResponse> getAllProperties(String interface) async =>
      DBusGetAllPropertiesResponse(_properties(interface));
}
