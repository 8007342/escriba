import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:escriba/app/platform/share_image.dart';
import 'package:escriba/app/rewards.dart' show RewardLevel;
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/share/postcard.dart';
import 'package:escriba/scribbles/share/share_scribble.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../scribble_helpers.dart';
import 'postcard_test.dart' show crossed;

class FakeSharing extends PictureSharing {
  FakeSharing({this.ways = (share: true, copy: true, save: true)});

  @override
  final PictureWays ways;
  PictureOutcome outcome = PictureOutcome.done;
  final List<(String, Uint8List, String?)> calls = [];

  Future<PictureOutcome> _call(String way, Uint8List png, [String? text]) {
    calls.add((way, png, text));
    return Future.value(outcome);
  }

  @override
  Future<PictureOutcome> share(Uint8List png, String text) => _call('share', png, text);
  @override
  Future<PictureOutcome> copy(Uint8List png) => _call('copy', png);
  @override
  Future<PictureOutcome> save(Uint8List png) => _call('save', png);
}

class _NoNetwork extends HttpOverrides {
  int asked = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    asked++;
    return super.createHttpClient(context);
  }
}

/// A page that turns by itself as the scribble's does.
class FakePage extends StatefulWidget {
  const FakePage({super.key, required this.library, this.level = RewardLevel.woah, this.own = const Duration(milliseconds: 1200)});

  final ScribbleLibrary library;
  final RewardLevel level;

  /// Its own wait (null: it does not turn by itself).
  final Duration? own;

  @override
  State<FakePage> createState() => FakePageState();
}

class FakePageState extends State<FakePage> {
  late Timer? turn = widget.own == null ? null : Timer(widget.own!, _turn);
  bool turned = false;
  final List<Duration?> held = [];
  late final scribble = crossed(loadShippedSentences('es').firstWhere((s) => s.isLetter));

  void _turn() => setState(() => turned = true);

  @override
  void initState() {
    super.initState();
    turn;
  }

