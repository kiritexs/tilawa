import 'package:material_ui/material_ui.dart';

/// Every colour that depends on the theme. Widgets read it with
/// `context.colors`; nothing in presentation hard-codes a colour.
class TilawaColors extends ThemeExtension<TilawaColors> {
  const TilawaColors({
    required this.id,
    required this.brightness,
    required this.background,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.wordActive,
    required this.wordPast,
    required this.wordUpcoming,
    required this.glass,
    required this.glassStrong,
    required this.stroke,
    required this.panel,
    required this.tooltip,
    required this.accent,
    required this.playFill,
    required this.playIcon,
    required this.auroraStrength,
    required this.mushafFrame,
  });

  /// Matches the stored setting (`AppSettings.theme`).
  final String id;
  final Brightness brightness;
  final Color background;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// The spoken word as it fills, words already recited, words to come.
  final Color wordActive;
  final Color wordPast;
  final Color wordUpcoming;

  final Color glass;
  final Color glassStrong;
  final Color stroke;

  /// Fill of the frosted panels (pickers, settings).
  final Color panel;
  final Color tooltip;

  /// Toggles, selection, the verse ornament.
  final Color accent;
  final Color playFill;
  final Color playIcon;

  /// 1 = the full drifting aurora; 0 = plain background.
  final double auroraStrength;

  /// Draw an ornamental page frame around the verse (Mushaf theme).
  final bool mushafFrame;

  /// The spoken word's halo for a surah's palette: its bright glow on
  /// dark themes, a deeper tone on paper.
  Color glowFor(SurahPalette p) => brightness == Brightness.dark
      ? p.glow
      // Deep enough to read as text (a chosen row's number).
      : Color.lerp(Color.lerp(p.mid, accent, 0.35), wordActive, 0.22)!;

  /// The default: the verse is the brightest thing on screen.
  static const night = TilawaColors(
    id: 'night',
    brightness: Brightness.dark,
    background: Color(0xFF07080C),
    textPrimary: Color(0xF5FFFFFF),
    textSecondary: Color(0xB0FFFFFF),
    textTertiary: Color(0x7DFFFFFF),
    wordActive: Color(0xFFFFFFFF),
    wordPast: Color(0xEBFFFFFF),
    wordUpcoming: Color(0x47FFFFFF),
    glass: Color(0x14FFFFFF),
    glassStrong: Color(0x1FFFFFFF),
    stroke: Color(0x1AFFFFFF),
    panel: Color(0xC40B0C12),
    tooltip: Color(0xEE15161C),
    accent: Color(0xFFFFD68C),
    playFill: Color(0xFFFFFFFF),
    playIcon: Color(0xFF0B0C10),
    auroraStrength: 1,
    mushafFrame: false,
  );

  /// Daylight: soft off-white, ink text, a faint pastel aurora.
  static const light = TilawaColors(
    id: 'light',
    brightness: Brightness.light,
    background: Color(0xFFF6F4EF),
    textPrimary: Color(0xF01A1A1C),
    textSecondary: Color(0xBE1A1A1C),
    textTertiary: Color(0xA31A1A1C),
    wordActive: Color(0xFF111114),
    wordPast: Color(0xE6111114),
    wordUpcoming: Color(0x40111114),
    glass: Color(0x0D000000),
    glassStrong: Color(0x17000000),
    stroke: Color(0x1A000000),
    panel: Color(0xE6FBFAF7),
    tooltip: Color(0xF2FFFFFF),
    accent: Color(0xFF82590F),
    playFill: Color(0xFF16161A),
    playIcon: Color(0xFFFFFFFF),
    auroraStrength: 0.35,
    mushafFrame: false,
  );

  /// A printed mushaf: cream paper, dark ink, gilded ornament, a frame.
  static const mushaf = TilawaColors(
    id: 'mushaf',
    brightness: Brightness.light,
    background: Color(0xFFF2E6CC),
    textPrimary: Color(0xF52A1C0C),
    textSecondary: Color(0xC42A1C0C),
    textTertiary: Color(0xAA2A1C0C),
    wordActive: Color(0xFF1E1408),
    wordPast: Color(0xE61E1408),
    wordUpcoming: Color(0x472A1C0C),
    glass: Color(0x0F5C3A12),
    glassStrong: Color(0x1A5C3A12),
    stroke: Color(0x295C3A12),
    panel: Color(0xEEF5EBD5),
    tooltip: Color(0xF5F8F0DE),
    accent: Color(0xFF7C5518),
    playFill: Color(0xFF3A2610),
    playIcon: Color(0xFFF2E6CC),
    auroraStrength: 0,
    mushafFrame: true,
  );

  static const all = [night, light, mushaf];

  static TilawaColors byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => night);

  @override
  TilawaColors copyWith() => this;

  /// Lets a theme switch animate: colours blend, the rest flips halfway.
  @override
  TilawaColors lerp(TilawaColors? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    final o = t < 0.5 ? this : other;
    return TilawaColors(
      id: o.id,
      brightness: o.brightness,
      background: c(background, other.background),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      wordActive: c(wordActive, other.wordActive),
      wordPast: c(wordPast, other.wordPast),
      wordUpcoming: c(wordUpcoming, other.wordUpcoming),
      glass: c(glass, other.glass),
      glassStrong: c(glassStrong, other.glassStrong),
      stroke: c(stroke, other.stroke),
      panel: c(panel, other.panel),
      tooltip: c(tooltip, other.tooltip),
      accent: c(accent, other.accent),
      playFill: c(playFill, other.playFill),
      playIcon: c(playIcon, other.playIcon),
      auroraStrength:
          auroraStrength + (other.auroraStrength - auroraStrength) * t,
      mushafFrame: o.mushafFrame,
    );
  }
}

