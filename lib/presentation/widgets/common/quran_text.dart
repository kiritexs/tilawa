import 'package:tilawa/core/theme/app_typography.dart';
import 'package:tilawa/domain/entities/quran.dart';

extension QuranWordText on Word {
  /// The word spelled the way [face] is drawn for. Shown as one text run:
  /// splitting marks into their own runs (to restyle them) detaches them
  /// from their letters.
  String textFor(QuranFace face) => switch (face.encoding) {
    QuranEncoding.unicode => text,
    QuranEncoding.kingFahd => textQpc,
  };
}
