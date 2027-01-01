import 'dart:convert';
import 'dart:math';

import 'package:escriba/storage/records.dart';
import 'package:escriba/sync/shared_progress.dart';
import 'package:escriba/sync/stamp.dart';
import 'package:flutter_test/flutter_test.dart';

String text(SharedProgress p) {
  Object? sorted(Object? v) => switch (v) {
        Map() => {for (final k in v.keys.cast<String>().toList()..sort()) k: sorted(v[k])},
        List() => [for (final e in v) sorted(e)],
        _ => v,
      };
  return jsonEncode(sorted(p.toJson()));
}

/// A pretend device with a clock of its own.
class Device {
  Device(String id, this.offset) {
    clock = StampClock(id, now: () => DateTime.fromMillisecondsSinceEpoch(time + offset));
  }

  static int time = 0;
  final int offset;
  late final StampClock clock;
  var progress = const SharedProgress();
  var _n = 0;

  void practise(String item, String step, {double? beauty}) {
    final old = progress.items[item];
    final at = clock.next(replaces: old?.state.stamp ?? Stamp.zero);
    progress = progress.merge(SharedProgress(
      generation: progress.generation,
      items: {item: SharedItem.of(at, {'step': step, 'bestBeauty': ?beauty})},
      days: {'day ${time ~/ 1000}'},
      answers: {'${clock.device}-${_n++}': {'item': item}},
    ));
  }

  void erase() => progress = SharedProgress.erased(clock.next(replaces: progress.generation));

  void meet(Device o) {
    final both = progress.merge(o.progress);
    for (final d in [this, o]) {
      d.progress = both;
      for (final i in both.items.values) {
        d.clock.see(i.state.stamp);
      }
    }
  }

  String? step(String item) => progress.items[item]?.value?['step'] as String?;
}

