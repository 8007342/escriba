import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'variant_harness.dart';
import 'word_harness.dart';

/// The languages in files of their own can be played: every letter is accepted
/// when written like its model and by ordinary hands, and words pass.
void main() {
  for (final track in ['latn-pt', 'latn-it', 'latn-ro', 'latn-hr', 'latn-nah', 'grek', 'cyrl-mk', 'telu']) {
    testWidgets('$track: every letter can be written', (tester) async {
      await tester.runAsync(() async {
        await loadUiFonts();
        await loadScriptFonts();
        final catalog = await WordBench.loadCatalog();
        final rates = (await runHarness(
          catalog,
          scripts: {track: (kinds: const [], altFonts: const [])},
          perScript: 999,
        ))[track]!;
        final plain = [for (final t in rates.trials) if (t.kind == 'correct' && t.variant == 'as model') t];
        // ignore: avoid_print
        print('$track: ${plain.length} letters, false rejects ${rates.falseReject.toStringAsFixed(3)}, '
            'other letters accepted ${rates.falseAccept('other').toStringAsFixed(3)}, '
            'never: ${{for (final t in plain) if (!rates.trials.any((x) => x.glyph == t.glyph && x.kind == 'correct' && x.legible)) t.glyph}}');
        // The harness leaves out plain bars, which look like a missing glyph.
        final all = {for (final i in catalog.itemsForScript(track)) i.glyph};
        expect(all.difference({for (final t in plain) t.glyph}).difference({'l', 'i', 'ι'}), isEmpty, reason: 'not tried');
        expect(plain.length, greaterThan(15));
        // The traced middle line of a round Telugu letter is not how a hand
        // writes it: there, ordinary hands must get each letter through.
        final hands = {for (final t in rates.trials) if (t.kind == 'correct' && t.legible) t.glyph};
        expect([for (final t in plain) if (!(track == 'telu' ? hands.contains(t.glyph) : t.legible)) t.glyph], isEmpty);
        expect(rates.falseReject, lessThanOrEqualTo(0.05));
        expect(rates.falseAccept('other'), lessThanOrEqualTo(0.05));
      });
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
