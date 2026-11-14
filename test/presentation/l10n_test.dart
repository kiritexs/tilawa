import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tilawa/presentation/l10n/l10n.dart';

/// Since Flutter 3.47 the widgets come from material_ui, which reads its
/// own MaterialLocalizations. The app must hand it that type's Arabic
/// strings, not flutter_localizations' deprecated ones.
void main() {
  testWidgets('the Material widgets get their Arabic strings', (tester) async {
    late MaterialLocalizations material;
    late AppLocalizations app;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Builder(
          builder: (context) {
            material = MaterialLocalizations.of(context);
            app = AppLocalizations.of(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(material.copyButtonLabel, 'نسخ');
    expect(material.okButtonLabel, 'حسنًا');
    expect(app.localeName, 'ar');
  });
}
