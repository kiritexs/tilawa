import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/app.dart';
import 'package:tilawa/bootstrap/bootstrap.dart';
import 'package:tilawa/bootstrap/startup_error.dart';

Future<void> main(List<String> args) async {
  final Bootstrap boot;
  try {
    boot = await Bootstrap.start(args);
  } catch (e, stack) {
    // E.g. libmpv missing on Linux: say so instead of running windowless.
    debugPrint('Startup failed: $e\n$stack');
    return showStartupError(e);
  }
  runApp(
    UncontrolledProviderScope(
      container: boot.container,
      child: const TilawaApp(),
    ),
  );
}
