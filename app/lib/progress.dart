import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Отметка о слове: выучено или нет и когда это поменяли.
/// Время нужно, чтобы при синхронизации с часами побеждало последнее изменение.
class Mark {
  const Mark(this.known, this.time);
  final bool known;

  /// Миллисекунды с 1970 года.
  final int time;
}

/// Выученные слова (отдельно для каждого языка) и выбранный язык.
class Progress extends ChangeNotifier {
  Progress._(this._prefs, {int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch) {
    for (final lang in Lang.values) {
      _marks[lang] = {};
    }
    final saved = _prefs.getString(_marksKey);
    if (saved != null) {
      _apply(saved, onlyNewer: false);
    } else {
      // Старый формат: просто списки выученных слов.
      for (final lang in Lang.values) {
        for (final s
            in _prefs.getStringList('known_${lang.name}') ?? const []) {
          final id = int.tryParse(s);
          if (id != null) _marks[lang]![id] = const Mark(true, 0);
        }
      }
    }
    final savedLang = _prefs.getString('lang');
    _lang = Lang.values.firstWhere(
      (l) => l.name == savedLang,
      orElse: () => Lang.zh,
    );
  }

  static Future<Progress> load({int Function()? clock}) async =>
      Progress._(await SharedPreferences.getInstance(), clock: clock);

  static const _marksKey = 'marks_v2';

  final SharedPreferences _prefs;
  final int Function() _clock;
  final Map<Lang, Map<int, Mark>> _marks = {};
  late Lang _lang;

  Lang get lang => _lang;

  set lang(Lang value) {
    if (value == _lang) return;
    _lang = value;
    _prefs.setString('lang', value.name);
    notifyListeners();
  }

  bool isKnown(Lang lang, int id) => _marks[lang]![id]?.known ?? false;

  int knownCount(Lang lang) =>
      _marks[lang]!.values.where((m) => m.known).length;

  void setKnown(Lang lang, int id, bool known) {
    if (isKnown(lang, id) == known) return;
    _marks[lang]![id] = Mark(known, _clock());
    _saveAndNotify();
  }

  /// Снова учить слова (например, одной темы).
  void forget(Lang lang, Iterable<int> ids) {
    final now = _clock();
    var changed = false;
    for (final id in ids) {
      if (isKnown(lang, id)) {
        _marks[lang]![id] = Mark(false, now);
        changed = true;
      }
    }
    if (changed) _saveAndNotify();
  }

  /// Всё состояние в JSON — так его понимают и часы.
  /// {"v":1,"marks":{"zh":{"12":[1,1732612345000]}}}: 1 — выучено, 0 — нет.
  String toJson() => jsonEncode({
    'v': 1,
    'marks': {
      for (final lang in Lang.values)
        lang.name: {
          for (final e in _marks[lang]!.entries)
            '${e.key}': [e.value.known ? 1 : 0, e.value.time],
        },
    },
  });

  /// Добавить изменения с часов. Для каждого слова побеждает более позднее.
  /// Возвращает true, если что-то поменялось.
  bool merge(String json) {
    final changed = _apply(json, onlyNewer: true);
    if (changed) _saveAndNotify();
    return changed;
  }

  bool _apply(String json, {required bool onlyNewer}) {
    Map<String, dynamic> marks;
    try {
      marks =
          (jsonDecode(json) as Map<String, dynamic>)['marks']
              as Map<String, dynamic>;
    } catch (_) {
      return false; // испорченные данные просто пропускаем
    }
    var changed = false;
    for (final lang in Lang.values) {
      final byId = marks[lang.name];
      if (byId is! Map<String, dynamic>) continue;
      for (final e in byId.entries) {
        final id = int.tryParse(e.key);
        final v = e.value;
        if (id == null || v is! List || v.length != 2) continue;
        final incoming = Mark(v[0] == 1, (v[1] as num).toInt());
        final current = _marks[lang]![id];
        if (onlyNewer && current != null && current.time >= incoming.time) {
          continue;
        }
        if (current?.known != incoming.known ||
            current?.time != incoming.time) {
          _marks[lang]![id] = incoming;
          changed = true;
        }
      }
    }
    return changed;
  }

  void _saveAndNotify() {
    _prefs.setString(_marksKey, toJson());
    notifyListeners();
  }
}
