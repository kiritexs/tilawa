import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tilawa/core/storage/key_value_store.dart';

/// The settings outlive a power cut in the middle of a save.
void main() {
  const key = StorageKeys.settings;
  late Directory dir;
  File file(String name) => File('${dir.path}/$name');
  Future<KeyValueStore> open() => KeyValueStore.open(folder: dir);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('tilawa_store');
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Preferences that can't be read until their file is moved away.
  Future<KeyValueStore> openBroken(Exception error) {
    SharedPreferences.setMockInitialValues({});
    file('shared_preferences.json').writeAsStringSync('{"flutter.til');
    return KeyValueStore.open(
      folder: dir,
      preferences: () => file('shared_preferences.json').existsSync()
          ? throw error
          : SharedPreferences.getInstance(),
    );
  }

  test('a half written file: the last save is back', () async {
    await (await open()).setString(key, 'mine');
    final store = await openBroken(const FormatException('cut'));
    expect(store.getString(key), 'mine');
    expect(
      file('shared_preferences.json.broken').readAsStringSync(),
      '{"flutter.til',
      reason: 'kept, to look at',
    );
  });

  test('an empty file: the last save is back', () async {
    await (await open()).setString(key, 'mine');
    SharedPreferences.setMockInitialValues({});
    expect((await open()).getString(key), 'mine');
  });

  test('the settings themselves come before the copy', () async {
    await (await open()).setString(key, 'older');
    SharedPreferences.setMockInitialValues({key: 'newer'});
    expect((await open()).getString(key), 'newer');
  });

  test('no copy, or half a copy: a start without settings', () async {
    expect((await open()).getString(key), isNull);
    file('settings-copy.json').writeAsStringSync('{"tilawa.set');
    expect((await open()).getString(key), isNull);
    final store = await openBroken(const FormatException('cut'));
    expect(store.getString(key), isNull);
  });

  test('a save cut short leaves the copy before it', () async {
    await (await open()).setString(key, 'mine');
    file('settings-copy.json.new').writeAsStringSync('{"tila');
    SharedPreferences.setMockInitialValues({});
    final store = await open();
    expect(store.getString(key), 'mine');
    await store.setString(key, 'next');
    SharedPreferences.setMockInitialValues({});
    expect((await open()).getString(key), 'next');
  });

  test('a locked file is not taken for a broken one', () async {
    const locked = FileSystemException('open', 'x', OSError('in use', 32));
    await expectLater(openBroken(locked), throwsA(locked));
    expect(file('shared_preferences.json').existsSync(), isTrue);
  });

  test('of many saves at once, the last one stays', () async {
    final store = await open();
    await Future.wait([
      for (var i = 0; i < 20; i++) store.setString(key, 'v$i'),
    ]);
    expect(store.getString(key), 'v19');
    SharedPreferences.setMockInitialValues({});
    expect((await open()).getString(key), 'v19');
  });

  test("a copy that can't be written doesn't fail the save", () async {
    final store = await open();
    Directory('${dir.path}/settings-copy.json').createSync();
    await store.setString(key, 'mine');
    expect(store.getString(key), 'mine');
  });
}
