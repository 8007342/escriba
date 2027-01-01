/// Shares the progress of [AppServices] through iCloud, by way of
/// `ios/Runner/CloudChannel.swift`, which only carries named texts.
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/services.dart';
import 'cloud_docs.dart';

/// [otherAccount]: another person's iCloud; nothing is sent until the learner
/// says so. [deleted]: the learner deleted the data in the iCloud settings;
/// sharing is then off, and it is not put back by itself.
enum CloudState { off, on, noAccount, offline, otherAccount, full, deleted, unsupported }

class CloudSharing with WidgetsBindingObserver {
  CloudSharing(this.s, {this.wait = const Duration(seconds: 3), this.channel = const MethodChannel('escriba/cloud')}) {
    channel.setMethodCallHandler(_told);
    s.onSharedChange = _changed;
    s.onErased = _erased;
    WidgetsBinding.instance.addObserver(this);
  }

  final MethodChannel channel;

  final AppServices s;

  /// How long changes are gathered before they are handed over.
  final Duration wait;
  final ValueNotifier<CloudState> state = ValueNotifier(CloudState.off);
  Timer? _timer;
  bool _running = false;

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    s.onSharedChange = s.onErased = null;
    channel.setMethodCallHandler(null);
    state.dispose();
  }

  /// [newAccount]: the learner agreed to share with the account that is
  /// signed in now.
  Future<void> start({bool newAccount = false}) async {
    if (_running && !newAccount || !s.sharesProgress) return;
    final String? answer;
    try {
      answer = await channel.invokeMethod<String>('start', {'newAccount': newAccount});
    } on MissingPluginException {
      state.value = CloudState.unsupported;
      return;
    } on PlatformException {
      state.value = CloudState.offline;
      return;
    }
    state.value = CloudState.values.asNameMap()[answer] ?? CloudState.unsupported;
    if (state.value != CloudState.on) return;
    _running = true;
    // What is there already, also what was changed while sharing was not
    // possible. The other side passes over what iCloud has.
    s.takeSharedChanges();
    final docs = toDocs(s.shared!).entries.toList();
    for (var i = 0; i < docs.length; i += _atOnce) {
      await channel.invokeMethod('send', {'docs': Map.fromEntries(docs.skip(i).take(_atOnce))});
    }
  }

  static const _atOnce = 100;

  /// The switch in Settings.
  Future<void> share(bool on) async {
    await s.setSharesProgress(on);
    if (on) return start();
    await _stop();
    state.value = CloudState.off;
  }

  Future<void> _stop() async {
    _running = false;
    _timer?.cancel();
    _timer = null;
    await channel.invokeMethod('stop');
  }

  void _changed() {
    if (_running) _timer ??= Timer(wait, () => unawaited(flush()));
  }

  /// Hands over what changed.
  Future<void> flush() async {
    _timer?.cancel();
    _timer = null;
    if (!_running) return;
    final names = s.takeSharedChanges();
    if (names.isNotEmpty) await _send(names);
  }

  Future<void> _send(Set<String> names) async {
    final docs = toDocs(s.sharedOnly(names)!)..removeWhere((k, _) => !names.contains(k));
    if (docs.isNotEmpty) await channel.invokeMethod('send', {'docs': docs});
  }

  Future<void> _erased() async {
    // Erased only here: should sharing be switched on again, everything has
    // to come anew.
    if (!s.sharesProgress) return channel.invokeMethod('forget');
    if (!_running) return;
    s.takeSharedChanges();
    await channel.invokeMethod('erase');
    await channel.invokeMethod('send', {'docs': toDocs(s.shared!)});
  }

  Future<Object?> _told(MethodCall call) async {
    switch (call.method) {
      case 'received':
        // False: not stored, it has to come again.
        if (!_running) return false;
        try {
          await _received((call.arguments as Map).cast<String, String>());
          return true;
        } on Object catch (e, st) {
          FlutterError.reportError(FlutterErrorDetails(exception: e, stack: st, library: 'progress sharing'));
          return false;
        }
      case 'state':
        final now = CloudState.values.asNameMap()[call.arguments] ?? CloudState.unsupported;
        if (now == CloudState.deleted) await s.setSharesProgress(false);
        // Full: what is there still arrives.
        if (now != CloudState.full) _running = false;
        state.value = now;
    }
    return null;
  }

  Future<void> _received(Map<String, String> docs) async {
    final read = fromDocs(docs), before = s.shared!.generation;
    await s.adopt(read.progress);
    final now = s.shared!.generation;
    // Erased elsewhere: what was waiting here is from before.
    if (now > before) await channel.invokeMethod('discard');
    final mine = toDocs(s.sharedOnly(read.generations.keys.toSet())!);
    final ours = <String>{}, old = <String>[];
    for (final e in read.generations.entries) {
      if (mine.containsKey(e.key)) {
        if (now > e.value || _mark(e.key, mine[e.key]!) != _mark(e.key, docs[e.key]!)) ours.add(e.key);
      } else if (now > e.value) {
        old.add(e.key);
      }
    }
    if (ours.isNotEmpty) await _send(ours);
    if (old.isNotEmpty) await channel.invokeMethod('remove', {'names': old});
  }

  /// What tells two versions of a document apart: not the text, or two
  /// versions of the app that write the same state differently would send it
  /// to and fro for ever.
  static Object _mark(String name, String doc) {
    final p = fromDocs({name: doc}).progress;
    return [
      for (final i in p.items.values) ...[i.state.stamp.toJson(), i.bestBeauty],
      for (final l in p.proficiency.values) l.stamp.toJson(),
      p.languages?.stamp.toJson(),
      p.days.toList()..sort(),
    ].toString();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => switch (state) {
        AppLifecycleState.resumed => unawaited(_awake()),
        AppLifecycleState.paused => unawaited(_sync()),
        _ => null,
      };

  Future<void> _awake() async {
    await start();
    await _sync();
  }

  Future<void> _sync() async {
    await flush();
    if (_running) await channel.invokeMethod('sync');
  }
}
