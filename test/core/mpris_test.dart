import 'package:dbus/dbus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/platform/media/mpris_backend.dart';
import 'package:tilawa/core/platform/media_controls_service.dart';

void main() {
  const player = 'org.mpris.MediaPlayer2.Player';

  test('MPRIS calls come back as media buttons', () async {
    final pressed = <MediaButton>[];
    final o = MprisPlayerObject(pressed.add);
    for (final name in ['PlayPause', 'Play', 'Pause', 'Next', 'Previous']) {
      final r = await o.handleMethodCall(
        DBusMethodCall(sender: ':1.1', interface: player, name: name),
      );
      expect(r, isA<DBusMethodSuccessResponse>());
    }
    expect(pressed, [
      MediaButton.toggle,
      MediaButton.play,
      MediaButton.pause,
      MediaButton.next,
      MediaButton.previous,
    ]);
  });

  test('properties describe a controllable, non-seekable player', () async {
    final o = MprisPlayerObject((_) {})..playing = true;
    final status = await o.getProperty(player, 'PlaybackStatus');
    expect(
      (status as DBusGetPropertyResponse).values.single,
      const DBusVariant(DBusString('Playing')),
    );
    final all =
        await o.getAllProperties(player) as DBusGetAllPropertiesResponse;
    final dict = (all.values.single as DBusDict).children;
    expect(
      dict[const DBusString('CanSeek')],
      const DBusVariant(DBusBoolean(false)),
    );
    expect(
      dict[const DBusString('CanGoNext')],
      const DBusVariant(DBusBoolean(true)),
    );
    final missing = await o.getProperty(player, 'Nope');
    expect(missing, isA<DBusMethodErrorResponse>());
  });
}
