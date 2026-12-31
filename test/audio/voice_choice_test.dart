import 'package:escriba/audio/speech_text.dart';
import 'package:escriba/audio/voice_choice.dart';
import 'package:flutter_test/flutter_test.dart';

BrowserVoice v(String name, String lang, {String uri = '', bool local = true, bool byDefault = false}) =>
    BrowserVoice(name: name, lang: lang, uri: uri, local: local, isDefault: byDefault);

void main() {
  const es = ['es-ES', 'es-MX', 'es'];

  test('the region first, then the best of its voices', () {
    final voices = [
      v('Paulina (Enhanced)', 'es-MX', uri: 'com.apple.voice.enhanced.es-MX.Paulina'),
      v('Eddy (Spanish (Spain))', 'es-ES', uri: 'com.apple.eloquence.es-ES.Eddy', byDefault: true),
      v('Mónica', 'es-ES', uri: 'com.apple.voice.compact.es-ES.Monica'),
      v('Marisol (Mejorada)', 'es-ES'),
    ];
    expect(chooseVoice(voices, es)!.name, 'Marisol (Mejorada)');
    expect(chooseVoice(voices.take(3).toList(), es)!.name, 'Mónica');
    expect(chooseVoice(voices.take(2).toList(), es)!.name, 'Paulina (Enhanced)', reason: 'a poor voice comes last');
    expect(chooseVoice([voices[1]], es)!.name, startsWith('Eddy'), reason: 'but before silence');
  });

  test('an online voice only when asked for, after every one on the device', () {
    final google = v('Google español', 'es-ES', local: false), natural = v('Microsoft Elvira Online (Natural)', 'es-ES', local: false);
    expect(chooseVoice([google], es), isNull);
    expect(chooseVoice([google, natural], es, online: true), natural);
    expect(chooseVoice([google, natural, v('Eddy', 'es-MX')], es, online: true)!.name, 'Eddy');
    expect(chooseVoice([v('Google 粤語', 'zh-HK', local: false)], ['zh-CN', 'zh'], online: true), isNull);
  });

  test('never a joke, a failed voice or another language', () {
    expect(chooseVoice([v('Zarvox', 'en-US'), v('Good News', 'en-US')], ['en-US']), isNull);
    expect(chooseVoice([v('Thomas', 'fr-FR')], ['en-US', 'fr-FR']), isNull);
    expect(chooseVoice([v('Sinji', 'zh-HK'), v('Sinji', 'zh_HK')], ['zh-CN', 'zh']), isNull, reason: 'Cantonese');
    expect(chooseVoice([v('Mei-Jia', 'zh-TW')], ['zh-CN', 'zh'])!.name, 'Mei-Jia');
    final a = v('a', 'es-ES');
    expect(chooseVoice([a], es, skip: {a.id}), isNull);
  });

  group('cutting', () {
    List<String> words(String t) => [for (final w in wordsOf(t)) t.substring(w.start, w.end)];

    test('words, without what is around them', () {
      expect(words('¿Qué tal, «amigo»? L\'été…'), ['Qué', 'tal', 'amigo', "L'été"]);
      expect(words('ذَهَبَ الوَلَدُ.'), ['ذَهَبَ', 'الوَلَدُ']);
    });

    test('text without spaces', () {
      expect(words('私は猫が好きです。'), ['私は', '猫が', '好きです']);
      expect(words('コーヒーを飲む。'), ['コーヒー', 'を', '飲む']);
      expect(words('我喜欢喝茶。').join(), '我喜欢喝茶');
    });

    test('parts end at sentences, then clauses, then words, and lose nothing', () {
      List<String> parts(String t, int max) => [for (final p in partsOf(t, max: max)) t.substring(p.start, p.end)];
      expect(parts('Uno dos. Tres cuatro.', 12), ['Uno dos.', 'Tres cuatro.'.substring(0, 12)]);
      expect(parts('Sr. Pérez vino hoy', 100), ['Sr. Pérez vino hoy']);
      expect(parts('uno, dos tres', 9), ['uno,', 'dos tres']);
      expect(parts('一二三四五六。七八九。', 7), ['一二三四五六。', '七八九。']);
      expect(parts('abcdefghij', 4).join(), 'abcdefghij');
    });
  });
}
