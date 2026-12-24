import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// A copy of the stored values that is whole at every moment: written next
/// to the last one, all the way to the disk, and only then put in its
/// place. A crash or a power cut leaves the last one.
class KeptCopy {
  KeptCopy(this._file);

  final File _file;

  /// Empty when there is none, or none that can be read.
  Map<String, String> read() {
    try {
      if (!_file.existsSync()) return const {};
      final json = jsonDecode(_file.readAsStringSync()) as Map;
      return {
        for (final MapEntry(:key, :value) in json.entries)
          if (value is String) '$key': value,
      };
    } on Object catch (e) {
      if (kDebugMode) debugPrint('[settings] copy unreadable: $e');
      return const {};
    }
  }

  /// Not written (a full disk, a locked file) is no reason to fail a save:
  /// the store itself has the values.
  Future<void> write(Map<String, String> values) async {
    try {
      final next = File('${_file.path}.new');
      await next.writeAsString(jsonEncode(values), flush: true);
      await next.rename(_file.path);
    } on FileSystemException catch (e) {
      if (kDebugMode) debugPrint('[settings] copy not written: $e');
    }
  }
}
