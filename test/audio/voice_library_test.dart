import 'package:escriba/audio/piper_voices.dart';
import 'package:escriba/audio/voice_library.dart';
import 'package:flutter_test/flutter_test.dart';

class _Store implements VoiceStore {
  _Store(this.fetching);

  @override
  Fetching fetching;
  int free = 1 << 40;
  bool works = true;

  /// How many pieces fail before one arrives.
  int broken = 0;
  final Map<String, int> have = {};
  final List<String> pieces = [];
  int idles = 0;

  /// Called before each piece.
  void Function()? before;

  @override
  Future<({int free, Map<String, int> have})?> look() async => works ? (free: free, have: {...have}) : null;

  @override
  Future<int?> piece(PiperVoice v) async {
    before?.call();
    pieces.add(v.id);
    if (broken > 0) {
      broken--;
      return null;
    }
    return have[v.id] = ((have[v.id] ?? 0) + v.size ~/ 4 + 1).clamp(0, v.size);
  }

  @override
  Future<void> idle() async => idles++;
}

void main() {
  final es = PiperVoice.of('es-ES')!, fr = PiperVoice.of('fr-FR')!;

  (VoiceLibrary, List<String>) library(_Store s, {bool Function(String)? needs}) {
    final ready = <String>[];
    final lib = VoiceLibrary(s, onReady: (v) => ready.add(v.id), needs: needs ?? (_) => true);
    for (final l in ['es-ES', 'fr-FR', 'ja-JP']) {
      lib.use(l);
    }
    return (lib, ready);
  }

  test('what each connection allows', () {
    expect(fetchingOn(type: 'wifi'), Fetching.byItself);
    expect(fetchingOn(type: 'ethernet'), Fetching.byItself);
    expect(fetchingOn(type: 'wifi', saveData: true), Fetching.onATap);
    for (final t in ['cellular', 'bluetooth', 'wimax', 'none']) {
      expect(fetchingOn(type: t), Fetching.never, reason: t);
    }
    for (final t in [null, 'unknown', 'other']) {
      expect(fetchingOn(type: t), Fetching.onATap, reason: '$t');
    }
    expect(fetchingOn(type: 'wifi', online: false), Fetching.never);
  });

  testWidgets('on Wi-Fi: one after the other, only when idle, nothing shown', (t) async {
    final s = _Store(Fetching.byItself);
    final (lib, ready) = library(s);
    lib.want(['es-ES', 'fr-FR', 'ja-JP']);
    await t.pump();
    expect(s.pieces, [for (var i = 0; i < 4; i++) es.id, for (var i = 0; i < 4; i++) fr.id]);
    expect(s.idles, 8);
    expect(ready, [es.id, fr.id]);
    expect(lib.offer.value, isNull);
  });

  testWidgets('a language ticked and never spoken is left alone, a voice that is here is used', (t) async {
    final s = _Store(Fetching.byItself);
    s.have[PiperVoice.of('ru-RU')!.id] = PiperVoice.of('ru-RU')!.size;
    final (lib, ready) = library(s);
    lib.want(['ar-SA', 'ru-RU']);
    await t.pump();
    expect(s.pieces, isEmpty);
    expect(ready, [PiperVoice.of('ru-RU')!.id]);
    lib.use('ar-SA');
    await t.pump();
    expect(ready, hasLength(2));
  });

  testWidgets('not told: offered, and fetched after the tap', (t) async {
    final s = _Store(Fetching.onATap);
    final (lib, ready) = library(s);
    lib.want(['es-ES', 'fr-FR']);
    await t.pump();
    expect(s.pieces, isEmpty);
    expect(lib.offer.value, VoiceOffer(const ['es-ES', 'fr-FR'], es.size + fr.size));
    lib.accept('fr-FR');
    await t.pump();
    expect(ready, [fr.id]);
    expect(lib.offer.value, VoiceOffer(const ['es-ES'], es.size));
  });

  testWidgets('on a mobile connection nothing is fetched, not even half way', (t) async {
    final s = _Store(Fetching.never);
    final (lib, _) = library(s);
    lib
      ..want(['es-ES'])
      ..accept();
    await t.pump();
    expect(s.pieces, isEmpty);
    expect(lib.offer.value, isNull);

    s.fetching = Fetching.byItself;
    s.before = () => s.fetching = Fetching.never;
    await lib.run();
    expect(s.pieces, hasLength(1));
  });

  testWidgets('a lost connection is tried again quietly and goes on where it was', (t) async {
    final s = _Store(Fetching.byItself)..broken = 1;
    s.have[es.id] = es.size ~/ 2;
    final (lib, ready) = library(s);
    lib.want(['es-ES']);
    await t.pump();
    expect(ready, isEmpty);
    await t.pump(VoiceLibrary.retries.first);
    await t.pump();
    expect(ready, [es.id]);
    expect(s.pieces, hasLength(3), reason: 'the half that was there stayed');
  });

  testWidgets('it gives up for the day', (t) async {
    final s = _Store(Fetching.byItself)..broken = 1000;
    final (lib, _) = library(s);
    lib.want(['es-ES']);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(minutes: 11));
    }
    expect(s.pieces, hasLength(1 + VoiceLibrary.retries.length));
  });

  testWidgets('no room, a good voice already, or no runtime: nothing', (t) async {
    final full = _Store(Fetching.byItself)..free = es.size * 2;
    library(full).$1.want(['es-ES']);
    final good = _Store(Fetching.byItself);
    library(good, needs: (_) => false).$1.want(['es-ES']);
    final without = _Store(Fetching.byItself)..works = false;
    library(without).$1.want(['es-ES']);
    await t.pump();
    expect([...full.pieces, ...good.pieces, ...without.pieces], isEmpty);
  });

  test('every voice names its licence, and none forbids a use', () {
    for (final v in PiperVoice.all.values) {
      expect(v.licence, anyOf('CC0', 'CC BY 4.0'), reason: v.id);
      expect(v.sha256, hasLength(64));
      expect(v.source, isNotEmpty);
    }
    expect(PiperVoice.of('ar_SA')!.id, startsWith('ar_JO'));
    expect(PiperVoice.of('zh-HK'), isNull);
  });

  test('Arabic without its vowels is left to the system', () {
    expect(PiperVoice.canSay('ذَهَبَ الوَلَدُ إِلَى المَدْرَسَةِ.'), isTrue);
    expect(PiperVoice.canSay('من ابنة أبي وأمي'), isFalse);
    expect(PiperVoice.canSay('gato'), isTrue);
  });
}
