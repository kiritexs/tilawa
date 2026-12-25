import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/domain/entities/recitation.dart';
import 'package:tilawa/domain/repositories/repositories.dart';
import 'package:tilawa/domain/rules/word_pacing.dart';
import 'package:tilawa/presentation/player/providers/reference_guide.dart';

/// Each request waits until the test answers it.
class _Repo extends Fake implements QuranRepository {
  final asked = <int>[];
  final answers = <int, Completer<Recitation>>{};

  @override
  Future<Recitation> recitation(
    int reciterId,
    int surah, {
    bool toPlay = true,
  }) {
    asked.add(reciterId);
    return (answers[reciterId] = Completer<Recitation>()).future;
  }
}

void main() {
  test('asks every reference reciter at once, not one after another', () async {
    final repo = _Repo();
    final shapes = referenceShapesFor(
      repo,
      verses: const [],
      surah: 2,
      reciterId: referenceReciters.first,
    );
    await Future<void>.delayed(Duration.zero);
    expect(repo.asked, referenceReciters.skip(1), reason: 'all asked up front');

    // A reference that fails is skipped, not fatal.
    for (final a in repo.answers.values) {
      a.completeError(Exception('offline'));
    }
    expect(await shapes, isEmpty);
  });
}
