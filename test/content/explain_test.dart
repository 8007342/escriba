// Which language an explanation is shown in (design D4).
import 'package:escriba/content/content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mother = {'en': 'mother', 'fr': 'mère', 'ja': 'お母さん', 'zh-Hans': '妈妈', 'ar': 'أم'};

  test('the first understood language that has the text', () {
    expect(explain(mother, ['es', 'fr', 'en'])!.label, 'mère');
    expect(explain(mother, ['es', 'fr', 'en'])!.marked, isFalse);
  });

  test("a topic word's spelling serves as its meaning", () {
    expect(explain(mother, ['ja'], own: 'ar')!.label, 'お母さん');
  });

  test('either Chinese serves both', () {
    expect(explain(mother, ['zh-Hant'])!.label, '妈妈');
    expect(explain(mother, ['zh-Hant'], own: 'zh-Hans', needed: true)!.label, 'mother (en)');
  });

  test('needed text falls back to English and is marked', () {
    final e = explain(mother, ['ko'], needed: true)!;
    expect(e.label, 'mother (en)');
    expect(e.marked, isTrue);
    expect(e.lang, 'en');
  });

  test('other text is not shown', () {
    expect(explain(mother, ['ko']), isNull);
    expect(explain(const {'es': 'madre'}, ['ko'], needed: true), isNull);
  });

  test('a language does not explain itself', () {
    expect(explain(mother, ['en'], own: 'en', needed: true), isNull);
    expect(explain(mother, ['fr', 'en'], own: 'fr', needed: true)!.label, 'mother');
    expect(explain(mother, ['ko', 'en'], own: 'en', needed: true), isNull);
  });
}
