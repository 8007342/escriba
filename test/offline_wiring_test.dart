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

  test("Flutter's own worker stays off and its engine comes from the site", () {
    final boot = read('web/flutter_bootstrap.js');
    expect(boot, isNot(contains('serviceWorkerSettings:')));
    expect(boot, contains('canvaskit/'));
  });
}
