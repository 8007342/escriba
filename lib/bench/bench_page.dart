/// The pen bench (docs/pen-bench.md), opened with `?bench` and linked from
/// nowhere: it asks for words and letters, shows what the app reads and why,
/// and keeps it all for a file on this computer. Nothing is sent.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/adapters.dart';
import '../app/guide_heights.g.dart';
import '../app/platform/pen_watch.dart';
import '../app/platform/save_text.dart';
import '../app/reading_margin.dart';
import '../app/script_info.dart';
import '../app/services.dart';
import '../app/teacher_feedback.dart';
import '../app/writing_size.dart';
import '../content/asset_loader.dart';
import '../content/catalog.dart';
import '../grading/grading_core.dart' show NoteContext;
import '../ink/ink_controller.dart';
import '../ink/ink_surface.dart' show GuideKind;
import '../ink/input/capability_probe.dart';
import '../ink/render/pen.dart';
import '../ink/writing_canvas.dart';
import '../notebook/opening/cover_page.dart';
import '../notebook/pages/card/card_layout.dart' show shiftFrame;
import '../notebook/pages/error_highlight.dart';
import '../notebook_ui/theme.dart';
import '../storage/default_repository.dart';
import '../storage/storage.dart';
import 'bench_file.dart';
import 'bench_reader.dart';
import 'bench_store.dart';
import 'bench_tasks.dart';
import 'pen_notice.dart';

const _version = String.fromEnvironment('APP_VERSION', defaultValue: 'dev'), _built = String.fromEnvironment('BUILD_DATE');

/// Whether the page's address asks for the bench.
bool benchAsked([Uri? uri]) => (uri ?? Uri.base).queryParameters.containsKey('bench');

class BenchApp extends StatefulWidget {
  const BenchApp({super.key, this.catalog, this.repository, this.device});

  /// Tests give their own.
  final Future<Catalog> Function()? catalog;
  final Repository Function()? repository;
  final Map<String, Object?>? device;

  @override
  State<BenchApp> createState() => _BenchAppState();
}

class _BenchAppState extends State<BenchApp> {
  AppServices? _services;
  BenchStore? _store;
  Object? _error;

  @override
  void initState() {
    super.initState();
    coverPage()?.finish();
    _open();
  }

  Future<void> _open() async {
    try {
      installScriptFonts();
      final s = await benchServices(await (widget.catalog ?? loadBundledCatalog)());
      var repo = (widget.repository ?? () => createDefaultRepository(dbName: 'escriba-bench'))();
      try {
        await repo.open();
      } catch (_) {
        // A private window: kept until the page is closed.
        await (repo = MemoryRepository()).open();
      }
      final store = BenchStore(repo);
      await store.load();
      if (mounted) {
        setState(() {
          _services = s;
          _store = store;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _services, store = _store;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery.fromView(
        view: View.of(context),
        child: ColoredBox(
          color: NotebookPalette.paper,
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: NotebookFonts.hand, fontFamilyFallback: NotebookFonts.fallback, color: NotebookPalette.ink, fontSize: 17, height: 1.3),
            child: s != null && store != null
                ? BenchPage(services: s, store: store, device: widget.device ?? describeDevice())
                : Center(child: Text(_error == null ? 'One moment' : 'The page could not be opened: $_error')),
          ),
        ),
      ),
    );
  }
}

class BenchPage extends StatefulWidget {
  const BenchPage({super.key, required this.services, required this.store, required this.device});

  final AppServices services;
  final BenchStore store;
  final Map<String, Object?> device;

  @override
  State<BenchPage> createState() => _BenchPageState();
}

class _BenchPageState extends State<BenchPage> {
  final _ink = InkController();
  late final _watch = PenWatch()..writing = _onPaper;
  late final _tasks = [...shortList, ...longList];
  final _keys = FocusNode();
  bool _lines = true, _busy = false, _askedToForget = false;
  int _undone = 0;
  BenchRecord? _record;
  BenchReading? _reading;
  String? _notice, _savedAs;
  int _savedCount = 0;

  AppServices get s => widget.services;
  BenchStore get _store => widget.store;
  BenchTask get _task => _tasks[_store.place % _tasks.length];

  @override
  void initState() {
    super.initState();
    _ink.addListener(_written);
    // Listens from now on, not from the first answer.
    _watch.take();
    s.addListener(_written);
  }

