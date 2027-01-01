// Draws every pair of letters that is told apart by a reason, in the font of
// the model, to look at:
//   flutter test --no-pub --update-goldens tool/feedback/pairs_test.dart --dart-define=OUT=<folder>
import 'package:escriba/app/letter_differences.dart';
import 'package:escriba/app/script_info.dart';
import 'package:material_ui/material_ui.dart' show Colors;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart';

String scriptOf(int c) => switch (c) {
  >= 0x590 && < 0x600 => 'hebr',
  >= 0x400 && < 0x530 => 'cyrl',
  >= 0x370 && < 0x400 => 'el',
  >= 0x900 && < 0x980 => 'deva',
  >= 0x3040 && < 0x3100 => 'jpan',
  >= 0x3130 && < 0x3190 => 'hang',
  >= 0x4e00 => 'hans',
  _ => 'latn-en',
};

void main() {
  const out = String.fromEnvironment('OUT');
  testWidgets('pairs', (tester) async {
    await loadUiFonts();
    await loadScriptFonts();
    final pairs = letterPairs.toList();
    const per = 40;
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(1400, 1000);
    addTearDown(tester.view.reset);
    for (var i = 0; i < pairs.length; i += per) {
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: Colors.white,
          child: Wrap(children: [
            for (final p in pairs.skip(i).take(per))
              SizedBox(
                width: 280,
                height: 122,
                child: Column(children: [
                  Row(mainAxisSize: MainAxisSize.min, spacing: 24, children: [
                    for (final (k, r) in p.runes.indexed)
                      Text(String.fromCharCode(r), style: TextStyle(fontFamily: ScriptInfo.of(scriptOf(r)).styles.first.fontFamily, fontSize: 62, height: 1.4, color: k == 0 ? Colors.black : Colors.red)),
                  ]),
                  Text(letterDifference(String.fromCharCode(p.runes.first), String.fromCharCode(p.runes.last))!.replaceAll('{it}', 'it'), style: const TextStyle(fontFamily: 'Kalam', fontSize: 13, color: Colors.black)),
                ]),
              ),
          ]),
        ),
      ));
      await expectLater(find.byType(Wrap), matchesGoldenFile('$out/pairs-${i ~/ per}.png'));
    }
  }, skip: out == '');
}
