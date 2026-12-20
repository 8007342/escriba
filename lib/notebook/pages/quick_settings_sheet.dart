import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import 'common.dart';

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
            PageRow(
              child: Wrap(
                spacing: m.lineSpacing * 0.45,
                runSpacing: 4,
                children: [
                  for (final mix in PracticeMix.values)
                    if (vm.canMix(mix))
                      Highlighter(
                        seed: mix.name,
                        color: switch (mix) {
                          PracticeMix.character => NotebookPalette.yellow,
                          PracticeMix.word => NotebookPalette.lime,
                          PracticeMix.translate => NotebookPalette.blue,
                        },
                        child: ScribbleButton(
                          key: Key('quick-mix-${mix.name}'),
                          label: switch (mix) {
                            PracticeMix.character => '+ letter',
                            PracticeMix.word => '+ word',
                            PracticeMix.translate => 'across languages',
                          },
                          arrow: false,
                          onPressed: () {
                            vm.mixNext(mix);
                            onClose();
                          },
                        ),
                      ),
                ],
              ),
            ),
            if (q.scripts.length > 1) ...[
              PageRow(
                child: Wrap(
                  spacing: m.lineSpacing * 0.35,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Circled(
                      key: const Key('quick-pin-all'),
                      selected: q.pinnedScriptId == null,
                      seed: 'pin-all',
                      semanticLabel: 'all scripts',
                      onSelected: () => vm.pinScript(null),
                      child: Text('mix', style: HandStyles.body(m)),
                    ),
                    for (final s in q.scripts)
                      Circled(
                        key: Key('quick-pin-${s.id}'),
                        selected: q.pinnedScriptId == s.id,
                        seed: 'pin-${s.id}',
                        semanticLabel: 'pin ${s.name}',
                        onSelected: () => vm.pinScript(q.pinnedScriptId == s.id ? null : s.id),
                        child: Text(s.name, style: HandStyles.body(m)),
                      ),
                  ],
                ),
              ),
            ],
            _choiceRow<WritingSize>(
              m: m,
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
            _choiceRow<LetterAudioMode>(
              m: m,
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
            _choiceRow<SpeechRateOption>(
              m: m,
              label: 'speed:',
              values: SpeechRateOption.values,
              selected: q.speechRate,
              textOf: (v) => v.name,
              keyPrefix: 'quick-speech-rate',
              onSelected: vm.setSpeechRate,
            ),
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
            _choiceRow<CheckPaceOption>(
              m: m,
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
          ],
        );
      },
    );
  }

  Widget _choiceRow<T>({
    required RuleMetrics m,
    required String label,
    required List<T> values,
    required T selected,
    required String Function(T) textOf,
    required String keyPrefix,
    required ValueChanged<T> onSelected,
  }) => PageRow(
    child: Wrap(
      spacing: m.lineSpacing * 0.35,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(label, style: HandStyles.small(m)),
        for (final v in values)
          Circled(
            key: Key('$keyPrefix-${textOf(v).replaceAll(' ', '-')}'),
            selected: v == selected,
            seed: '$keyPrefix-${textOf(v)}',
            semanticLabel: '$label ${textOf(v)}',
            onSelected: () => onSelected(v),
            child: Text(textOf(v), style: HandStyles.body(m)),
          ),
      ],
    ),
  );
}