  @override
  void dispose() {
    s.removeListener(_written);
    _watch.dispose();
    _keys.dispose();
    _ink.dispose();
    super.dispose();
  }

  final _paper = GlobalKey();
  bool _onPaper(double x, double y) {
    final box = _paper.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize && (Offset.zero & box.size).contains(box.globalToLocal(Offset(x, y)));
  }

  bool _hadInk = false;
  void _written() {
    final ink = _ink.inkStrokes.isNotEmpty;
    if (ink != _hadInk) setState(() => _hadInk = ink);
  }

  void _clean() {
    _ink.startAttempt();
    _watch.take();
    _record = null;
    _reading = null;
    _undone = 0;
  }

  Future<void> _check() async {
    final frame = _ink.frame;
    if (_busy || _record != null || _ink.inkStrokes.isEmpty || frame == null) return;
    final strokes = [for (final k in _ink.strokes) k.copy()];
    final input = _watch.take();
    final caps = CapabilityProbe.measure(strokes, hoverSeen: _ink.hoverSeen);
    final r = BenchRecord(
      asked: _task.text,
      track: _task.track,
      at: DateTime.now(),
      frame: frame,
      surface: (_ink.surfaceWidth, _ink.surfaceHeight),
      strokes: strokes,
      lines: _lines,
      undone: _undone,
      input: {
        ...input,
        'samplesPerSecond': caps.sampleRateHz.round(),
        'pressureVaries': caps.pressureVaries,
        'hasTilt': caps.hasTilt,
        'hasHover': caps.hasHover,
      },
    );
    setState(() {
      _busy = true;
      _notice = penNotice(widget.device, input);
    });
    BenchReading? reading;
    try {
      reading = await readBench(s, r);
    } catch (_) {
      // The ink is worth keeping when the reading breaks.
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _reading = reading;
      _ink.unread = _ink.inkStrokes.toSet().difference(readInk(_ink.inkStrokes, frame).toSet());
      _record = BenchRecord(
        asked: r.asked,
        track: r.track,
        at: r.at,
        frame: r.frame,
        surface: r.surface,
        strokes: r.strokes,
        lines: r.lines,
        undone: r.undone,
        input: r.input,
        result: reading == null ? const {'answer': 'failed'} : benchResult(reading),
      );
    });
  }

  /// Keeps the record and asks for the next thing.
  void _say(Said said) {
    final r = _record;
    if (r == null) return;
    unawaited(_store.add(r.saying(said)).catchError((_) {}));
    _go(_store.place + 1);
  }

  void _go(int i) {
    unawaited(_store.goTo(i).catchError((_) {}));
    setState(() {
      _askedToForget = false;
      _clean();
    });
  }

  Future<void> _save() async {
    String two(int v) => '$v'.padLeft(2, '0');
    final t = DateTime.now();
    final name = 'escriba-pen-${_system()}-${t.year}-${two(t.month)}-${two(t.day)}-${two(t.hour)}${two(t.minute)}.json';
    final count = _store.records.length;
    final ok = await saveText(
      name,
      BenchFile(device: {...widget.device, 'app': _version, if (_built.isNotEmpty) 'built': _built}, records: _store.records).encode(),
    );
    if (!mounted) return;
    setState(() {
      _savedAs = ok ? 'Saved as $name, where this browser puts its downloads.' : 'This browser did not let the file be saved. Nothing is lost: try again.';
      if (ok) _savedCount = count;
    });
  }

  String _system() {
    final a = '${widget.device['userAgent']}';
    final system = a.contains('Windows')
        ? 'windows'
        : a.contains('iPad') || a.contains('Macintosh') && (widget.device['touchPoints'] as num? ?? 0) > 1
        ? 'ipad'
        : a.contains('Mac')
        ? 'mac'
        : a.contains('Android')
        ? 'android'
        : a.contains('Linux')
        ? 'linux'
        : 'device';
    final browser = a.contains('Edg/')
        ? '-edge'
        : a.contains('Firefox/')
        ? '-firefox'
        : a.contains('Chrome/')
        ? '-chrome'
        : a.contains('Safari/')
        ? '-safari'
        : '';
    return '$system$browser';
  }

  void _forget() {
    if (!_askedToForget) return setState(() => _askedToForget = true);
    unawaited(_store.clear().catchError((_) {}));
    setState(() {
      _askedToForget = false;
      _savedAs = null;
      _savedCount = 0;
      _clean();
    });
  }

