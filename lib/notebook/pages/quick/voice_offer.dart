import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/services.dart';
import '../../../audio/audio.dart';
import '../../../notebook_ui/notebook_ui.dart';

/// "a better voice for Spanish, 63 MB · get it": one tap fetches it. Shown only
/// where the browser cannot tell Wi-Fi from mobile data, and only while there
/// is something to have; elsewhere better voices come by themselves.
class VoiceOffers extends StatelessWidget implements RuledRow {
  const VoiceOffers(this.s, {super.key});

  final AppServices s;

  /// How many lines there are now.
  int get rules => switch (s.speech.voiceOffer.value) {
    null => 0,
    VoiceOffer(progress: _?) => 1,
    final o => math.min(3, o.locales.length),
  };

  String _name(String locale) {
    final code = locale.split('-').first;
    return s.catalog.language(code)?.nameIn(s.understood) ?? code;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<VoiceOffer?>(
    valueListenable: s.speech.voiceOffer,
    builder: (context, offer, _) {
      if (offer == null) return const SizedBox.shrink();
      final m = RulesScope.of(context);
      Widget line(String text, [Widget? button]) => PageRow(
        child: Wrap(
          spacing: m.lineSpacing * 0.4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [Text(text, style: HandStyles.small(m)), ?button],
        ),
      );
      if (offer.progress case final p?) return line('better voice for ${_name(offer.locales.first)}: ${(p * 100).floor()}%');
      // Each voice is as large as the next, give or take.
      final each = (offer.bytes / offer.locales.length / 1e6).ceil();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final l in offer.locales.take(3))
            line(
              'better voice for ${_name(l)}, $each MB',
              ScribbleButton(
                key: Key('voice-offer-$l'),
                label: 'get it',
                small: true,
                color: NotebookPalette.ink,
                onPressed: () => s.speech.fetchVoices(l),
              ),
            ),
        ],
      );
    },
  );
}
