// The catalogue of remarks, and which of them is shown when.
import 'dart:ui' show PictureRecorder;

import 'package:escriba/app/remarks.dart';
import 'package:escriba/grading/teacher_note.dart';
import 'package:escriba/notebook/pages/card/remark_icons.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every remark is short, plain, and has an id of its own', () {
    expect({for (final r in remarks) r.id}, hasLength(remarks.length));
    for (final r in remarks) {
      expect(r.text.length, lessThanOrEqualTo(72), reason: r.text);
      expect(r.text, isNot(contains('—')));
      expect(r.text.endsWith('.'), isTrue, reason: r.text);
    }
  });

  test('one without a source is never shown', () {
    final unchecked = [for (final r in remarks) if (!r.checked) r];
    expect(unchecked, isNotEmpty);
    for (final r in unchecked) {
      for (final text in [r.about, '${r.about}${r.about}', 'аб']) {
        expect(firstRemark(script: r.script, track: r.script, text: text, seen: const {}, from: [r]), isNull);
        for (final id in NoteId.values) {
          expect(remarkFor(TeacherNote(id, NoteTone.red), script: r.script, track: r.script, text: text, from: [r]), isNull);
        }
      }
    }
  });

  test('first met: once for a learner, in the order of the catalogue', () {
    String? first(String text, Set<String> seen, {String script = 'arab', String? track, String? hand}) =>
        firstRemark(script: script, track: track ?? script, text: text, seen: seen, hand: hand)?.id;
    expect(first('ا', {}), 'arab.rtl');
    expect(first('ا', {'arab.rtl'}), isNull);
    expect(first('ب', {'arab.rtl'}), 'arab.dots');
    expect(first('بيت', {'arab.rtl', 'arab.dots', 'arab.dotUnder', 'arab.bodyFirst'}), 'arab.tooth');
    // What is true of the printed letters is not said of another hand.
    expect(first('ד', {}, script: 'hebr'), 'hebr.corner');
    expect(first('ד', {}, script: 'hebr', hand: 'hebr-cursive'), isNull);
    expect(first('т', {}, script: 'cyrl', hand: 'cyrl-cursive'), 'cyrl.m');
    expect(first('が', {}, script: 'jpan'), 'kana.ticks');
    expect(first('강', {'hang.king', 'hang.block'}, script: 'hang'), 'hang.ieung');
  });

  test('with a fault: the remark about the fewest letters, and not twice running', () {
    const n = TeacherNote(NoteId.marksHigh, NoteTone.red, asked: 'ب');
    expect(remarkFor(n, script: 'arab', track: 'arab', text: 'ب')!.id, 'arab.dotUnder');
    expect(remarkFor(n, script: 'arab', track: 'arab', text: 'ب', last: 'arab.dotUnder')!.id, 'arab.dots');
    const reads = TeacherNote(NoteId.readsAs, NoteTone.red, asked: 'ה', other: 'ח');
    expect(remarkFor(reads, script: 'hebr', track: 'hebr', text: 'ה')!.id, 'hebr.gap');
    expect(remarkFor(const TeacherNote(NoteId.readsAs, NoteTone.red, asked: 'ה', other: 'ב'), script: 'hebr', track: 'hebr', text: 'ה'), isNull);
  });

  test('every drawing can be drawn', () {
    for (final i in RemarkIcon.values) {
      RemarkIconPainter(i).paint(Canvas(PictureRecorder()), const Size(40, 40));
    }
  });
}
