# Словарь 500 — Apple Watch

Приложение для часов на SwiftUI (watchOS 10 и новее). Слова те же 500, файл
`Slovar500Watch/words.json` собирается скриптом `tools/build_words.py`.

## Что на часах

- **Слово дня** — каждый день новое, сразу на трёх языках.
- **Карточки** по каждому языку: крупное слово, транскрипция и чтение русскими буквами.
  Тап показывает перевод. Колёсико Digital Crown листает слова.
  Часы запоминают, на каком слове вы остановились. Показываются только невыученные слова;
  на обороте карточки есть кнопка «Знаю ✓».
- **Синхронизация с iPhone**: слово, отмеченное выученным на часах, становится выученным
  на телефоне, и наоборот. Работает через WatchConnectivity и доходит, даже если телефон
  или часы были не рядом — при следующем подключении.
- **Усложнение на циферблат** (`WordOfDayWidget`) — слово дня прямо на циферблате.

## Как подключить к проекту (нужен Mac с Xcode)

1. Откройте `app/ios/Runner.xcworkspace` в Xcode.
2. **File → New → Target… → watchOS → App**. Название: `Slovar500Watch`,
   Interface: SwiftUI, «Watch App for Existing iOS App» → Runner.
3. Удалите файлы, которые Xcode создал в новой цели, и перетащите в неё
   `Slovar500Watch/*.swift` (их четыре, включая `WatchSync.swift`) и `Slovar500Watch/words.json`
   (галочка Target Membership → Slovar500Watch).
4. Для циферблата: **File → New → Target… → watchOS → Widget Extension**,
   название `WordOfDayWidget`. Замените созданный код файлом
   `WordOfDayWidget/WordOfDayWidget.swift` и добавьте в эту цель тоже
   `Words.swift` и `words.json`.
5. Иконка: перетащите `AppIcon-1024.png` в `Assets → AppIcon` цели часов.
6. Запустите схему `Slovar500Watch` на симуляторе часов или на своих часах.

После `flutter build ipa` часы попадут в App Store вместе с приложением для iPhone.

## Как устроена синхронизация

- Телефон: `app/lib/watch_sync.dart` ↔ канал `slovar500/watch` ↔ `app/ios/Runner/AppDelegate.swift`.
- Часы: `Slovar500Watch/WatchSync.swift`.
- Пересылается всё состояние: для каждого слова «выучено / нет» и время изменения.
  При слиянии побеждает более позднее изменение, поэтому можно учить и там, и там.
- На Android часов Apple нет — там синхронизация просто выключена.
