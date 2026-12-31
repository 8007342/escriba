import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import 'common.dart';
import 'quick/next_scribble.dart' as next_scribble;
import 'quick/voice_offer.dart';

/// Compact ruled Quick Settings sheet revealed when the learner taps the
/// top-edge "quick" sticky note to unroll the top half of the notepad.
class QuickSettingsSheet extends StatelessWidget {
  const QuickSettingsSheet({super.key, required this.vm, required this.onClose});

  final PracticeViewModel vm;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final m = RulesScope.of(context);
        final q = vm.quickSettings;
        final focus = vm.focus;
        return RuledPage(
          key: const Key('quick-settings-sheet'),
          children: [
            PageRow(
              child: Row(
                children: [
                  Expanded(child: const Heading('Quick picks', highlight: NotebookPalette.purple)),
                  ScribbleButton(
                    key: const Key('quick-settings-close'),
                    label: 'back',
                    color: NotebookPalette.ink,
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
            if (focus.offersModes)
              _touchRow(m, 'practise:', [
                for (final mode in PracticeMode.values)
                  Circled(
                    key: Key('quick-mode-${mode.name}'),
                    selected: mode == focus.mode,
                    seed: 'mode-${mode.name}',
                    touchHeight: _touchHeight(m),
                    semanticLabel: 'practise ${mode.name}${focus.closed[mode] == null ? '' : ', ${focus.closed[mode]}'}',
                    onSelected: focus.closed.containsKey(mode)
                        ? null
                        : () {
                            vm.setMode(mode);
                            onClose();
                          },
                    child: focus.closed[mode] == null
                        ? Text(mode.name, style: HandStyles.body(m))
                        : Text('${mode.name}: ${focus.closed[mode]}', style: HandStyles.small(m)),
                  ),
              ]),
            _touchRow(m, 'languages:', [
              Circled(
                key: const Key('quick-scope-all'),
                selected: focus.allLanguages,
                seed: 'scope-all',
                touchHeight: _touchHeight(m),
                semanticLabel: 'all languages',
                onSelected: vm.allLanguages,
                child: Text('all', style: HandStyles.body(m)),
              ),
              if (focus.languages.length > 1)
                for (final l in focus.languages)
                  Circled(
                    key: Key('quick-scope-${l.id}'),
                    selected: l.on,
                    seed: 'scope-${l.id}',
                    touchHeight: _touchHeight(m),
                    semanticLabel: l.name,
                    onSelected: () => vm.toggleLanguage(l.id),
                    child: l.beta
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [Text(l.name, style: HandStyles.body(m)), const BetaMark()],
                          )
                        : Text(l.name, style: HandStyles.body(m)),
                  )
              else
                Text(
                  '${focus.languages.map((l) => l.name).join()} (add more on the Languages page)',
                  style: HandStyles.small(m),
                ),
            ]),
            if (vm.canGoAcross)
              PageRow(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Highlighter(
                    seed: 'translate',
                    color: NotebookPalette.blue,
                    child: ScribbleButton(
                      key: const Key('quick-across'),
                      label: 'this word in another language',
                      arrow: false,
                      onPressed: () {
                        vm.goAcross();
                        onClose();
                      },
                    ),
                  ),
                ),
              ),
            ChoiceRow<WritingSize>(
              label: 'size:',
              values: WritingSize.values,
              selected: q.writingSize,
              textOf: (v) => v.name,
              keyPrefix: 'quick-writing-size',
              onSelected: vm.setWritingSize,
            ),
            const Heading('Audio', highlight: NotebookPalette.blue),
            CheckLine(
              key: const Key('quick-tts-muted'),
              boxKey: const Key('quick-tts-muted-box'),
              label: 'mute voice',
              value: q.ttsMuted,
              onChanged: vm.setTtsMuted,
            ),
            CheckLine(
              key: const Key('quick-auto-speak-words'),
              boxKey: const Key('quick-auto-speak-words-box'),
              label: 'read words aloud',
              value: q.autoSpeakWords,
              onChanged: vm.setAutoSpeakWords,
            ),
            ChoiceRow<LetterAudioMode>(
              label: 'letters:',
              values: LetterAudioMode.values,
              selected: q.letterAudioMode,
              textOf: (v) => switch (v) {
                LetterAudioMode.words => 'sample words',
                LetterAudioMode.sound => 'letter sound',
                LetterAudioMode.off => 'off',
              },
              keyPrefix: 'quick-letter-audio',
              onSelected: vm.setLetterAudioMode,
            ),
            ChoiceRow<SpeechRateOption>(
              label: 'speed:',
              values: SpeechRateOption.values,
              selected: q.speechRate,
              textOf: (v) => v.name,
              keyPrefix: 'quick-speech-rate',
              onSelected: vm.setSpeechRate,
            ),
            if (vm.scribbles case final c?) VoiceOffers(c.s),
            const Heading('Flow & writing', highlight: NotebookPalette.yellow),
            CheckLine(
              key: const Key('quick-auto-advance'),
              boxKey: const Key('quick-auto-advance-box'),
              label: 'auto-advance',
              value: q.autoAdvance,
              onChanged: vm.setAutoAdvance,
            ),
            CheckLine(
              key: const Key('quick-auto-check'),
              boxKey: const Key('quick-auto-check-box'),
              label: 'auto-check',
              value: q.autoCheck,
              onChanged: vm.setAutoCheck,
            ),
            ChoiceRow<CheckPaceOption>(
              label: 'wait:',
              values: CheckPaceOption.values,
              selected: q.checkPace,
              textOf: (v) => v.name,
              keyPrefix: 'quick-pace',
              onSelected: vm.setCheckPace,
            ),

            CheckLine(
              key: const Key('quick-touch'),
              boxKey: const Key('quick-touch-box'),
              label: 'finger writing',
              value: q.touchWriting,
              onChanged: vm.setTouchWriting,
            ),
            CheckLine(
              key: const Key('quick-calligraphy'),
              boxKey: const Key('quick-calligraphy-box'),
              label: 'penmanship tips',
              value: q.calligraphyFeedback,
              onChanged: vm.setCalligraphyFeedback,
            ),
            ...next_scribble.rows(context, vm),
          ],
        );
      },
    );
  }

  /// Whole rules, at least a fingertip tall.
  static double _touchHeight(RuleMetrics m) => (44 / m.lineSpacing).ceil() * m.lineSpacing;

  /// [label] is left out where the choices would not fit beside it.
  Widget _touchRow(RuleMetrics m, String? label, List<Widget> choices) => PageRow(
    child: LayoutBuilder(
      builder: (context, c) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [if (label != null && c.maxWidth > m.lineSpacing * 14) Text(label, style: HandStyles.small(m)), ...choices],
      ),
    ),
  );
}
