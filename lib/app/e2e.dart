/// Browser end-to-end hook (task 10.3), off unless the page URL carries
/// `?e2e=1`.
///
/// When on:
/// - Flutter semantics are switched on, so the web engine mirrors the
///   widget tree as `<flt-semantics>` DOM nodes; key controls carry their widget key
///   as a semantics identifier (the `flt-semantics-identifier` attribute) that a
///   CDP script can find, e.g. `[flt-semantics-identifier="calibration-done"]`.
/// - Key events are printed to the console as `escriba:e2e <event>` lines.
///
/// See `tool/e2e/README.md`. Release builds keep the hook (the check runs
/// against a release build); it costs nothing while off.
library;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart' show visibleForTesting;

abstract final class E2e {
  static bool _enabled = false;
  static SemanticsHandle? _semantics;

  /// Where lines go (tests replace it). Defaults to the console.
  static void Function(String line) sink = _print;

  static bool get enabled => _enabled;

  /// Turns the hook on when [uri] (default: the page URL) has `e2e=1`.
  /// Call after the binding is initialised.
  static void init([Uri? uri]) {
    final u = uri ?? Uri.base;
    if (u.queryParameters['e2e'] != '1') return;
    _enabled = true;
    _semantics ??= SemanticsBinding.instance.ensureSemantics();
    log('ready');
  }

  /// For tests: turns the hook on or off without touching semantics.
  @visibleForTesting
  static set enabled(bool v) => _enabled = v;

  /// For tests: turns the hook off and releases semantics.
  @visibleForTesting
  static void reset() {
    _enabled = false;
    _semantics?.dispose();
    _semantics = null;
  }

  /// Prints `escriba:e2e <event>` when the hook is on.
  static void log(String event) {
    if (_enabled) sink('escriba:e2e $event');
  }

  // print is what reaches the browser console in a release build.
  // ignore: avoid_print
  static void _print(String line) => print(line);
}
