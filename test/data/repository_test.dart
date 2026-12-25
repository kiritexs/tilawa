import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tilawa/core/errors/failure.dart';
import 'package:tilawa/core/network/api_client.dart';
import 'package:tilawa/data/datasources/remote/qul_remote_data_source.dart';
import 'package:tilawa/data/datasources/remote/quran_remote_data_source.dart';
import 'package:tilawa/data/repositories/quran_repository_impl.dart';
import 'package:tilawa/domain/entities/recitation.dart';

/// The repository over fake servers: what is cached, what is asked again,
/// and what a strange reply becomes.
void main() {
  Map<String, Object?> verse(int n, {bool words = false}) => {
    'verse_key': '1:$n',
    'timestamp_from': (n - 1) * 1000,
    'timestamp_to': n * 1000,
    'segments': words
        ? [
            [1, (n - 1) * 1000, n * 1000],
          ]
        : const <Object>[],
  };

  ApiClient api(http.Response Function(Uri) answer) => ApiClient(
    baseUrl: 'https://x',
    client: MockClient((r) async => answer(r.url)),
  );

  http.Response json(Object body) => http.Response(jsonEncode(body), 200);

  http.Response quranCom(Uri u) => json({
    'audio_file': {
      'audio_url': u.path,
      'timestamps': [verse(1), verse(2)],
    },
  });

  http.Response qulReply() => json({
    'audio': {'url': 'qul'},
    'segments': {
      '1:1': {
        'time_from': 0,
        'time_to': 1000,
        'segments': [
          [1, 0, 1000],
        ],
      },
    },
  });
  http.Response down() => http.Response('', 503);

  test('a passing QUL failure is not kept for the session', () async {
    var up = false;
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api(quranCom)),
      qul: QulRemoteDataSource(api((_) => up ? qulReply() : down())),
    );
    var time = DateTime(2026);
    repo.now = () => time;
    expect((await repo.recitation(13, 1)).sync, SyncQuality.verses);
    up = true;
    expect(
      (await repo.recitation(13, 1)).sync,
      SyncQuality.verses,
      reason: 'not asked again at once: a hanging server takes 20 s',
    );
    time = time.add(QuranRepositoryImpl.retryAfter);
    expect((await repo.recitation(13, 1)).sync, SyncQuality.words);
  });

  test('an old failure does not cost a good answer', () async {
    var up = false;
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api((u) => up ? quranCom(u) : down())),
      qul: QulRemoteDataSource(api((_) => up ? qulReply() : down())),
    );
    var time = DateTime(2026);
    repo.now = () => time;
    await expectLater(repo.recitation(13, 1), throwsA(isA<ServerFailure>()));
    up = true;
    expect((await repo.recitation(13, 1)).sync, SyncQuality.words);
    up = false;
    time = time.add(QuranRepositoryImpl.retryAfter * 2);
    expect((await repo.recitation(13, 1)).sync, SyncQuality.words);
  });

  group('whether a long recording has one bitrate', () {
    late List<String> asked;
    late bool? answer;
    late QuranRepositoryImpl repo;

    setUp(() {
      asked = [];
      answer = true;
      repo = QuranRepositoryImpl(
        QuranRemoteDataSource(
          api(
            (u) => json({
              'audio_file': {
                'audio_url': u.path,
                'timestamps': [
                  verse(1),
                  if (u.path.endsWith('/2'))
                    {...verse(2), 'timestamp_to': 7200000},
                ],
              },
            }),
          ),
        ),
        evenBitrate: (url) async {
          asked.add(url);
          return answer;
        },
      );
    });

    test('is asked once, and not for a short one', () async {
      expect((await repo.recitation(7, 2)).evenBitrate, isTrue);
      expect((await repo.recitation(7, 2)).evenBitrate, isTrue);
      expect(asked, ['/chapter_recitations/7/2']);
      expect((await repo.recitation(7, 1)).evenBitrate, isFalse);
      expect(asked, hasLength(1));
    });

    test("isn't asked when only the timings are wanted", () async {
      final r = await repo.recitation(7, 2, toPlay: false);
      expect((r.timings.length, r.evenBitrate), (2, false));
      expect(asked, isEmpty);
      expect((await repo.recitation(7, 2)).evenBitrate, isTrue);
    });

    test('is no when it varies', () async {
      answer = false;
      expect((await repo.recitation(7, 2)).evenBitrate, isFalse);
    });

    test("is no for a while when it can't be told", () async {
      var time = DateTime(2026);
      repo.now = () => time;
      answer = null;
      expect((await repo.recitation(7, 2)).evenBitrate, isFalse);
      answer = true;
      expect((await repo.recitation(7, 2)).evenBitrate, isFalse);
      time = time.add(QuranRepositoryImpl.retryAfter);
      expect((await repo.recitation(7, 2)).evenBitrate, isTrue);
    });
  });

  test('a fallback serves on when asking again fails', () async {
    var up = true;
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api((u) => up ? quranCom(u) : down())),
      qul: QulRemoteDataSource(api((_) => down())),
    );
    var time = DateTime(2026);
    repo.now = () => time;
    expect((await repo.recitation(13, 1)).sync, SyncQuality.verses);
    up = false;
    time = time.add(QuranRepositoryImpl.retryAfter);
    expect((await repo.recitation(13, 1)).sync, SyncQuality.verses);
  });

  test("QUL's timings stay when only the probe is asked again", () async {
    var up = true;
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api(quranCom)),
      qul: QulRemoteDataSource(
        api(
          (_) => up
              ? json({
                  'audio': {'url': 'qul'},
                  'segments': {
                    '1:1': {
                      'time_from': 0,
                      'time_to': 7200000,
                      'segments': [
                        [1, 0, 7200000],
                      ],
                    },
                  },
                })
              : down(),
        ),
      ),
      evenBitrate: (_) async => null,
    );
    var time = DateTime(2026);
    repo.now = () => time;
    expect((await repo.recitation(13, 1)).audioUrl, 'qul');
    up = false;
    time = time.add(QuranRepositoryImpl.retryAfter);
    expect((await repo.recitation(13, 1)).audioUrl, 'qul');
  });

  test('timings known to be wrong are left out, the sound is kept', () async {
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api(quranCom)),
      qul: QulRemoteDataSource(api((_) => down())),
    );
    Future<(bool, SyncQuality)> of(int reciter, int surah) async {
      final r = await repo.recitation(reciter, surah);
      expect(r.audioUrl, '/chapter_recitations/$reciter/$surah');
      return (r.timings.isEmpty, r.sync);
    }

    expect(await of(163, 1), (true, SyncQuality.none));
    expect(await of(19, 67), (true, SyncQuality.none));
    expect(await of(19, 68), (false, SyncQuality.verses));
    // QUL has the right ones; without it, none is better than wrong.
    expect(await of(3, 4), (true, SyncQuality.none));
    expect(await of(3, 2), (false, SyncQuality.verses));
  });

  test("Minshawi's mujawwad plays from where it still is", () async {
    final repo = QuranRepositoryImpl(QuranRemoteDataSource(api((_) => down())));
    final r = await repo.recitation(8, 7);
    expect(r.audioUrl, endsWith('/minshawi_mujawwad/007.mp3'));
    expect((r.timings.isEmpty, r.sync), (true, SyncQuality.none));
  });

  test('the list promises no text for reciters whose timings are wrong', () {
    final repo = QuranRepositoryImpl(QuranRemoteDataSource(api(quranCom)));
    for (final id in [8, 122, 163]) {
      final r = repo.reciters().firstWhere((r) => r.id == id);
      expect(r.sync, SyncQuality.none, reason: '$id');
    }
  });

  test("QUL times the one surah that quran.com's timings don't fit", () async {
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api(quranCom)),
      qul: QulRemoteDataSource(api((_) => qulReply())),
    );
    expect((await repo.recitation(2, 2)).audioUrl, 'qul');
    expect((await repo.recitation(2, 3)).audioUrl, isNot('qul'));
    expect((await repo.recitation(7, 2)).audioUrl, isNot('qul'));
  });

  test('QUL recordings known to fold the basmala in are marked', () async {
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api(quranCom)),
      qul: QulRemoteDataSource(api((_) => qulReply())),
    );
    expect((await repo.recitation(129, 1)).foldsBasmala, isTrue);
    expect((await repo.recitation(13, 1)).foldsBasmala, isFalse);
  });

  test('an empty tafsir is a bad reply, not an answer', () async {
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api((_) => json({'tafsirs': <Object>[]}))),
    );
    await expectLater(
      repo.translation(16, 1),
      throwsA(isA<BadResponseFailure>()),
    );
  });

  test('a surah QUL does not have is asked for once', () async {
    var asked = 0;
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(api(quranCom)),
      qul: QulRemoteDataSource(
        api((_) {
          asked++;
          return http.Response('', 404);
        }),
      ),
    );
    await repo.recitation(13, 1);
    await repo.recitation(13, 1);
    expect(asked, 1);
  });

  test('quran.com timings out of order come out in order', () async {
    final repo = QuranRepositoryImpl(
      QuranRemoteDataSource(
        api(
          (_) => json({
            'audio_file': {
              'audio_url': 'a',
              'timestamps': [
                for (final n in [3, 4, 1, 2]) verse(n, words: true),
              ],
            },
          }),
        ),
      ),
    );
    final t = (await repo.recitation(9, 1)).timings;
    expect([for (final x in t) x.verseNumber], [1, 2, 3, 4]);
  });

  group('a reply without our shape is a BadResponseFailure, not cached:', () {
    for (final (name, body) in [
      ('nothing', <String, Object?>{}),
      ('null', {'chapters': null}),
      ('an empty list', {'chapters': <Object>[]}),
      (
        'an odd item',
        {
          'chapters': [3],
        },
      ),
    ]) {
      test(name, () async {
        var good = false;
        final repo = QuranRepositoryImpl(
          QuranRemoteDataSource(
            api(
              (_) => json(
                good
                    ? {
                        'chapters': [
                          {'id': 1, 'name_simple': 'Al-Fatihah'},
                        ],
                      }
                    : body,
              ),
            ),
          ),
        );
        await expectLater(repo.chapters(), throwsA(isA<BadResponseFailure>()));
        good = true;
        expect((await repo.chapters()).single.nameSimple, 'Al-Fatihah');
      });
    }
  });
}
