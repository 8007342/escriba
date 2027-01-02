import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'doodle_row.dart';
import 'my_disputes.dart';
import 'pages.dart';
import 'settings/drive_draft.dart' as drive_draft;
import 'settings/latin_words.dart' as latin_words;
import 'settings/scribble_beta.dart' as scribble_beta;
import 'settings/shine.dart' as shine;
import 'quick/quick_rows.dart';
import '../../notebook_ui/drawn_icons.dart';
import 'settings/voice_note.dart' as voice_note;
import 'signature.dart';

/// Settings as notebook interactions: ticks, a scribbled "recalibrate",
/// and a data-erase item that must be crossed out *and* confirmed with a
/// tick in "yes, really" (no dialogs). Attributions are footnotes.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.vm, required this.side, this.onLeaf});

  final ValueChanged<PracticeLeaf>? onLeaf;
  final SettingsViewModel vm;
  final PageSide side;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _eraseCrossed = false;
  bool _erased = false;

  void _confirmErase(bool yes) {
    if (!yes || !_eraseCrossed) return;
    widget.vm.eraseAll();
    setState(() {
      _erased = true;
      _eraseCrossed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    return Listen(
      listenable: vm,
      builder: (context) {
        final m = RulesScope.of(context);
        final left = <Widget>[
          const PageTitle('Settings'),
          const Heading('How it works for me', highlight: NotebookPalette.yellow),
          for (final (leaf, icon, text) in const [
            (PracticeLeaf.pen, DrawnIcon.pen, 'my pen and its ink'),
            (PracticeLeaf.hand, DrawnIcon.hand, 'left or right hand, finger, box size'),
            (PracticeLeaf.pace, DrawnIcon.rabbit, 'checking and going on'),
            (PracticeLeaf.voice, DrawnIcon.mouth, 'what is read aloud'),
            (PracticeLeaf.eye, DrawnIcon.eye, 'hints, and notes on my writing'),
            (PracticeLeaf.ideas, DrawnIcon.book, 'languages and topics'),
          ])
            WayRow(key: Key('settings-to-${leaf.name}'), icon: icon, text: text, onTap: () => widget.onLeaf?.call(leaf)),
          if (vm.canInstallPwa) ...[
            const BlankLine(),
            const Heading('Install app', highlight: NotebookPalette.blue),
            const PencilLine('keep Escriba on your home screen for offline practice'),
            PageRow(
              child: OnRules(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: 1,
                  child: ScribbleButton(
                    key: const Key('pwa-install-btn'),
                    label: 'install Escriba app',
                    color: FeedbackInk.green,
                    onPressed: vm.installPwa,
                  ),
                ),
              ),
            ),
          ],
          const BlankLine(),
          const Heading('My speed', highlight: NotebookPalette.blue),
          PageRow(child: OnRules(child: Text('about ${vm.baseline}', key: const Key('my-speed'), style: HandStyles.body(m)))),
          const PencilLine('found out as I write'),
          const DoodleRow('settings'),
        ];
        final right = <Widget>[
          const Heading('My data', highlight: NotebookPalette.lime),
          if (vm.storageNote == null)
            const PencilLine('everything stays on this device')
          else
            PencilLine(vm.storageNote!, key: const Key('storage-note'), margin: const MarginNote('not saved!')),
          MyDisputes(vm),
          ...voice_note.rows(context, vm),
          PageRow(
            margin: const MarginNote('careful!'),
            child: OnRules(
              child: CrossOutItem(
                key: const Key('erase-item'),
                crossedOut: _eraseCrossed,
                tapToggles: false,
                color: NotebookPalette.redPen,
                seed: 'erase',
                semanticLabel: 'Erase all my data (cross it out to start)',
                onChanged: (v) => setState(() {
                  _eraseCrossed = v;
                  if (v) _erased = false;
                }),
                child: Text('Erase all my data', style: HandStyles.body(m, color: NotebookPalette.redPen)),
              ),
            ),
          ),
          if (!_eraseCrossed && !_erased) const PencilLine('to erase, cross the line above out'),
          if (_eraseCrossed)
            CheckLine(
              key: const Key('erase-confirm'),
              boxKey: const Key('erase-confirm-box'),
              label: 'yes, really: erase everything',
              value: false,
              onChanged: _confirmErase,
            ),
          if (_erased)
            PageRow(
              child: RedPenNoteLine(key: const Key('erased-note'), text: 'all erased. a fresh notebook!'),
            ),
          ...drive_draft.rows(context, vm),
          const BlankLine(),
          const Heading('What is beta', highlight: NotebookPalette.orange),
          const PencilLine('letter shapes: published open fonts, listed below'),
          PencilLine('${vm.authorLanguageNames.join(', ')}: the author reads and writes these natively', key: const Key('author-languages')),
          PageRow(
            child: HandText(
              'beta: ${vm.betaLanguageNames.join(', ')}. No native reader has checked their words and notes yet',
              key: const Key('beta-languages'),
              style: HandStyles.body(m, color: NotebookPalette.redPen).copyWith(fontSize: m.bodySize * 0.9),
            ),
          ),
          const PencilLine('stroke order: open stroke data and handwriting books, not checked by a teacher. A red "beta" beside a demo means the sources are thin'),
          const PencilLine('Latin letters are compared with real handwriting. A right letter unlike the model can be good, not yet "woah!"', key: Key('beta-latin-letters')),
          ...shine.betaRows(context, vm),
          ...scribble_beta.rows(context, vm),
          ...latin_words.rows(context, vm),
          const PencilLine('if your teacher says otherwise, trust your teacher'),
          const BlankLine(),
          const Signature(),
          const BlankLine(),
          const Heading('Thanks to'),
          for (final (i, a) in vm.attributions.indexed)
            PageRow(child: HandText('${i + 1}. ${a.work}: ${a.author} (${a.licence})', style: HandStyles.small(m))),
        ];
        return switch (widget.side) {
          PageSide.left => RuledPage(children: left),
          PageSide.right => RuledPage(children: [const BlankLine(lines: 2), ...right]),
          PageSide.single => RuledPage(children: [...left, const BlankLine(), ...right]),
        };
      },
    );
  }
}

/// A red-pen note on its own rule.
class RedPenNoteLine extends StatelessWidget {
  const RedPenNoteLine({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => OnRules(child: RedPenNote(text));
}
