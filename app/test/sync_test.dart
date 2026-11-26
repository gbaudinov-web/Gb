import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:slovar500/models.dart';
import 'package:slovar500/progress.dart';
import 'package:slovar500/watch_sync.dart';

String state(Map<String, Map<String, List<int>>> marks) =>
    jsonEncode({'v': 1, 'marks': marks});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Progress.merge', () {
    late int now;
    late Progress p;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      now = 1000;
      p = await Progress.load(clock: () => now);
    });

    test('слова, выученные на часах, появляются на телефоне', () {
      final changed = p.merge(
        state({
          'zh': {
            '5': [1, 2000],
          },
          'ar': {
            '7': [1, 2000],
          },
        }),
      );
      expect(changed, isTrue);
      expect(p.isKnown(Lang.zh, 5), isTrue);
      expect(p.isKnown(Lang.ar, 7), isTrue);
      expect(p.isKnown(Lang.en, 5), isFalse);
    });

    test('побеждает более позднее изменение', () {
      now = 3000;
      p.setKnown(Lang.zh, 5, true); // на телефоне в 3000
      // Часы прислали более старое «не выучено» — игнорируем.
      expect(
        p.merge(
          state({
            'zh': {
              '5': [0, 2000],
            },
          }),
        ),
        isFalse,
      );
      expect(p.isKnown(Lang.zh, 5), isTrue);
      // Более новое «вернуть в повторение» с часов — применяем.
      expect(
        p.merge(
          state({
            'zh': {
              '5': [0, 4000],
            },
          }),
        ),
        isTrue,
      );
      expect(p.isKnown(Lang.zh, 5), isFalse);
    });

    test('испорченные данные не ломают прогресс', () {
      p.setKnown(Lang.en, 1, true);
      expect(p.merge('не json'), isFalse);
      expect(p.merge('{"marks":{"en":{"x":[1]}}}'), isFalse);
      expect(p.isKnown(Lang.en, 1), isTrue);
    });

    test('состояние сохраняется и читается снова', () async {
      p.setKnown(Lang.ar, 42, true);
      final again = await Progress.load();
      expect(again.isKnown(Lang.ar, 42), isTrue);
      expect(again.knownCount(Lang.ar), 1);
    });

    test('старый формат (списки known_*) переносится', () async {
      SharedPreferences.setMockInitialValues({
        'known_zh': ['1', '2'],
      });
      final old = await Progress.load();
      expect(old.knownCount(Lang.zh), 2);
    });
  });

  group('WatchSync', () {
    const channel = MethodChannel('slovar500/watch');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('забирает отложенное с часов и отправляет изменения', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await Progress.load(clock: () => 5000);
      final pushed = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'pull') {
          return state({
            'en': {
              '3': [1, 100],
            },
          });
        }
        if (call.method == 'push') pushed.add(call.arguments as String);
        return null;
      });

      final sync = WatchSync(p);
      await sync.start();
      expect(p.isKnown(Lang.en, 3), isTrue);
      expect(pushed, hasLength(1));

      p.setKnown(Lang.zh, 9, true);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(pushed, hasLength(2));
      expect(jsonDecode(pushed.last)['marks']['zh']['9'], [1, 5000]);
      sync.dispose();
    });

    test('сообщение «fromWatch» сразу обновляет прогресс', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await Progress.load();
      messenger.setMockMethodCallHandler(channel, (call) async => null);
      final sync = WatchSync(p);
      await sync.start();

      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(
          MethodCall(
            'fromWatch',
            state({
              'ar': {
                '10': [1, 99],
              },
            }),
          ),
        ),
        (_) {},
      );
      expect(p.isKnown(Lang.ar, 10), isTrue);
      sync.dispose();
    });

    test('без часов (Android, браузер) ничего не ломается', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await Progress.load();
      final sync = WatchSync(p); // обработчика канала нет
      await sync.start();
      p.setKnown(Lang.zh, 1, true);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(p.isKnown(Lang.zh, 1), isTrue);
      sync.dispose();
    });
  });
}
