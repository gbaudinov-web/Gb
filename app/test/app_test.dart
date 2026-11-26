import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:slovar500/main.dart';
import 'package:slovar500/models.dart';
import 'package:slovar500/progress.dart';

List<Word> readWords() {
  final raw = File('assets/words.json').readAsStringSync();
  return [
    for (final j in jsonDecode(raw) as List<dynamic>)
      Word.fromJson(j as Map<String, dynamic>),
  ];
}

void main() {
  test('в словаре 500 слов, у каждого все три языка', () {
    final words = readWords();
    expect(words.length, 500);
    expect({for (final w in words) w.id}.length, 500);
    for (final w in words) {
      for (final lang in Lang.values) {
        expect(w[lang].word, isNotEmpty, reason: 'слово ${w.ru} ($lang)');
        expect(w[lang].reading, isNotEmpty, reason: 'чтение ${w.ru} ($lang)');
      }
    }
  });

  test('поиск находит по-русски, по пиньиню без тонов и по арабице', () {
    final words = readWords();
    final hello = words.firstWhere((w) => w.ru == 'здравствуйте');
    expect(hello.matches('здрав'), isTrue);
    expect(hello.matches('ni hao'), isTrue);
    expect(hello.matches('hello'), isTrue);
    expect(words.firstWhere((w) => w.ru == 'вода').matches('maʼ'), isTrue);
  });

  testWidgets('карточка, переворот, «Знаю» и смена языка', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final words = readWords();
    final progress = await Progress.load();
    await tester.pumpWidget(SlovarApp(words: words, progress: progress));

    // Первая карточка — «здравствуйте» по-китайски.
    expect(find.text('你好'), findsOneWidget);
    expect(find.text('0 / 500 выучено'), findsOneWidget);

    // Переворачиваем — видим перевод.
    await tester.tap(find.text('你好'));
    await tester.pumpAndSettle();
    expect(find.text('здравствуйте'), findsOneWidget);

    // «Знаю» — счётчик растёт, показывается следующее слово.
    await tester.tap(find.text('Знаю ✓'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 500 выучено'), findsOneWidget);
    expect(find.text('嗨'), findsOneWidget);

    // Арабский: прогресс свой, карточка та же по смыслу (№1).
    await tester.tap(find.text('Арабский'));
    await tester.pumpAndSettle();
    expect(find.text('0 / 500 выучено'), findsOneWidget);
    expect(find.text('اَلسَّلَامُ عَلَيْكُمْ'), findsOneWidget);

    // Список слов и поиск.
    await tester.tap(find.text('Все слова').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'кошка');
    await tester.pumpAndSettle();
    expect(find.text('قِطَّة'), findsOneWidget);
  });
}
