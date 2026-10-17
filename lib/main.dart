import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tilawa/app.dart';
import 'package:tilawa/bootstrap/bootstrap.dart';

Future<void> main(List<String> args) async {
  final boot = await Bootstrap.start(args);
  runApp(
    UncontrolledProviderScope(
      container: boot.container,
      child: const TilawaApp(),
    ),
  );
}
