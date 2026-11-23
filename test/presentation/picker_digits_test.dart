import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/presentation/library/widgets/surah_picker_panel.dart';
import 'package:tilawa/presentation/library/widgets/verse_picker_panel.dart';
import 'package:tilawa/presentation/player/providers/player_controller.dart';
import 'package:tilawa/presentation/player/providers/player_state.dart';

/// The pickers read numbers in the digits an Arabic or Persian keyboard
/// types: "١٨" finds Al-Kahf, "٢:٢٥٥" offers Ayat al-Kursi, "٢٥٥" lists
/// verse 255.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<void> show(WidgetTester tester, Widget panel) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [playerProvider.overrideWith(_InSurah2.new)],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: panel),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
  }

  testWidgets('a surah number in Arabic-Indic digits', (tester) async {
    await show(tester, SurahPickerPanel(onClose: () {}));
    await type(tester, '١٨'); // ١٨
    expect(find.text('Al-Kahf'), findsOneWidget);
    expect(find.text('Surah 17'), findsNothing);
  });

  testWidgets('a verse reference in Arabic and Persian digits', (tester) async {
    await show(tester, SurahPickerPanel(onClose: () {}));
    await type(tester, '٢:٢٥٥'); // ٢:٢٥٥
    expect(find.text('Go to Al-Baqarah, verse 255'), findsOneWidget);
    await type(tester, '۲:۲۵۵'); // ۲:۲۵۵
    expect(find.text('Go to Al-Baqarah, verse 255'), findsOneWidget);
  });

  testWidgets('a verse number in Arabic-Indic digits', (tester) async {
    await show(tester, VersePickerPanel(onClose: () {}));
    await type(tester, '٢٥٥'); // ٢٥٥
    expect(find.text('255'), findsOneWidget);
    expect(find.text('254'), findsNothing);
  });
}

/// A player in Al-Baqarah, with all 114 surahs listed.
class _InSurah2 extends PlayerController {
  @override
  PlayerState build() => PlayerState(
    surah: 2,
    reciterId: 7,
    loading: false,
    chapters: [
      for (var n = 1; n <= 114; n++)
        Surah(
          number: n,
          nameSimple: switch (n) {
            2 => 'Al-Baqarah',
            18 => 'Al-Kahf',
            _ => 'Surah $n',
          },
          nameArabic: 'سورة',
          translatedName: 'Chapter',
          versesCount: n == 2 ? 286 : 10,
          revelationPlace: 'makkah',
          bismillahPre: true,
        ),
    ],
  );
}