  KeyEventResult _key(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.space) {
      _record == null ? _check() : _say(Said.right);
    } else if (k == LogicalKeyboardKey.keyR) {
      _say(Said.right);
    } else if (k == LogicalKeyboardKey.keyW) {
      _say(Said.wrong);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final t = _task, place = _store.place, checked = _record != null;
    final inShort = place < shortList.length;
    final style = s.modelStyle(t.track);
    return Focus(
      focusNode: _keys,
      autofocus: true,
      onKeyEvent: _key,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 14,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        Text(t.text.runes.length == 1 ? 'Write the letter' : 'Write', style: const TextStyle(color: NotebookPalette.pencil)),
                        Text(t.text, key: const Key('bench-asked'), style: TextStyle(fontFamily: style.fontFamily, fontSize: 40, height: 1.15)),
                        Text(t.track == 'latn-es' ? 'Spanish' : 'English', style: const TextStyle(color: NotebookPalette.pencil)),
                      ],
                    ),
                  ),
                  Text(
                    inShort
                        ? '${place + 1} of ${shortList.length}'
                        : place == shortList.length
                        ? 'That was all, thank you. Save the file, or go on.'
                        : 'more: ${place + 1 - shortList.length} of ${longList.length}',
                    key: const Key('bench-place'),
                    style: const TextStyle(color: NotebookPalette.pencil),
                  ),
                ],
              ),
              const Text(
                'In your own size and your own hand, joined or not. The lines are only what the app shows today.',
                style: TextStyle(color: NotebookPalette.pencil, fontSize: 14),
              ),
              const SizedBox(height: 6),
              Expanded(child: _surface(t, style)),
              const SizedBox(height: 8),
              SizedBox(height: 176, child: SingleChildScrollView(child: _said())),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  if (!checked) ...[
                    _Button('Check', key: const Key('bench-check'), strong: true, onTap: _hadInk && !_busy ? _check : null),
                    _Button('Undo', onTap: _hadInk ? () => setState(() => _undone += _ink.undo() ? 1 : 0) : null),
                    _Button('Erase', onTap: _hadInk ? () => setState(_clean) : null),
                    _Button('Skip', key: const Key('bench-skip'), onTap: () => _go(place + 1)),
                  ] else ...[
                    _Button('I wrote it right', key: const Key('bench-right'), strong: true, onTap: () => _say(Said.right)),
                    _Button('I wrote it wrong', key: const Key('bench-wrong'), strong: true, onTap: () => _say(Said.wrong)),
                    _Button('Do not keep this', onTap: () => setState(_clean)),
                  ],
                  _Button(_lines ? 'Hide the lines' : 'Show the lines', onTap: checked || _hadInk ? null : () => setState(() => _lines = !_lines)),
                  _Button(
                    'Save the file (${_store.records.length})',
                    key: const Key('bench-save'),
                    onTap: _store.records.isEmpty ? null : _save,
                  ),
                  if (_savedCount > 0 && _savedCount == _store.records.length)
                    _Button(_askedToForget ? 'Forget all ${_store.records.length}? Tap again' : 'Start again', key: const Key('bench-forget'), onTap: _forget),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _savedAs ?? 'Everything stays in this browser until you save it. Nothing is sent.',
                style: const TextStyle(color: NotebookPalette.pencil, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _surface(BenchTask t, ScriptStyle style) => LayoutBuilder(
    builder: (context, c) {
      final indent = c.maxWidth * 0.1;
      final cell = writingCellPx(WritingSize.auto, InputClass.fine)!;
      final frame = shiftFrame(benchFrame(s, t.track, t.text, Size(c.maxWidth - 2 * indent, c.maxHeight), cell: cell), Offset(indent, 0));
      final r = _record, a = _reading?.a;
      final marks = r == null || a == null ? null : TeacherVerdict.of(
        a,
        context: NoteContext(
          text: r.asked,
          script: 'latn',
          ink: pointsOfInk(gradingStrokes(readInk(_ink.inkStrokes, r.frame))),
          isWord: r.asked.length > 1,
        ),
      ).highlight(a, r.asked);
      return DecoratedBox(
        key: _paper,
        decoration: BoxDecoration(border: Border.all(color: NotebookPalette.rule), borderRadius: BorderRadius.circular(6)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: r != null || _busy,
              child: WritingCanvas(
                key: const Key('bench-canvas'),
                controller: _ink,
                framed: false,
                brush: const PenSettings().brushOn(unit: frame.unit, nibWidth: 0.055, nibAngle: -0.6),
                guide: GuideKind.fourLine,
                guideHeights: _lines ? guideHeightsFor('Latn', style.fontFamily) : null,
                frame: frame,
              ),
            ),
            if (marks != null)
              IgnorePointer(
                child: CustomPaint(
                  painter: ErrorHighlightPainter(
                    highlight: marks,
                    box: Rect.fromLTWH(frame.left, frame.top, frame.width, frame.height),
                    unit: frame.unit,
                    baselineY: frame.baselineY,
                    showModel: false,
                    modelFont: style.fontFamily,
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );

  /// What the app reads, and why.
  Widget _said() {
    final r = _record, a = _reading?.a;
    if (_busy) return const Text('Reading');
    if (r == null) return const SizedBox.shrink();
    if (a == null) return const Text('The app could not read this at all. Say whether you wrote it right: it is kept.');
    final answer = answerOf(a), m = a.measures;
    String n(Object? v, [int digits = 2]) => v is num ? v.toStringAsFixed(digits) : '-';
    final nearest = m['nearest'] ?? a.confusedWith;
    final reads = nearest != null && nearest != ''
        ? '$nearest'
        : 'nothing else it knows';
    final why = [
      if (_reading!.left > 0) '${_reading!.left} strokes outside the box were not read (faint)',
      if (m['size'] != null) 'size ${n((m['size']! as num) * 100, 0)}% of the lines',
      if (m['margin'] != null) 'letters ${n(m['cost'])} (right up to 6.5), worst letter ${n(m['worst'])} (13), other word ahead by ${n(m['margin'])} (2.5)',
      if (m['distance'] != null) 'from people\'s letters ${n(m['distance'], 3)} (right up to 0.2)',
      if (m['outline'] != null) 'outline ${n(m['outline'])} (0.7), worst stretch ${n(m['outlineWorst'])}',
      if (m['copies'] != null) 'model ${n(m['copies'])}',
      if (a.feedbackKeys.isNotEmpty) 'notes: ${a.feedbackKeys.map((k) => k.replaceFirst('grading.', '')).join(', ')}',
      'seen as ${_reading!.estimate.completeness.name}',
      '${_reading!.millis} ms',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          key: const Key('bench-answer'),
          TextSpan(
            children: [
              const TextSpan(text: 'Escriba says: '),
              TextSpan(
                text: switch (answer) { 'right' => 'right', 'unsure' => 'not sure', _ => 'wrong' },
                style: TextStyle(
                  fontSize: 22,
                  color: switch (answer) { 'right' => FeedbackInk.green, 'unsure' => NotebookPalette.ink, _ => FeedbackInk.red },
                ),
              ),
              TextSpan(text: answer == 'right' ? '' : ' · it reads $reads'),
              if (a.otherHand != null) TextSpan(text: ' · in ${a.otherHand == 'latn-cursive' ? 'cursive' : 'print'}'),
            ],
          ),
        ),
        if (a.reading case final letters?)
          Wrap(
            spacing: 12,
            children: [
              for (final l in letters)
                Text(
                  l.right ? l.letter : '${l.letter}: ${l.looksLike == null ? 'unsure' : l.looksLike!.isEmpty ? 'missing or extra' : 'looks like ${l.looksLike}'}',
                  style: TextStyle(color: l.right ? FeedbackInk.green : FeedbackInk.red),
                ),
            ],
          ),
        Text(why.join(' · '), style: const TextStyle(fontSize: 14, color: NotebookPalette.pencil)),
        if (_notice != null) Text(_notice!, key: const Key('bench-notice'), style: const TextStyle(fontSize: 15, color: FeedbackInk.red)),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button(this.text, {super.key, required this.onTap, this.strong = false});

  final String text;
  final VoidCallback? onTap;
  final bool strong;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: MouseRegion(
        cursor: onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
        child: Opacity(
          opacity: onTap == null ? 0.35 : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: strong ? NotebookPalette.lime : NotebookPalette.paperBack,
              border: Border.all(color: NotebookPalette.ink, width: 1.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(text),
          ),
        ),
      ),
    ),
  );
}