  @override
  void dispose() {
    turn?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => turned
      ? const SizedBox()
      : Align(
          alignment: Alignment.bottomRight,
          child: ShareScribble(
            level: widget.level,
            scribble: scribble,
            library: widget.library,
            languages: const ['es'],
            onHold: (least) {
              held.add(least);
              turn?.cancel();
              turn = least == null || widget.own == null ? null : Timer(least > widget.own! ? least : widget.own!, _turn);
            },
          ),
        );
}

/// By its spoken name; needs the semantics on.
Finder get icon => find.bySemanticsLabel('share this scribble');

void main() {
  late ScribbleLibrary library;
  late FakeSharing sharing;
  final before = PictureSharing.instance;
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    library = loadShippedLibrary();
  });
  setUp(() => PictureSharing.instance = sharing = FakeSharing());
  tearDown(() => PictureSharing.instance = before);

  TestWidgetsFlutterBinding.ensureInitialized();
  final picture = find.byKey(const Key('share-picture'));
  Finder key(String k) => find.byKey(Key(k));

  Future<FakePageState> show(
    WidgetTester tester, {
    RewardLevel level = RewardLevel.woah,
    Duration? own = const Duration(milliseconds: 1200),
    Size size = const Size(1180, 820),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
        home: FakePage(key: UniqueKey(), library: library, level: level, own: own),
      ),
    );
    // The small files are read outside the test's clock.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    return tester.state<FakePageState>(find.byType(FakePage));
  }

  /// Until the ways out can be tapped.
  Future<void> ready(WidgetTester tester) async {
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 70));
      if (_active(tester)) return;
    }
    fail('the picture was never ready');
  }

  testWidgets('offered after a woah alone, and only where a picture can go anywhere', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final l in RewardLevel.values) {
      final page = await show(tester, level: l);
      expect(icon, l == RewardLevel.woah ? findsOneWidget : findsNothing, reason: l.name);
      expect(page.held, l == RewardLevel.woah ? [ShareScribble.stays] : isEmpty);
    }
    await show(tester);
    expect(tester.getSize(find.byType(ShareScribble)).shortestSide, greaterThanOrEqualTo(44));
    PictureSharing.instance = FakeSharing(ways: (share: false, copy: false, save: false));
    final page = await show(tester);
    expect(icon, findsNothing);
    expect(page.held, isEmpty);
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  testWidgets('the page waits six seconds, with no frames, and then turns', (tester) async {
    final page = await show(tester);
    await tester.pump(const Duration(milliseconds: 1300));
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'an idle page draws no frames');
    await tester.pump(const Duration(milliseconds: 4600));
    expect(page.turned, isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect(page.turned, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('a tap keeps the page for good; closing gives it back as it was', (tester) async {
    final page = await show(tester);
    await tester.tap(find.byType(ShareScribble));
    await tester.pump();
    expect(page.held.last, isNull);
    await ready(tester);
    await tester.tap(key('share-close'));
    await tester.pump();
    expect(picture, findsNothing);
    await tester.pump(const Duration(minutes: 2));
    expect(page.turned, isFalse);
    expect(find.byType(ShareScribble), findsOneWidget);
    expect(sharing.calls, isEmpty);
    // Again, and closed by a tap beside it while the picture is being made.
    await tester.tap(find.byType(ShareScribble));
    await tester.pump();
    await tester.tapAt(const Offset(3, 400));
    await tester.pump();
    expect(key('share-close'), findsNothing);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('each way is called inside the tap, with the picture ready, and nothing asks the network', (tester) async {
    final network = _NoNetwork(), had = HttpOverrides.current;
    HttpOverrides.global = network;
    addTearDown(() => HttpOverrides.global = had);
    await show(tester);
    await tester.tap(find.byType(ShareScribble));
    await tester.pump();
    // Not before the bytes are there.
    await tester.tap(key('share-share'));
    expect(sharing.calls, isEmpty);
    await ready(tester);
    final line = tester.widget<Text>(key('share-line')).data!.replaceAll('\u00A0', ' ');
    for (final way in ['share', 'copy', 'save']) {
      final at = tester.getCenter(key('share-$way'));
      tester.binding.handlePointerEvent(PointerDownEvent(pointer: 90, position: at));
      final n = sharing.calls.length;
      tester.binding.handlePointerEvent(PointerUpEvent(pointer: 90, position: at));
      expect(sharing.calls.length, n + 1, reason: '$way is called before the event returns');
      expect(sharing.calls.last.$1, way);
      expect(sharing.calls.last.$2.sublist(1, 4), 'PNG'.codeUnits);
      await tester.pump();
      await tester.pump();
      expect(tester.widget<Text>(key('share-note')).data, {'share': '', 'copy': 'copied', 'save': 'saved'}[way]);
    }
    expect(sharing.calls.first.$3, '$line\n$appAddress');
    expect(File('assets/content/share_lines.json').readAsStringSync(), contains(line));
    await tester.tap(key('share-another'));
    await tester.pump();
    expect(tester.widget<Text>(key('share-line')).data!.replaceAll('\u00A0', ' '), isNot(line));
    expect(network.asked, 0);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'the open sheet is still');
  });

  testWidgets('a cancelled share is silent, a failed one says so and can be tried again', (tester) async {
    await show(tester);
    await tester.tap(find.byType(ShareScribble));
    await tester.pump();
    await ready(tester);
    String note() => tester.widget<Text>(key('share-note')).data!;
    Future<void> tap(String way, PictureOutcome o) async {
      sharing.outcome = o;
      await tester.tap(key('share-$way'));
      await tester.pump();
      await tester.pump();
    }

    await tap('share', PictureOutcome.cancelled);
    expect(note(), '');
    await tap('share', PictureOutcome.failed);
    expect(note(), isNotEmpty);
    await tap('copy', PictureOutcome.done);
    expect(note(), 'copied');
    expect(sharing.calls, hasLength(3));
  });

  testWidgets('only the ways this browser has, on every screen without overflow', (tester) async {
    for (final size in const [Size(1180, 820), Size(820, 1180), Size(390, 844), Size(844, 390)]) {
      for (final ways in <PictureWays>[
        (share: true, copy: true, save: true),
        (share: false, copy: true, save: true),
        (share: false, copy: false, save: true),
      ]) {
        PictureSharing.instance = FakeSharing(ways: ways);
        await show(tester, size: size, own: null);
        await tester.tap(find.byType(ShareScribble));
        await tester.pump();
        await ready(tester);
        expect(tester.takeException(), isNull, reason: '$size');
        for (final (name, has) in [('share', ways.share), ('copy', ways.copy), ('save', ways.save)]) {
          expect(key('share-$name'), has ? findsOneWidget : findsNothing);
          if (!has) continue;
          final r = tester.getRect(key('share-$name'));
          expect(r.shortestSide, greaterThan(43.99));
          expect((Offset.zero & size).expandToInclude(r), Offset.zero & size, reason: '$name at $size');
        }
        final p = tester.getSize(picture);
        expect(p.width / p.height, moreOrLessEquals(1080 / 1350, epsilon: 0.01));
        expect(p.width, greaterThan(size.height < 400 ? 200 : 250), reason: '$size');
      }
    }
  });
}

/// The ways out are awake.
bool _active(WidgetTester tester) {
  for (final k in ['share-share', 'share-copy', 'share-save']) {
    final f = find.byKey(Key(k));
    if (f.evaluate().isEmpty) continue;
    return tester.widget<GestureDetector>(find.descendant(of: f, matching: find.byType(GestureDetector)).first).onTap != null;
  }
  return false;
}
