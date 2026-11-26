#!/usr/bin/env python3
"""Собирает data/src/*.txt в words.json для приложения на телефоне и на часах.

Формат исходников описан в data/README.md.
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "data", "src")
OUTS = [
    os.path.join(ROOT, "app", "assets", "words.json"),
    os.path.join(ROOT, "watch", "Slovar500Watch", "words.json"),
]
LANGS = ("zh", "ar", "en")
FIELDS = ("w", "t", "r", "ex", "et", "n")

HAN = re.compile(r"[一-鿿]")
ARABIC = re.compile(r"[؀-ۿ]")
LATIN = re.compile(r"[A-Za-z]")


def fail(msg):
    print("ОШИБКА:", msg, file=sys.stderr)
    sys.exit(1)


def parse():
    words, topic = [], None
    for path in sorted(glob.glob(os.path.join(SRC, "*.txt"))):
        name = os.path.basename(path)
        with open(path, encoding="utf-8") as f:
            for no, raw in enumerate(f, 1):
                line = raw.rstrip("\n")
                where = f"{name}:{no}"
                if not line.strip():
                    continue
                if line.startswith("# "):
                    topic = line[2:].strip()
                    continue
                if line.startswith("@"):
                    parts = line[1:].split("|")
                    if len(parts) != 3:
                        fail(f"{where}: строка карточки должна иметь 3 поля")
                    if topic is None:
                        fail(f"{where}: карточка до первой темы")
                    words.append({"ru": parts[0].strip(), "pos": parts[1].strip(),
                                  "topic": topic, "exr": parts[2].strip(), "_at": where})
                    continue
                lang = line[:2]
                if lang not in LANGS or line[2:3] != "|":
                    fail(f"{where}: непонятная строка: {line[:40]}")
                if not words:
                    fail(f"{where}: язык до первой карточки")
                parts = line[3:].split("|")
                if len(parts) != len(FIELDS):
                    fail(f"{where}: у строки {lang} должно быть {len(FIELDS)} полей, а не {len(parts)}")
                card = words[-1]
                if lang in card:
                    fail(f"{where}: язык {lang} повторяется в карточке «{card['ru']}»")
                card[lang] = {k: v.strip() for k, v in zip(FIELDS, parts)}
    return words


def check(words):
    seen = {}
    for c in words:
        at = c["_at"]
        for lang in LANGS:
            if lang not in c:
                fail(f"{at}: в карточке «{c['ru']}» нет языка {lang}")
            e = c[lang]
            for k in ("w", "t", "r"):
                if not e[k]:
                    fail(f"{at}: пустое поле {k} ({lang}) в «{c['ru']}»")
            if LATIN.search(e["r"]):
                fail(f"{at}: в чтении ({lang}) латиница вместо русских букв: {e['r']}")
        if not HAN.search(c["zh"]["w"]):
            fail(f"{at}: в китайском слове нет иероглифов: {c['zh']['w']}")
        if not ARABIC.search(c["ar"]["w"]):
            fail(f"{at}: в арабском слове нет арабских букв: {c['ar']['w']}")
        if not LATIN.search(c["en"]["w"]):
            fail(f"{at}: в английском слове нет латиницы: {c['en']['w']}")
        if c["ru"] in seen:
            fail(f"{at}: «{c['ru']}» уже есть в {seen[c['ru']]}")
        seen[c["ru"]] = at


def main():
    words = parse()
    check(words)
    out = []
    for i, c in enumerate(words, 1):
        c.pop("_at")
        item = {"id": i, "ru": c["ru"], "pos": c["pos"], "topic": c["topic"], "exr": c["exr"]}
        for lang in LANGS:
            item[lang] = {k: v for k, v in c[lang].items() if v}
        out.append(item)
    for path in OUTS:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            json.dump(out, f, ensure_ascii=False, indent=1)
            f.write("\n")
    topics = {}
    for w in out:
        topics[w["topic"]] = topics.get(w["topic"], 0) + 1
    print(f"Карточек: {len(out)}")
    for t, n in topics.items():
        print(f"  {t}: {n}")
    if "--strict" in sys.argv and len(out) != 500:
        fail(f"нужно ровно 500 карточек, сейчас {len(out)}")


if __name__ == "__main__":
    main()
