import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The installed app starts without a network: the parts that make it so are
/// still wired to each other (the behaviour itself was tried in a browser).
void main() {
  String read(String p) => File(p).readAsStringSync();

  test('the page registers the worker, the build lists what it keeps', () {
    expect(read('web/index.html'), contains('sw.js'));
    expect(read('web/sw.js'), contains('precache.json'));
    expect(read('scripts/cf-build.sh'), contains('tool/pwa/precache.sh'));
    expect(read('web/_headers'), allOf(contains('/sw.js'), contains('/precache.json')));
  });

  test('no answer waits until its copy is written', () {
    final worker = read('web/sw.js');
    expect(worker, isNot(contains('await cache.put(page')));
    expect(worker, contains('e.waitUntil(cache.put('));
  });

  test("Flutter's own worker stays off and its engine comes from the site", () {
    final boot = read('web/flutter_bootstrap.js');
    expect(boot, isNot(contains('serviceWorkerSettings:')));
    expect(boot, contains('canvaskit/'));
  });

  group('the closed notebook in the page', () {
    final page = read('web/index.html');

    test('is there before any script, with nothing from elsewhere', () {
      expect(page.indexOf('id="cover"'), inInclusiveRange(0, page.indexOf('flutter_bootstrap.js" async')));
      expect(page.indexOf('</template>'), lessThan(page.indexOf('</head>')), reason: 'a page still arriving is never a bare desk');
      expect(RegExp(r'''(?:src|href)=["']https?:|url\(["']?https?:''').hasMatch(page), isFalse);
      for (final f in ['cover-wide', 'cover-tall', 'press-wide', 'press-tall']) {
        expect(File('assets/cover/$f.webp').existsSync(), isTrue, reason: f);
      }
      expect(page, contains("'assets/assets/cover/' + kind + '-' + a + '.webp'"));
    });

    test('leaves the same edges free as the app, and has a colour before any picture', () {
      for (final side in ['top', 'right', 'bottom', 'left']) {
        expect(page, contains('env(safe-area-inset-$side,0px)'));
      }
      expect(page, contains('#cover .low { background: #'));
    });

    test('never outlives the first frame of an app that does not know it', () {
      // In a script of its own, before the one that draws the cover.
      final guard = page.indexOf("addEventListener('flutter-first-frame'");
      expect(guard, greaterThan(0));
      expect(page.substring(guard, page.indexOf('window.__escribaCover = {')), contains('</script>'));
    });

    test('moves by opacity and transform alone, all of it from the start', () {
      final style = page.substring(page.indexOf('#cover {'), page.indexOf('@font-face'));
      expect(style, isNot(anyOf(contains('@keyframes'), contains('animation:'))));
      for (final m in RegExp(r'transition: (\w+)').allMatches(style)) {
        expect(m[1], 'opacity');
      }
      final script = page.substring(page.indexOf('window.__coverStart ='), page.indexOf('</head>'));
      expect(script, isNot(contains('requestAnimationFrame')));
      // The one place that animates, without a delay: WebKit begins a delayed
      // animation from the main thread, which is busy.
      expect('.animate('.allMatches(script), hasLength(1));
      expect(script, contains("el.animate(frames, { duration: ms, fill: 'both' })"));
      expect(script, isNot(contains('steps(')));
    });

    test('its pictures come from the device first', () {
      final worker = read('web/sw.js');
      expect(worker, contains("new URL('assets/assets/cover/'"));
      expect(worker, contains('Date.now() < slowUntil || cover'));
    });
  });
}
