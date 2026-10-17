import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The layer rules from documents/architecture/01-architecture.md §2,
/// enforced. A failure names the file and the import to move.
void main() {
  final files = _libFiles();

  test('no wrong-way imports between layers', () {
    final bad = <String>[];
    for (final f in files) {
      final layer = _layerOf(f.path);
      for (final imp in _imports(f.source)) {
        final target = _targetLayer(imp);
        if (_forbidden[layer]?.contains(target) ?? false) {
          bad.add('${f.path} ($layer) -> $imp ($target)');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('domain is pure Dart: no packages at all', () {
    final bad = [
      for (final f in files)
        if (_layerOf(f.path) == 'domain')
          for (final imp in _imports(f.source))
            if (imp.startsWith('package:') &&
                !imp.startsWith('package:tilawa/domain/'))
              '${f.path} -> $imp',
    ];
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('only core/storage/ uses SharedPreferences', () {
    final bad = [
      for (final f in files)
        if (!f.path.startsWith('core/storage/') &&
            _imports(
              f.source,
            ).any((i) => i.startsWith('package:shared_preferences/')))
          f.path,
    ];
    expect(bad, isEmpty, reason: 'Go through KeyValueStore: ${bad.join(', ')}');
  });

  test('only core/network/ speaks HTTP', () {
    final bad = [
      for (final f in files)
        if (!f.path.startsWith('core/network/') &&
            _imports(f.source).any((i) => i.startsWith('package:http/')))
          f.path,
    ];
    expect(bad, isEmpty, reason: 'Go through ApiClient: ${bad.join(', ')}');
  });

  test('no file grows past $_budget lines', () {
    final bad = [
      for (final f in files)
        // gen-l10n output grows with the ARB files; it isn't hand-written.
        if (!f.path.startsWith('presentation/l10n/gen/') &&
            '\n'.allMatches(f.source).length > _budget)
          f.path,
    ];
    expect(bad, isEmpty, reason: 'Split these: ${bad.join(', ')}');
  });
}

const _budget = 600; // as in Spanime-refactor

/// What each layer must not import. `root` is main.dart and app.dart,
/// which sit with bootstrap/ above every layer.
const _forbidden = <String, Set<String>>{
  'domain': {'core', 'data', 'presentation', 'bootstrap', 'root'},
  'core': {'domain', 'data', 'presentation', 'bootstrap', 'root'},
  'data': {'presentation', 'bootstrap', 'root'},
  'presentation': {'data', 'bootstrap', 'root'},
};

typedef _LibFile = ({String path, String source});

List<_LibFile> _libFiles() => [
  for (final e in Directory('lib').listSync(recursive: true))
    if (e is File && e.path.endsWith('.dart'))
      (
        path: e.path.replaceAll(r'\', '/').substring('lib/'.length),
        source: e.readAsStringSync(),
      ),
];

final _importRe = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

Iterable<String> _imports(String source) =>
    _importRe.allMatches(source).map((m) => m.group(1)!);

String _layerOf(String path) {
  if (path == 'main.dart' || path == 'app.dart') return 'root';
  return path.split('/').first;
}

String _targetLayer(String import) {
  const own = 'package:tilawa/';
  if (!import.startsWith(own)) return 'external';
  return _layerOf(import.substring(own.length));
}
