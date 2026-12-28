// Profiles stored by earlier versions keep working (openspec change
// language-pairs-and-latin, design D3).
import 'dart:convert';
import 'dart:io';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

Map<String, Object?> fixture(String name) =>
    (jsonDecode(File('test/storage/fixtures/$name.json').readAsStringSync()) as Map).cast<String, Object?>();

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  for (final name in ['profile_v1', 'profile_v2', 'profile_defaults', 'profile_one_target', 'profile_unknown_ids']) {
    test('$name loads and is stored back unchanged', () async {
      final json = fixture(name);
      final repo = MemoryRepository();
      await repo.open();
      await repo.saveProfile(Profile.fromJson(json));
      final s = await testServices(repo: repo, deviceLanguage: 'es');
      await s.updateProfile(s.profile.copyWith());
      expect((await repo.loadProfile()).toJson(), {...json, 'schemaVersion': 2});
    });
  }

  test('the defaults are the ones learners already have', () {
    expect(Profile.defaults().toJson(), fixture('profile_defaults'));
  });

  test('unknown languages and tracks are kept and ignored', () async {
    final s = await testServices(profile: Profile.fromJson(fixture('profile_unknown_ids')));
    expect(s.targets, ['latn-en']);
    expect(s.understood, ['ja']);
    expect(s.profile.targetScripts, ['latn-en', 'xx']);
    expect(s.profile.knownLanguages, ['ja', 'tlh']);
    expect(PracticeController(s).plannerCard, isNotNull);
  });

  group('first start', () {
    Future<List<String>> ticked(String device) async =>
        (await testServices(deviceLanguage: device)).profile.knownLanguages;

    test('ticks the device language when the app explains things in it, else English', () async {
      expect(await ticked('fr'), ['fr']);
      expect(await ticked('es-MX'), ['es']);
      expect(await ticked('en_GB'), ['en']);
      expect(await ticked('ja'), ['en']);
      expect(await ticked('de'), ['en']);
    });

    test('never touches a stored profile', () async {
      final s = await testServices(profile: Profile.fromJson(fixture('profile_v1')), deviceLanguage: 'es');
      expect(s.profile.knownLanguages, ['en', 'fr', 'es']);
    });
  });

  testWidgets('calibration leaves no state on a Latin letter', (tester) async {
    final s = await testServices();
    final vms = await pumpReal(tester, const Size(1366, 1024), s);
    final p = vms.practice as PracticeController;
    for (var i = 0; i < calibrationLetters.length; i++) {
      await writeStroke(tester, strokeIn(tester, const Key('slot-calibration')), start: Duration(seconds: i * 5));
      p.calibrationNext();
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(s.baseline, isNotNull);
    expect((await s.repo.allItemStates()).keys.where((k) => k.startsWith('latin.')), isEmpty);
  });

  test('Latin tracks share their hands and what the learner likes about them', () async {
    final s = await testServices(profile: calibratedProfile(targets: ['latn-en', 'latn-fr', 'cyrl']));
    expect(s.modelStyle('latn-fr').id, 'latn-print', reason: 'the print the stroke demos are drawn for');
    expect(s.modelStyle('latn').id, 'latn-school', reason: 'the letters the learner knows');
    final cyrl = s.modelStyle('cyrl').id;
    await s.voteStyle('latn-school', true);
    for (final t in ['latn-en', 'latn-fr', 'latn-es']) {
      expect(s.modelStyle(t).id, 'latn-school', reason: t);
    }
    expect(s.modelStyle('cyrl').id, cyrl);

    const q = QualityResult(features: {}, scores: {'size': .9, 'slant': .2}, beauty: .5, feedbackKeys: []);
    final a = Assessment(legible: true, scores: Stage0Scores.zero, feedbackKeys: const [], quality: q);
    await s.rateAttempt(null, a, true, styleId: s.modelStyle('latn-en').id);
    expect(s.ratingsByStyle.keys, ['latn-school']);
    expect(s.preferenceFor(s.modelStyle('latn-fr').id, null), same(s.preferenceFor(s.modelStyle('latn-en').id, null)));
    expect(s.preferenceModels.keys, ['latn-school']);
  });
}
