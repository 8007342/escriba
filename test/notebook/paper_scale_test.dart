// The paper grows with the system's text size, as far as a card fits
// (r2-card D2).
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook_ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  double growth(Size screen, double scale) {
    final page = NotebookLayout.of(screen).pages.last.size;
    return RuleMetrics.forPage(page, textScale: scale).lineSpacing / RuleMetrics.forPage(page).lineSpacing;
  }

  test('an iPad gets larger text, a phone keeps its own', () {
    for (final screen in const [Size(1180, 820), Size(820, 1180), Size(1194, 834), Size(1024, 1366), Size(1366, 1024), Size(656, 944), Size(590, 820), Size(375, 820), Size(390, 844)]) {
      expect(growth(screen, 0.8), 1, reason: 'never smaller');
      expect(growth(screen, 1.35), inInclusiveRange(1, 1.36));
      expect(growth(screen, 3), growth(screen, 2.5), reason: 'as far as the card fits');
    }
    expect(growth(const Size(1180, 820), 1.24), closeTo(1.24, 0.03));
    expect(growth(const Size(820, 1180), 1.24), closeTo(1.24, 0.03));
    expect(growth(const Size(1180, 820), 3), greaterThan(1.25));
    expect(growth(const Size(390, 844), 1.35), 1);
    expect(growth(const Size(375, 820), 1.35), 1);
  });
}
