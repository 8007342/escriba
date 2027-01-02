// Every remark with its drawing, to look at:
//   flutter test --no-pub --update-goldens tool/feedback/remarks_sheet_test.dart --dart-define=OUT=<folder>
import 'package:escriba/app/remarks.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/notebook/pages/card/remark_icons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart';

void main() {
  const out = String.fromEnvironment('OUT');
  testWidgets('remarks', (tester) async {
    await loadUiFonts();
    await loadScriptFonts();
    final all = [for (final r in remarks) if (r.checked) r];
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(1500, 62.0 * (all.length / 2).ceil());
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: Wrap(children: [
          for (final r in all)
            SizedBox(
              width: 750,
              height: 60,
              child: Row(spacing: 10, children: [
                CustomPaint(size: const Size(48, 48), painter: RemarkIconPainter(r.icon)),
                Expanded(
                  child: Text(
                    '${r.text}  (${r.id})',
                    style: TextStyle(
                      fontFamily: 'Kalam',
                      fontFamilyFallback: [for (final s in ['arab', 'hebr', 'cyrl', 'el', 'deva', 'jpan', 'hang', 'hans']) ScriptInfo.of(s).styles.first.fontFamily],
                      fontSize: 18,
                      color: const Color(0xFF2040A0),
                    ),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    ));
    await expectLater(find.byType(Wrap), matchesGoldenFile('$out/remarks.png'));
  }, skip: out == '');
}