/// The floating lyrics' look: the user's text colour on the user's plate,
/// independent of the app theme (the overlay sits on other apps, not on
/// Tilawa's background).
abstract final class OverlayStyle {
  static const textColors = <(String, Color)>[
    ('White', Color(0xFFFFFFFF)),
    ('Cream', Color(0xFFFFEBC7)),
    ('Gold', Color(0xFFFFD68C)),
    ('Mint', Color(0xFFB8F2D6)),
    ('Sky', Color(0xFFBFE1FF)),
    ('Rose', Color(0xFFFFC8D5)),
    ('Ink', Color(0xFF141416)),
  ];

  static const plateColors = <(String, Color)>[
    ('Black', Color(0xFF000000)),
    ('Night', Color(0xFF0B0C12)),
    ('Slate', Color(0xFF1F2633)),
    ('Navy', Color(0xFF0D1A36)),
    ('Forest', Color(0xFF0D2A21)),
    ('Umber', Color(0xFF2B1D0D)),
    ('Paper', Color(0xFFF4ECDC)),
  ];

  /// Night with the text and plate swapped for the user's: words fill to
  /// [text], recited ones stay near it, upcoming ones are a faint version.
  static TilawaColors palette({
    required Color text,
    required Color plate,
    required double opacity,
  }) {
    final dark = text.computeLuminance() > 0.4;
    final like = dark ? TilawaColors.night : TilawaColors.light;
    return TilawaColors(
      id: 'overlay',
      brightness: dark ? Brightness.dark : Brightness.light,
      background: Colors.transparent,
      textPrimary: text.withValues(alpha: 0.96),
      textSecondary: text.withValues(alpha: 0.72),
      textTertiary: text.withValues(alpha: 0.58),
      wordActive: text,
      wordPast: text.withValues(alpha: 0.9),
      wordUpcoming: text.withValues(alpha: 0.36),
      glass: text.withValues(alpha: 0.08),
      glassStrong: text.withValues(alpha: 0.14),
      stroke: text.withValues(alpha: 0.12),
      panel: plate.withValues(alpha: opacity),
      tooltip: like.tooltip,
      accent: like.accent,
      playFill: text,
      playIcon: plate,
      auroraStrength: 0,
      mushafFrame: false,
    );
  }

  /// A halo around each glyph, so text stays readable over anything once
  /// the plate is see-through; fades out as the plate becomes solid.
  static List<Shadow> outline(Color text, double opacity) {
    final k = (1 - opacity / 0.6).clamp(0.0, 1.0);
    if (k == 0) return const [];
    final halo = text.computeLuminance() > 0.4
        ? const Color(0xFF000000)
        : const Color(0xFFFFFFFF);
    return [
      Shadow(color: halo.withValues(alpha: 0.9 * k), blurRadius: 2),
      Shadow(color: halo.withValues(alpha: 0.7 * k), blurRadius: 6),
      Shadow(color: halo.withValues(alpha: 0.4 * k), blurRadius: 14),
    ];
  }
}

extension TilawaColorsX on BuildContext {
  TilawaColors get colors =>
      Theme.of(this).extension<TilawaColors>() ?? TilawaColors.night;
}

/// The aurora behind the verse. Each surah gets a palette so moving through
/// the mushaf feels like moving through rooms.
class SurahPalette {
  const SurahPalette(this.deep, this.mid, this.glow);
  final Color deep;
  final Color mid;

  /// The highlight color: the spoken word's halo and the accent.
  final Color glow;

  static SurahPalette lerp(SurahPalette a, SurahPalette b, double t) =>
      SurahPalette(
        Color.lerp(a.deep, b.deep, t)!,
        Color.lerp(a.mid, b.mid, t)!,
        Color.lerp(a.glow, b.glow, t)!,
      );

  static const all = <SurahPalette>[
    SurahPalette(
      Color(0xFF0B3D3A),
      Color(0xFF1F7A6B),
      Color(0xFFF2CF8A),
    ), // emerald
    SurahPalette(
      Color(0xFF3A1A24),
      Color(0xFFB0503A),
      Color(0xFFFFC27A),
    ), // dusk
    SurahPalette(
      Color(0xFF141A46),
      Color(0xFF3D4DB7),
      Color(0xFFB3A6FF),
    ), // indigo
    SurahPalette(
      Color(0xFF06283D),
      Color(0xFF136BC2),
      Color(0xFF7FD3FF),
    ), // ocean
    SurahPalette(
      Color(0xFF2B1330),
      Color(0xFF8E3B6B),
      Color(0xFFFFB3C8),
    ), // rose
    SurahPalette(
      Color(0xFF1C2812),
      Color(0xFF5C7A29),
      Color(0xFFEBD27A),
    ), // olive
    SurahPalette(
      Color(0xFF071E26),
      Color(0xFF0F6E77),
      Color(0xFF8AF0DD),
    ), // lagoon
    SurahPalette(
      Color(0xFF2A1708),
      Color(0xFFA8560F),
      Color(0xFFFFCF7A),
    ), // amber
  ];

  static SurahPalette forSurah(int surah) => all[(surah - 1) % all.length];
}

abstract final class AppSpace {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
}

abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 14.0;
  static const lg = 22.0;
  static const pill = 999.0;
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 160);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 650);
  static const emphasized = Cubic(0.2, 0, 0, 1);
}
