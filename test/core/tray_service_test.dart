import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/platform/tray_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the tray icon has its name from the start', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('tray_manager'), (c) {
          calls.add(c);
          return null;
        });
    await TrayService(onLeftClick: () {}).init();
    // Windows keeps the name the icon is added with; a Mac needs the icon
    // first; Linux ignores it.
    expect(
      calls.map((c) => c.method),
      Platform.isWindows
          ? ['setToolTip', 'setIcon']
          : ['setIcon', if (Platform.isMacOS) 'setToolTip'],
    );
    for (final c in calls.where((c) => c.method == 'setToolTip')) {
      expect((c.arguments as Map)['toolTip'], 'Tilawa');
    }
  });
}
