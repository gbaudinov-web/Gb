import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Выученные слова (отдельно для каждого языка) и выбранный язык.
class Progress extends ChangeNotifier {
  Progress._(this._prefs) {
    for (final lang in Lang.values) {
      final saved = _prefs.getStringList(_key(lang)) ?? const [];
      _known[lang] = {for (final s in saved) ?int.tryParse(s)};
    }
    final savedLang = _prefs.getString('lang');
    _lang = Lang.values.firstWhere(
      (l) => l.name == savedLang,
      orElse: () => Lang.zh,
    );
  }

  static Future<Progress> load() async =>
      Progress._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;
  final Map<Lang, Set<int>> _known = {};
  late Lang _lang;

  Lang get lang => _lang;

  set lang(Lang value) {
    if (value == _lang) return;
    _lang = value;
    _prefs.setString('lang', value.name);
    notifyListeners();
  }

  bool isKnown(Lang lang, int id) => _known[lang]!.contains(id);

  int knownCount(Lang lang) => _known[lang]!.length;

  void setKnown(Lang lang, int id, bool known) {
    final set = _known[lang]!;
    final changed = known ? set.add(id) : set.remove(id);
    if (!changed) return;
    _save(lang);
    notifyListeners();
  }

  /// Снова учить слова (например, одной темы).
  void forget(Lang lang, Iterable<int> ids) {
    _known[lang]!.removeAll(ids);
    _save(lang);
    notifyListeners();
  }

  String _key(Lang lang) => 'known_${lang.name}';

  void _save(Lang lang) =>
      _prefs.setStringList(_key(lang), [for (final id in _known[lang]!) '$id']);
}
