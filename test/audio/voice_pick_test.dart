import 'package:escriba/audio/audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ({String lang, bool local}) v(String lang, {bool local = true}) => (lang: lang, local: local);

  test('Android tags (ar_SA) and Mandarin codes (cmn) are understood', () {
    expect(pickVoice([v('en_US'), v('ar_SA')], ['ar-SA']), 1);
    expect(pickVoice([v('en-US'), v('cmn-CN')], ['zh-CN', 'zh']), 1);
    expect(pickVoice([v('iw_IL')], ['he-IL', 'he']), 0);
  });

  test('the region comes before an on-device voice, which comes before a streamed one', () {
    expect(pickVoice([v('zh-CN'), v('zh-TW', local: false)], ['zh-TW', 'zh-CN']), 1);
    expect(pickVoice([v('ar-SA', local: false), v('ar-SA')], ['ar-SA']), 1);
    expect(pickVoice([v('ar-EG')], ['ar-SA']), 0, reason: 'another region of the language');
  });

  test('no voice of the language: none, and a failed voice is not tried twice', () {
    expect(pickVoice([v('en-US'), v('fr-FR')], ['ar-SA', 'ar']), isNull);
    expect(pickVoice([v('ar-SA'), v('ar-EG')], ['ar-SA', 'ar-EG'], skip: {0}), 1);
    expect(pickVoice(const [], ['ar-SA']), isNull);
  });
}