void main() {
  setUp(() => Device.time = 1000000000);
  const day = Duration.millisecondsPerDay;

  test('a letter that fell back after sharing stays back', () {
    final pad = Device('pad', 0), phone = Device('phone', 0);
    pad.practise('a', 'mastered');
    pad.meet(phone);
    Device.time += 1000;
    phone.practise('a', 'copy');
    pad.meet(phone);
    expect(pad.step('a'), 'copy');
  });

  test('so it does when the clock of the second device is a month slow', () {
    final pad = Device('pad', 0), phone = Device('phone', -30 * day);
    pad.practise('a', 'mastered');
    pad.meet(phone);
    phone.practise('a', 'copy');
    pad.meet(phone);
    expect(pad.step('a'), 'copy');
  });

  test('a clock a year ahead can be overruled and spoils no other item', () {
    final wrong = Device('wrong', 365 * day), pad = Device('pad', 0), phone = Device('phone', 0);
    wrong.practise('a', 'recall');
    pad.meet(wrong);
    pad.practise('a', 'copy');
    pad.practise('b', 'trace');
    pad.meet(wrong);
    expect(wrong.step('a'), 'copy');
    expect(pad.progress.items['b']!.state.stamp.ms, Device.time);
    Device.time += 1000;
    phone.practise('b', 'recall');
    pad.meet(phone);
    expect(pad.step('b'), 'recall');
  });

  test('a device back after a month does not undo newer work', () {
    final pad = Device('pad', 0), phone = Device('phone', 0);
    phone.practise('a', 'trace');
    phone.practise('b', 'trace');
    Device.time += 30 * day;
    pad.practise('a', 'recall');
    pad.meet(phone);
    expect((pad.step('a'), pad.step('b')), ('recall', 'trace'));
  });

  test('a state is taken whole, but the best beauty is the larger one', () {
    final pad = Device('pad', 0), phone = Device('phone', 0);
    pad.practise('a', 'recall', beauty: .9);
    Device.time += 1000;
    phone.practise('a', 'copy', beauty: .4);
    pad.meet(phone);
    expect(phone.progress.items['a']!.value, {'step': 'copy', 'bestBeauty': .9});
  });

  test('answers of both devices on one day are all there, once', () {
    final pad = Device('pad', 0), phone = Device('phone', 0);
    for (var i = 0; i < 10; i++) {
      pad.practise('a$i', 'copy');
    }
    for (var i = 0; i < 5; i++) {
      phone.practise('a$i', 'copy');
    }
    pad.meet(phone);
    pad.meet(phone);
    expect(pad.progress.answers, hasLength(15));
    expect(phone.progress.days, hasLength(1));
  });

  test('erasing wins over a device that did not know, also over its later practice', () {
    final pad = Device('pad', 0), phone = Device('phone', 0);
    pad.practise('a', 'mastered');
    pad.meet(phone);
    pad.erase();
    Device.time += 5 * day;
    phone.practise('b', 'copy');
    pad.meet(phone);
    expect(phone.progress.items, isEmpty);
    expect(phone.progress.answers, isEmpty);
    phone.practise('b', 'trace');
    pad.meet(phone);
    expect(pad.step('b'), 'trace');
  });

  test('progress from before the stamps is as old as its last answer', () {
    Map<String, Object?> state(String at) => {
          'recent': [{'at': '2026-01-01T00:00:00.000Z'}, {'at': at}],
          'card': {'lastReview': '2026-12-31T00:00:00.000Z'},
        };
    final little = firstStamp(state('2026-02-01T00:00:00.000Z'), 'z');
    expect(firstStamp(state('2026-11-01T00:00:00.000Z'), 'a') > little, isTrue);
    expect(firstStamp({'card': {'lastReview': '2026-03-01T00:00:00.000Z'}}, 'a') > little, isTrue);
    expect(firstStamp({}, 'a').ms, 0);
  });

  test('the clock does not run backwards', () {
    var now = 5000;
    final c = StampClock('a', now: () => DateTime.fromMillisecondsSinceEpoch(now));
    final first = c.next();
    now = 1000;
    final second = c.next();
    expect(second > first, isTrue);
    expect(StampClock('a', now: () => DateTime.fromMillisecondsSinceEpoch(now), last: c.last).next() > second, isTrue);
  });

  test('no handwriting is in a shared answer', () {
    final a = StoredAttempt.fromStrokes(
      itemId: 'x',
      createdAt: DateTime.utc(2027),
      meta: {
        'assistance': 'recall', 'durationMs': 900, 'expectedMs': 800, 'retry': false,
        'assessment': {'legible': true, 'strokes': [1, 2]},
        'undoLog': [1], 'frame': {'left': 1}, 'kinematics': {'smoothness': 1}, 'anything new': 'ink',
      },
      strokes: [[1, 2, 3, 4]],
    );
    expect(sharedAnswer(a), {
      'item': 'x', 'at': '2027-01-01T00:00:00.000Z', 'level': 'recall', 'legible': true, 'ms': 900, 'expectedMs': 800,
    });
  });

  test('in any order and any number of meetings, all devices end alike', () {
    for (var seed = 0; seed < 300; seed++) {
      final r = Random(seed);
      Device.time = 1000000000;
      final ds = [for (var i = 0; i < 4; i++) Device('d$i', (r.nextInt(5) - 2) * r.nextInt(3 * day))];
      for (var i = 0; i < 60; i++) {
        Device.time += r.nextInt(day ~/ 4);
        final d = ds[r.nextInt(4)];
        switch (r.nextInt(20)) {
          case 0:
            d.erase();
          case < 6:
            final o = ds[r.nextInt(4)];
            if (o != d) d.meet(o);
          default:
            d.practise('i${r.nextInt(6)}', 's$i', beauty: r.nextBool() ? r.nextDouble() : null);
        }
      }
      final all = [for (final d in ds) d.progress];
      final want = text(all.reduce((a, b) => a.merge(b)));
      for (var k = 0; k < 6; k++) {
        final order = [...all, ...all]..shuffle(r);
        expect(text(order.reduce((a, b) => a.merge(b))), want, reason: 'seed $seed');
        // Grouped the other way.
        expect(text(order.reversed.reduce((a, b) => b.merge(a))), want, reason: 'seed $seed');
      }
      expect(text(SharedProgress.fromJson(jsonDecode(jsonEncode(all.first.toJson())) as Map)), text(all.first));
    }
  });

  test('two devices restored from one backup still agree', () {
    const s = Stamp(5, 0, 'same');
    final a = SharedItem.of(s, {'step': 'copy'}), b = SharedItem.of(s, {'step': 'recall'});
    expect(a.merge(b).value, b.merge(a).value);
  });
}
