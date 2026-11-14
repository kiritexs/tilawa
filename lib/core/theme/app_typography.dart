import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// The three voices of the app: Qur'anic script, Arabic UI, Latin UI.
abstract final class AppTypography {
  /// True while the interface is in a right-to-left language (set by the
  /// app root). Arabic letters join, so letter-spacing is dropped then.
  static bool rtl = false;

  /// Qur'anic text in the chosen [face] (bundled, works offline).
  ///
  /// Letter spacing is pinned to 0: the theme's text styles carry some,
  /// and any letter spacing makes Flutter turn off the font's ligatures,
  /// which the Qur'anic faces draw marks with (يَٰٓ lost its small alif
  /// and put the madda on the fatha).
  static TextStyle quran(double size, [QuranFace face = QuranFace.fallback]) =>
      TextStyle(
        fontFamily: face.family,
        fontSize: size * face.sizeScale,
        height: face.lineHeight,
        letterSpacing: 0,
      );

  static TextStyle arabicUi(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
  }) => GoogleFonts.notoKufiArabic(
    fontSize: size,
    fontWeight: weight,
    height: 1.4,
    color: color,
  );

  static TextStyle ui(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double letterSpacing = 0,
  }) =>
      GoogleFonts.manrope(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: rtl ? 0 : letterSpacing,
        height: 1.3,
      ).copyWith(
        // Manrope has no Arabic letters: translated labels, reciter and surah
        // names fall back to Noto Kufi Arabic instead of a system font.
        fontFamilyFallback: [
          GoogleFonts.notoKufiArabic(fontWeight: weight).fontFamily!,
        ],
      );

  /// Small caps-style overline used for section labels.
  static TextStyle overline(Color color) =>
      ui(10.5, weight: FontWeight.w700, color: color, letterSpacing: 1.4);
}

/// A bundled Qur'an typeface and how it wants to be set. Ids are what the
/// settings store, so the domain never sees a font name.
class QuranFace {
  const QuranFace({
    required this.id,
    required this.family,
    required this.label,
    required this.note,
    this.lineHeight = 2.0,
    this.sizeScale = 1.0,
    this.encoding = QuranEncoding.unicode,
  });

  final String id;
  final String family;
  final String label;
  final String note;
  final double lineHeight;

  /// Faces differ in apparent size at the same point size.
  final double sizeScale;

  /// Which text the face is drawn for.
  final QuranEncoding encoding;

  /// The King Fahd Complex's Hafs, edited
  /// (documents/fonts/01-huda-font-plan.md). The id predates the edit and
  /// stays, since settings store it.
  static const kfgqpc2010 = QuranFace(
    id: 'kfgqpc-2010',
    family: 'Tilawa Hafs',
    label: 'Tilawa Hafs',
    note: "King Fahd Complex's Hafs, with mushaf marks fixed",
    // Its letters are drawn small for the em (alif 0.64 em, Scheherazade
    // 0.71): at the same size its stacked marks blur into one another.
    sizeScale: 1.15,
    encoding: QuranEncoding.kingFahd,
  );
  static const amiriQuran = QuranFace(
    id: 'amiri-quran',
    family: 'Amiri Quran',
    label: 'Amiri Quran',
    note: 'Classic Naskh, open licence',
    lineHeight: 2.05,
  );
  static const scheherazadeNew = QuranFace(
    id: 'scheherazade-new',
    family: 'Scheherazade New',
    label: 'Scheherazade New',
    note: "SIL, very complete Qur'anic marks, open licence",
    lineHeight: 1.9,
    sizeScale: 1.08,
    encoding: QuranEncoding.kingFahd,
  );

  static const all = [kfgqpc2010, amiriQuran, scheherazadeNew];
  static const fallback = kfgqpc2010;

  static QuranFace byId(String id) =>
      all.firstWhere((f) => f.id == id, orElse: () => fallback);
}

/// How Qur'anic text is spelled in Unicode. The two differ in the sukun
/// (U+0652 vs the mushaf's U+06E1), the dagger alif (after a tatweel or
/// not) and open tanween. A face drawn for one shows stray bars and the
/// wrong sukun with the other.
enum QuranEncoding {
  /// quran.com's `text_uthmani`.
  unicode,

  /// King Fahd Complex's own, `text_qpc_hafs`.
  kingFahd,
}
