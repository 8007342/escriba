import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/audio/piper_voices.dart';
import 'package:escriba/notebook/pages/settings/voice_note.dart' as voice_note;
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';

void main() {
  test('every voice is credited under its licence, and so is what runs it', () {
    for (final v in PiperVoice.all.values) {
      final name = v.id.split('-')[1];
      expect([
        for (final a in webVoiceAttributions)
          if (a.work.contains('"$name"')) a.licence,
      ], [v.licence], reason: name);
    }
    expect({for (final a in webVoiceAttributions) a.licence}, containsAll(['GPL-3.0', 'MIT']));
  });

  testWidgets('Settings says that a voice may be online, on the web only', (tester) async {
    final settings = (await tester.runAsync(() async => realViewModels(await testServices())))!.settings;
    Widget page(bool web) => Directionality(
      textDirection: TextDirection.ltr,
      child: RulesScope(
        metrics: const RuleMetrics(),
        child: Builder(builder: (c) => ListView(children: voice_note.rows(c, settings, web: web))),
      ),
    );
    await tester.pumpWidget(page(true));
    expect(find.byKey(const Key('voice-note')), findsOneWidget);
    await tester.pumpWidget(page(false));
    expect(find.byKey(const Key('voice-note')), findsNothing);
  });
}
