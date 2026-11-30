import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/domain/rules/updates.dart';

/// Which release, its signature and its file are app_self_update's (tested
/// there); Tilawa decides only when to look.
void main() {
  test('a check is due when never made or a day has passed', () {
    final now = DateTime(2026, 11, 28, 12);
    int ago(Duration d) => now.subtract(d).millisecondsSinceEpoch;
    expect(updateCheckDue(now, 0), isTrue);
    expect(updateCheckDue(now, ago(const Duration(hours: 23))), isFalse);
    expect(updateCheckDue(now, ago(const Duration(hours: 24))), isTrue);
  });
}
