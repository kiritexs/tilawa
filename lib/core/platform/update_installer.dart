import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// A download whose SHA-256 isn't the one its release lists: it was
/// deleted, and nothing was run.
class ChecksumMismatch implements Exception {
  const ChecksumMismatch(this.fileName);
  final String fileName;
  @override
  String toString() => 'ChecksumMismatch($fileName)';
}

/// The system side of updating: the running app's version, saving and
/// checking a downloaded installer, and handing it to the system. Never
/// installs anything by itself: [run] is only called after the user
/// chose to update.
class UpdateInstaller {
  /// The running app's version, from the build ("1.0.0").
  Future<String> appVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  /// Saves [bytes] as [fileName] in a temporary folder, reporting the
  /// bytes received so far, then checks the file against [expectedSha256]
  /// (lower-case hex). A mismatch deletes the file and throws
  /// [ChecksumMismatch].
  Future<File> save(
    Stream<List<int>> bytes,
    String fileName, {
    required String expectedSha256,
    void Function(int received)? onReceived,
  }) async {
    final dir = Directory(
      '${(await getTemporaryDirectory()).path}${Platform.pathSeparator}tilawa-update',
    );
    await dir.create(recursive: true);
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in bytes) {
        sink.add(chunk);
        received += chunk.length;
        onReceived?.call(received);
      }
    } finally {
      await sink.close();
    }
    final digest = await sha256.bind(file.openRead()).first;
    if (digest.toString() != expectedSha256.toLowerCase()) {
      await file.delete();
      throw ChecksumMismatch(fileName);
    }
    return file;
  }

  /// Hands a checked installer to the system: on Windows the setup runs
  /// (it closes Tilawa, upgrades it in place, no admin rights needed); on
  /// macOS the .dmg opens for the user to drag Tilawa to Applications.
  Future<void> run(File installer) async {
    if (Platform.isWindows) {
      await Process.start(
        installer.path,
        const [],
        mode: ProcessStartMode.detached,
      );
    } else if (Platform.isMacOS) {
      await Process.run('open', [installer.path]);
    } else {
      await openPage(installer.parent.path);
    }
  }

  /// Opens [url] (a web page, or a folder) with the system's default app.
  Future<void> openPage(String url) async {
    if (Platform.isWindows) {
      await Process.start('explorer.exe', [
        url,
      ], mode: ProcessStartMode.detached);
    } else if (Platform.isMacOS) {
      await Process.run('open', [url]);
    } else {
      await Process.start('xdg-open', [url], mode: ProcessStartMode.detached);
    }
  }
}
