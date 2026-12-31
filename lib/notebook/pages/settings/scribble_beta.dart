import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../../../scribbles/model.dart' show ScribbleIndex;
import '../../../scribbles/scribble_controller.dart' show ScribbleController;
import '../common.dart';

/// What is unchecked or missing in Scribbles, under "What is beta".
List<Widget> rows(BuildContext context, SettingsViewModel vm) => [_Note(vm.learnedTracks)];

const _names = {'en': 'English', 'es': 'Spanish', 'fr': 'French', 'ar': 'Arabic', 'ja': 'Japanese', 'he': 'Hebrew'};

String _list(Iterable<String> langs) {
  final l = [for (final x in langs) _names[x] ?? x];
  return l.length < 2 ? l.join() : '${l.take(l.length - 1).join(', ')} and ${l.last}';
}

/// What to say of the scribbles to who learns [tracks] (null: nothing).
String? scribbleNote(ScribbleIndex index, List<String> tracks) {
  final learned = [for (final t in tracks) ?index.ofTrack(t)];
  if (learned.isEmpty) return 'scribbles exist so far for ${_list([for (final l in _names.keys) if (index.languages.containsKey(l)) l])}';
  final beta = [for (final l in learned) if (index.languages[l]!.beta) l];
  return beta.isEmpty ? null : 'scribbles in ${_list(beta)} were not checked by a native reader yet';
}

class _Note extends StatefulWidget implements RuledRow {
  const _Note(this.tracks);

  final List<String> tracks;

  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  late final _index = ScribbleController.source.index();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _index,
    builder: (context, index) {
      final text = index.data == null ? null : scribbleNote(index.data!, widget.tracks);
      return text == null ? const SizedBox.shrink() : PencilLine(text, key: const Key('beta-scribbles'));
    },
  );
}
