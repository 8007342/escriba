import 'dart:convert';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/storage/storage.dart';
import 'package:escriba/sync/cloud_docs.dart';
import 'package:escriba/sync/cloud_sharing.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';

var now = DateTime.utc(2027, 1, 1, 12);

/// What ios/Runner/CloudChannel.swift does, with a map for iCloud: a save
/// over a version this device has not seen is refused and comes back.
class Cloud {
  final records = <String, (int, String)>{};
  final devices = <Phone>[];
  int _version = 0, saves = 0;

  /// Everyone sends and fetches until nothing moves.
  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      final before = saves;
      for (final d in devices) {
        await d.sharing.flush();
        await d.exchange();
      }
      if (saves == before && devices.every((d) => d.pending.isEmpty)) return;
    }
    fail('devices send to and fro without end');
  }
}

class Phone {
  Phone(this.cloud, this.name);

  final Cloud cloud;
  final String name;
  final repo = MemoryRepository();
  final pending = <String, String>{}, known = <String, (int, String)>{};
  final calls = <String>[];
  String account = 'on';
  bool on = false;
  late AppServices s;
  late CloudSharing sharing;
  late final channel = MethodChannel('cloud.$name');

  Future<void> start({Profile? profile}) async {
    s = await testServices(repo: repo, profile: profile, sharing: true, clock: () => now);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, _call);
    sharing = CloudSharing(s, channel: channel, wait: const Duration(hours: 1));
    cloud.devices
      ..remove(this)
      ..add(this);
    await sharing.start();
  }

  Future<Object?> _call(MethodCall c) async {
    calls.add(c.method);
    final args = c.arguments as Map?;
    switch (c.method) {
      case 'start':
        on = account == 'on';
        return account;
      case 'send':
        for (final e in (args!['docs'] as Map).cast<String, String>().entries) {
          known[e.key]?.$2 == e.value ? pending.remove(e.key) : pending[e.key] = e.value;
        }
      case 'remove':
        (args!['names'] as List).cast<String>().forEach(_delete);
      case 'erase':
        known.keys.toList().forEach(_delete);
        pending.clear();
      case 'discard':
        pending.clear();
      case 'forget':
        pending.clear();
        known.clear();
      case 'stop':
        on = false;
    }
    return null;
  }

  void _delete(String n) {
    cloud.records.remove(n);
    known.remove(n);
    pending.remove(n);
  }

  Future<Object?> tell(String method, Object? args) async {
    Object? answer;
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
      (b) => answer = b == null ? null : const StandardMethodCodec().decodeEnvelope(b),
    );
    return answer;
  }

  Future<void> exchange() async {
    if (!on) return;
    for (final e in {...pending}.entries) {
      if (cloud.records[e.key]?.$1 != known[e.key]?.$1) continue;
      known[e.key] = cloud.records[e.key] = (++cloud._version, e.value);
      pending.remove(e.key);
      cloud.saves++;
    }
    known.removeWhere((k, _) => !cloud.records.containsKey(k));
    final news = {
      for (final e in cloud.records.entries)
        if (known[e.key]?.$1 != e.value.$1) e.key: e.value,
    };
    if (news.isEmpty) return;
    known.addAll(news);
    expect(await tell('received', {for (final e in news.entries) e.key: e.value.$2}), isTrue);
  }

  Future<void> practise(String key, {bool legible = true}) async {
    now = now.add(const Duration(minutes: 1));
    await s.saveState((s.states[key] ?? learning.ItemState(key: key)).record(
      learning.AttemptRecord(
        level: learning.Assistance.trace, legible: legible, shapeScore: .8, duration: const Duration(seconds: 2), at: now,
        sessionId: 's', expected: const Duration(seconds: 2),
      ),
      scheduler: learning.ReviewScheduler(),
    ));
  }

  String get all => jsonEncode(toDocs(s.shared!));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Cloud cloud;
  late Phone a, b;
  setUp(() async {
    now = DateTime.utc(2027, 1, 1, 12);
    cloud = Cloud();
    a = Phone(cloud, 'a');
    b = Phone(cloud, 'b');
    await a.start();
    await b.start();
  });
  tearDown(() {
    a.sharing.dispose();
    b.sharing.dispose();
  });

  test('practised on one, there on the other, and then quiet', () async {
    await a.practise('a');
    await b.practise('a', legible: false);
    await b.practise('b');
    await a.s.saveProficiency([learning.ScriptProficiency.fromReport('cyrl', learning.SelfReport.never)]);
    await a.s.addAttempt(StoredAttempt(itemId: 'a', createdAt: now));
    await b.s.updateProfile(b.s.profile.copyWith(targetScripts: ['grek']));
    await cloud.settle();
    expect(a.all, b.all);
    expect(a.s.states.keys, unorderedEquals(['a', 'b']));
    expect(a.s.states['a']!.recent.single.legible, isFalse);
    expect(b.s.practiceDays, hasLength(1));
    expect(a.s.profile.targetScripts, ['grek']);
    final n = cloud.saves;
    await a.start();
    await cloud.settle();
    expect(cloud.saves, n, reason: 'a new start sends nothing again');
  });

  test('only what changed is handed over', () async {
    await a.practise('a');
    await a.practise('b');
    await cloud.settle();
    await a.practise('b');
    await a.sharing.flush();
    expect(a.pending.keys, ['item/b']);
  });

  test('erased on one, gone on both, though the other had changes waiting', () async {
    await a.practise('a');
    await cloud.settle();
    await b.practise('b');
    await b.sharing.flush();
    await a.s.eraseAll();
    await cloud.settle();
    expect([...a.s.states.keys, ...b.s.states.keys], isEmpty);
    expect(cloud.records.keys.where((k) => k.startsWith('item/')), isEmpty);
    await b.practise('c');
    await cloud.settle();
    expect(a.s.states.keys, ['c']);
  });

  test('erasing with sharing off erases only here, and it stays off', () async {
    await a.practise('a');
    await cloud.settle();
    await a.sharing.share(false);
    await a.s.eraseAll();
    await a.start();
    await cloud.settle();
    expect((a.on, a.s.sharesProgress, a.s.states.length, b.s.states.length), (false, false, 0, 1));
    await a.sharing.share(true);
    await cloud.settle();
    await a.start();
    await cloud.settle();
    expect((a.s.states.length, b.s.states.length), (1, 1));
  });

  test('a newer format is neither read nor overwritten', () async {
    await a.practise('a');
    await cloud.settle();
    final newer = jsonEncode({'v': 2, 'g': [0, 0, ''], 'd': 'what?'});
    cloud.records['item/a'] = (++cloud._version, newer);
    await cloud.settle();
    expect(cloud.records['item/a']!.$2, newer);
    expect(a.s.states.keys, ['a']);
  });

  test('broken documents do not stop the others', () {
    final good = toDocs(a.s.shared!);
    final read = fromDocs({...good, 'item/x': '{', 'item/y': '{"v":1,"g":[0,0,""],"d":3}'});
    expect(read.generations.keys, good.keys);
  });

  test('another account or data deleted in the settings: nothing is sent', () async {
    for (final state in ['otherAccount', 'deleted']) {
      await a.tell('state', state);
      a.calls.clear();
      await a.practise('a');
      await a.sharing.flush();
      expect(a.sharing.state.value.name, state);
      expect(a.calls, isEmpty);
    }
    await a.start();
    expect(a.s.sharesProgress, isFalse);
    expect(a.calls, isEmpty, reason: 'not put back by itself');
  });

  test('without an account nothing happens', () async {
    final c = Phone(cloud, 'c')..account = 'noAccount';
    await c.start();
    await c.practise('a');
    await c.sharing.flush();
    expect(c.calls, ['start']);
    c.sharing.dispose();
  });

  test('an open round goes on from what arrives', () async {
    final c = Phone(cloud, 'c');
    await c.start(profile: calibratedProfile(targets: ['cyrl']));
    await c.s.saveProficiency([learning.ScriptProficiency.fromReport('cyrl', learning.SelfReport.never)]);
    final p = PracticeController(c.s);
    final key = c.s.itemsFor('cyrl').firstWhere((i) => i.id == p.plannerCard!.itemId).stateKey;
    now = now.add(const Duration(minutes: 1));
    await b.practise(key);
    await b.practise(key);
    final seen = b.s.states[key]!.progress.attempts;
    await cloud.settle();
    p.recordForTest(p.plannerCard!, legible: true);
    await pumpEventQueue();
    expect(c.s.states[key]!.progress.attempts, seen + 1);
    await cloud.settle();
    expect(b.s.states[key]!.progress.attempts, seen + 1);
    p.dispose();
    c.sharing.dispose();
  });
}
