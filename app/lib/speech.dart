import 'package:flutter_tts/flutter_tts.dart';

import 'models.dart';

/// Озвучка слов встроенным синтезом речи телефона.
class Speech {
  Speech._();
  static final Speech instance = Speech._();

  final FlutterTts _tts = FlutterTts();
  Lang? _current;

  Future<void> say(String text, Lang lang) async {
    try {
      if (_current != lang) {
        await _tts.setLanguage(lang.speechLocale);
        // Для новичка речь чуть медленнее обычной.
        await _tts.setSpeechRate(lang == Lang.en ? 0.45 : 0.4);
        _current = lang;
      }
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // На устройстве может не быть голоса для языка — тогда просто молчим.
    }
  }
}
