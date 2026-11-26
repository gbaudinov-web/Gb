import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

/// Языки, которые учим. Порядок совпадает с порядком в words.json.
enum Lang { zh, ar, en }

extension LangInfo on Lang {
  /// Как язык подписан на переключателе.
  String get native => switch (this) {
    Lang.zh => '中文',
    Lang.ar => 'عربي',
    Lang.en => 'EN',
  };

  String get nameRu => switch (this) {
    Lang.zh => 'Китайский',
    Lang.ar => 'Арабский',
    Lang.en => 'Английский',
  };

  /// Локаль для синтеза речи на телефоне.
  String get speechLocale => switch (this) {
    Lang.zh => 'zh-CN',
    Lang.ar => 'ar-SA',
    Lang.en => 'en-US',
  };

  Color get color => switch (this) {
    Lang.zh => const Color(0xFFC8322B),
    Lang.ar => const Color(0xFF0F7A64),
    Lang.en => const Color(0xFF2C5BD6),
  };

  Color get darkColor => switch (this) {
    Lang.zh => const Color(0xFFEF5A50),
    Lang.ar => const Color(0xFF2DB594),
    Lang.en => const Color(0xFF6B93FF),
  };

  TextDirection get direction =>
      this == Lang.ar ? TextDirection.rtl : TextDirection.ltr;
}

/// Слово на одном языке.
class Entry {
  const Entry({
    required this.word,
    required this.transcription,
    required this.reading,
    this.example = '',
    this.exampleTranscription = '',
    this.note = '',
  });

  /// Само слово: иероглифы, арабская вязь или английское слово.
  final String word;

  /// Пиньинь, транслитерация или транскрипция IPA.
  final String transcription;

  /// Как читать русскими буквами.
  final String reading;

  final String example;
  final String exampleTranscription;

  /// Короткая подсказка «Важно знать».
  final String note;

  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
    word: j['w'] as String,
    transcription: j['t'] as String,
    reading: j['r'] as String,
    example: (j['ex'] ?? '') as String,
    exampleTranscription: (j['et'] ?? '') as String,
    note: (j['n'] ?? '') as String,
  );
}

/// Одна карточка: одно понятие на трёх языках.
class Word {
  const Word({
    required this.id,
    required this.ru,
    required this.partOfSpeech,
    required this.topic,
    required this.exampleRu,
    required this.entries,
  });

  final int id;
  final String ru;
  final String partOfSpeech;
  final String topic;

  /// Перевод примера на русский (пример одинаковый во всех языках).
  final String exampleRu;
  final Map<Lang, Entry> entries;

  Entry operator [](Lang lang) => entries[lang]!;

  factory Word.fromJson(Map<String, dynamic> j) => Word(
    id: j['id'] as int,
    ru: j['ru'] as String,
    partOfSpeech: j['pos'] as String,
    topic: j['topic'] as String,
    exampleRu: (j['exr'] ?? '') as String,
    entries: {
      for (final lang in Lang.values)
        lang: Entry.fromJson(j[lang.name] as Map<String, dynamic>),
    },
  );

  /// Подходит ли слово под строку поиска (по-русски или на любом языке).
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (ru.toLowerCase().contains(q)) return true;
    for (final e in entries.values) {
      if (e.word.toLowerCase().contains(q) ||
          _plain(e.transcription).contains(_plain(q)) ||
          e.reading.toLowerCase().contains(q)) {
        return true;
      }
    }
    return false;
  }
}

/// Убирает тоны и диакритику, чтобы «nihao» находило «nǐ hǎo».
String _plain(String s) {
  const from = 'āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜüḥṣḍṭẓʻʼ\' ';
  const to = 'aaaaeeeeiiiioooouuuuuuuuuhsdtz';
  final buf = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    if (i < 0) {
      buf.write(ch);
    } else if (i < to.length) {
      buf.write(to[i]);
    }
  }
  return buf.toString();
}

Future<List<Word>> loadWords() async {
  final raw = await rootBundle.loadString('assets/words.json');
  final list = jsonDecode(raw) as List<dynamic>;
  return [for (final j in list) Word.fromJson(j as Map<String, dynamic>)];
}
