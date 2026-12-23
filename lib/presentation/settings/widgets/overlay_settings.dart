import 'package:material_ui/material_ui.dart';
import 'package:tilawa/core/theme/app_tokens.dart';
import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';
import 'package:tilawa/domain/entities/quran.dart';
import 'package:tilawa/presentation/widgets/common/pressable.dart';
import 'package:tilawa/presentation/widgets/common/quran_text.dart';

/// What the floating lyrics will look like, drawn over a busy stand-in
/// for the desktop so the background's transparency shows.
class OverlayPreview extends StatelessWidget {
  const OverlayPreview({
    super.key,
    required this.face,
    required this.text,
    required this.plate,
    required this.opacity,
    required this.textScale,
  });

  /// The Qur'an font in use, as in the lyrics themselves.
  final QuranFace face;
  final Color text;
  final Color plate;
  final double opacity;
  final double textScale;

  static const _past = Word(
    position: 1,
    text: 'ٱلْحَمْدُ لِلَّهِ',
    textQpc: 'ٱلۡحَمۡدُ لِلَّهِ',
  );
  static const _active = Word(position: 2, text: 'رَبِّ', textQpc: 'رَبِّ');
  static const _upcoming = Word(
    position: 3,
    text: 'ٱلْعَـٰلَمِينَ',
    textQpc: 'ٱلۡعَٰلَمِينَ',
  );

  @override
  Widget build(BuildContext context) {
    final c = OverlayStyle.palette(text: text, plate: plate, opacity: opacity);
    final base = AppTypography.quran(
      (17 * textScale).clamp(12.0, 30.0),
      face,
    ).copyWith(shadows: OverlayStyle.outline(text, opacity));
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: CustomPaint(
        painter: _DesktopPainter(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: c.panel,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            alignment: Alignment.center,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${_past.textFor(face)} ',
                    style: base.copyWith(color: c.wordPast),
                  ),
                  TextSpan(
                    text: '${_active.textFor(face)} ',
                    style: base.copyWith(color: c.wordActive),
                  ),
                  TextSpan(
                    text: _upcoming.textFor(face),
                    style: base.copyWith(color: c.wordUpcoming),
                  ),
                ],
              ),
              textDirection: TextDirection.rtl,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
            ),
          ),
        ),
      ),
    );
  }
}

/// Light and dark stripes plus a few "windows", like a real desktop.
class _DesktopPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF3A6EA5),
            Color(0xFFE8E2D4),
            Color(0xFF1C1C22),
            Color(0xFFF6F6F6),
          ],
          stops: [0, 0.4, 0.65, 1],
        ).createShader(r),
    );
    final win = Paint()..color = const Color(0xCCFFFFFF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.08, size.height * 0.15, 90, 40),
        const Radius.circular(4),
      ),
      win,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.62, size.height * 0.45, 110, 50),
        const Radius.circular(4),
      ),
      win..color = const Color(0xCC101014),
    );
  }

  @override
  bool shouldRepaint(_DesktopPainter old) => false;
}

/// A label over a row of colour dots; the chosen one is ringed.
class SwatchPicker extends StatelessWidget {
  const SwatchPicker({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final List<(String, Color)> options;
  final int value;
  final ValueChanged<int> onChanged;

  /// The swatch's name in the interface language; [name] (English, from
  /// core) when there is no translation.
  static String _colourName(AppLocalizations l, String name) => switch (name) {
    'White' => l.overlayColorWhite,
    'Cream' => l.overlayColorCream,
    'Gold' => l.overlayColorGold,
    'Mint' => l.overlayColorMint,
    'Sky' => l.overlayColorSky,
    'Rose' => l.overlayColorRose,
    'Ink' => l.overlayColorInk,
    'Black' => l.overlayColorBlack,
    'Night' => l.overlayColorNight,
    'Slate' => l.overlayColorSlate,
    'Navy' => l.overlayColorNavy,
    'Forest' => l.overlayColorForest,
    'Umber' => l.overlayColorUmber,
    'Paper' => l.overlayColorPaper,
    _ => name,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final swatches = Wrap(
      spacing: 4,
      runSpacing: 2,
      children: [
        for (final (name, color) in options)
          Tooltip(
            message: _colourName(l, name),
            excludeFromSemantics: true,
            child: Pressable(
              label: _colourName(l, name),
              selected: color.toARGB32() == value,
              radius: AppRadius.pill,
              padding: const EdgeInsets.all(3),
              onTap: () => onChanged(color.toARGB32()),
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.toARGB32() == value
                        ? context.colors.accent
                        : context.colors.stroke,
                    width: color.toARGB32() == value ? 2 : 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.ui(13, color: context.colors.textPrimary),
          ),
          const SizedBox(height: 4),
          swatches,
        ],
      ),
    );
  }
}
