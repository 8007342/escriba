import 'package:escriba/audio/audio.dart';
import 'package:escriba/learning/learning.dart' show ItemState;
import 'package:escriba/notebook/pages/quick/voice_offer.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';

class _Speech extends StubSpeechService {
  final List<String?> fetched = [];

  @override
  void fetchVoices([String? locale]) => fetched.add(locale);
}

void main() {
  testWidgets('a voice is offered in one line, fetched with one tap, and gone when it is there', (tester) async {
    final speech = _Speech();
    final s = (await tester.runAsync(() async => testServices(speech: speech)))!;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RulesScope(metrics: const RuleMetrics(lineSpacing: 32), child: SizedBox(width: 340, child: VoiceOffers(s))),
      ),
    );
    expect(find.byType(Text), findsNothing);
    speech.voiceOffer.value = const VoiceOffer(['es-ES', 'fr-FR'], 126443968);
    await tester.pump();
    expect(find.text('better voice for Spanish, 64 MB'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voice-offer-fr-FR')));
    expect(speech.fetched, ['fr-FR']);
    speech.voiceOffer.value = const VoiceOffer(['fr-FR'], 50000000, progress: 0.25);
    await tester.pump();
    expect(find.text('better voice for French: 25%'), findsOneWidget);
    speech.voiceOffer.value = null;
    await tester.pump();
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('only languages that were written are wanted, none while muted', (tester) async {
    final speech = _Speech();
    final s = (await tester.runAsync(() async => testServices(speech: speech)))!;
    expect(speech.wanted, isEmpty, reason: 'a new profile');
    final t = s.targets.firstWhere(s.hasVoice);
    await tester.runAsync(() => s.saveState(ItemState(key: s.itemsFor(t).first.stateKey)));
    expect(speech.wanted, [s.ttsLocaleFor(t)]);
    await tester.runAsync(() => s.setSetting('ttsMuted', true));
    expect(speech.wanted, isEmpty);
  });
}
