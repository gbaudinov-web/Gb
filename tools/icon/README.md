# Иконка приложения

Три карточки в цветах языков: A — английский, 中 — китайский, ع — арабский.

`icon.html` — исходник (SVG). Пересоздать картинки:

```bash
node tools/icon/icon.js tools/icon app/assets/icon   # нужен Playwright и интернет (шрифты Google Fonts)
cd app && dart run flutter_launcher_icons            # иконки Android, iPhone и веб
```

Для Apple Watch: перетащите `watch/AppIcon-1024.png` в AppIcon цели часов в Xcode.
