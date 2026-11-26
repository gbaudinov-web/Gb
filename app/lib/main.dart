import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'progress.dart';
import 'watch_sync.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([loadWords(), Progress.load()]);
  // Выученные слова синхронизируются с Apple Watch (только на iPhone).
  WatchSync(results[1] as Progress).start();
  runApp(
    SlovarApp(
      words: results[0] as List<Word>,
      progress: results[1] as Progress,
    ),
  );
}

class SlovarApp extends StatelessWidget {
  const SlovarApp({super.key, required this.words, required this.progress});
  final List<Word> words;
  final Progress progress;

  ThemeData _theme(Lang lang, Brightness b) => ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: ColorScheme.fromSeed(
      seedColor: lang.color,
      brightness: b,
      primary: b == Brightness.dark ? lang.darkColor : lang.color,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: progress,
      builder: (context, _) => MaterialApp(
        title: 'Словарь 500',
        debugShowCheckedModeBanner: false,
        theme: _theme(progress.lang, Brightness.light),
        darkTheme: _theme(progress.lang, Brightness.dark),
        home: HomeScreen(words: words, progress: progress),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.words, required this.progress});
  final List<Word> words;
  final Progress progress;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final p = widget.progress;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              progress: p,
              total: widget.words.length,
              title: _tab == 0 ? 'Карточки' : 'Все слова',
            ),
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  CardsView(words: widget.words, progress: p),
                  WordListView(words: widget.words, progress: p),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.style_outlined),
            selectedIcon: Icon(Icons.style),
            label: 'Карточки',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Все слова',
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.progress,
    required this.total,
    required this.title,
  });
  final Progress progress;
  final int total;
  final String title;

  @override
  Widget build(BuildContext context) {
    final lang = progress.lang;
    final known = progress.knownCount(lang);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'О словаре',
                icon: const Icon(Icons.info_outline),
                onPressed: () => _showAbout(context),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<Lang>(
              showSelectedIcon: false,
              segments: [
                for (final l in Lang.values)
                  ButtonSegment(
                    value: l,
                    label: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.native,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(l.nameRu, style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
              ],
              selected: {lang},
              onSelectionChanged: (s) => progress.lang = s.first,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Text(
                  '$known / $total выучено',
                  style: TextStyle(
                    fontSize: 12,
                    color: muted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : known / total,
                      minHeight: 6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Словарь 500'),
        content: const SingleChildScrollView(
          child: Text(
            '500 самых нужных слов для разговора. Во всех трёх языках одни и те же '
            'слова в одном порядке, поэтому карточку можно сравнить на китайском, '
            'арабском и английском.\n\n'
            'Китайский — с пиньинем (тоны отмечены над гласными). '
            'Арабский — литературный (фусха), с огласовками. Глаголы даны в форме '
            '«я …» настоящего времени, например أَذْهَبُ — «я иду». '
            'Английский — с американским произношением.\n\n'
            'Чтение русскими буквами — подсказка. Точное произношение слушайте '
            'кнопкой 🔊.\n\n'
            '500 слов дают базовый уровень (примерно A1–A2): можно знакомиться, '
            'покупать, спрашивать дорогу и объяснять простые вещи.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }
}

/// Учебные карточки: показываем невыученные слова выбранной темы по порядку.
class CardsView extends StatefulWidget {
  const CardsView({super.key, required this.words, required this.progress});
  final List<Word> words;
  final Progress progress;

  @override
  State<CardsView> createState() => _CardsViewState();
}

class _CardsViewState extends State<CardsView> {
  String? _topic; // null — все темы
  int _pos = 0;

  List<String> get _topics {
    final seen = <String>[];
    for (final w in widget.words) {
      if (!seen.contains(w.topic)) seen.add(w.topic);
    }
    return seen;
  }

  List<Word> _queue(Lang lang) => [
    for (final w in widget.words)
      if ((_topic == null || w.topic == _topic) &&
          !widget.progress.isKnown(lang, w.id))
        w,
  ];

  @override
  Widget build(BuildContext context) {
    final p = widget.progress;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final lang = p.lang;
        final queue = _queue(lang);
        if (_pos >= queue.length) _pos = 0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TopicPicker(
                topics: _topics,
                value: _topic,
                onChanged: (t) => setState(() {
                  _topic = t;
                  _pos = 0;
                }),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: queue.isEmpty
                    ? _AllDone(
                        topic: _topic,
                        onRestart: () => p.forget(lang, [
                          for (final w in widget.words)
                            if (_topic == null || w.topic == _topic) w.id,
                        ]),
                      )
                    : FlashCard(word: queue[_pos], lang: lang),
              ),
              if (queue.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Осталось выучить: ${queue.length}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () =>
                            setState(() => _pos = (_pos + 1) % queue.length),
                        child: const Text('Повторить'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () => p.setKnown(lang, queue[_pos].id, true),
                        child: const Text('Знаю ✓'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TopicPicker extends StatelessWidget {
  const _TopicPicker({
    required this.topics,
    required this.value,
    required this.onChanged,
  });
  final List<String> topics;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final t in [null, ...topics])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(t ?? 'Все темы'),
                selected: value == t,
                onSelected: (_) => onChanged(t),
              ),
            ),
        ],
      ),
    );
  }
}

class _AllDone extends StatelessWidget {
  const _AllDone({required this.topic, required this.onRestart});
  final String? topic;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 48)),
          Text(
            topic == null ? 'Все слова выучены!' : 'Тема «$topic» выучена!',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          FilledButton.tonal(
            onPressed: onRestart,
            child: const Text('Повторить заново'),
          ),
        ],
      ),
    );
  }
}

/// Список всех слов с поиском, по темам.
class WordListView extends StatefulWidget {
  const WordListView({super.key, required this.words, required this.progress});
  final List<Word> words;
  final Progress progress;

  @override
  State<WordListView> createState() => _WordListViewState();
}

class _WordListViewState extends State<WordListView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.progress;
    return ListenableBuilder(
      listenable: Listenable.merge([p, _search]),
      builder: (context, _) {
        final lang = p.lang;
        final found = [
          for (final w in widget.words)
            if (w.matches(_search.text)) w,
        ];
        final rows = <Widget>[];
        String? topic;
        for (final w in found) {
          if (w.topic != topic) {
            topic = w.topic;
            rows.add(_TopicHeader(topic));
          }
          rows.add(
            _WordRow(
              word: w,
              lang: lang,
              known: p.isKnown(lang, w.id),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => WordScreen(
                    words: found,
                    index: found.indexOf(w),
                    progress: p,
                  ),
                ),
              ),
            ),
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Поиск: по-русски, на языке или транскрипцией',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Очистить',
                          icon: const Icon(Icons.close),
                          onPressed: _search.clear,
                        ),
                ),
              ),
            ),
            Expanded(
              child: found.isEmpty
                  ? const Center(child: Text('Ничего не нашлось'))
                  : ListView(children: rows),
            ),
          ],
        );
      },
    );
  }
}

class _TopicHeader extends StatelessWidget {
  const _TopicHeader(this.topic);
  final String topic;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
    child: Text(
      topic.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        letterSpacing: 0.8,
        fontWeight: FontWeight.w800,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _WordRow extends StatelessWidget {
  const _WordRow({
    required this.word,
    required this.lang,
    required this.known,
    required this.onTap,
  });
  final Word word;
  final Lang lang;
  final bool known;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final e = word[lang];
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                '${word.id}',
                style: TextStyle(
                  fontSize: 11,
                  color: muted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.word,
                    textDirection: lang.direction,
                    style: wordStyle(lang, 22),
                  ),
                  Text(
                    '${e.transcription} · ${e.reading}',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                word.ru,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 14),
              ),
            ),
            if (known)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Icon(
                  Icons.check_circle,
                  size: 16,
                  color: accentOf(context, lang),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Полная страница слова: можно листать соседние слова.
class WordScreen extends StatefulWidget {
  const WordScreen({
    super.key,
    required this.words,
    required this.index,
    required this.progress,
  });
  final List<Word> words;
  final int index;
  final Progress progress;

  @override
  State<WordScreen> createState() => _WordScreenState();
}

class _WordScreenState extends State<WordScreen> {
  late final PageController _pages = PageController(initialPage: widget.index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.progress;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final lang = p.lang;
        return Scaffold(
          appBar: AppBar(title: Text(lang.nameRu)),
          body: PageView.builder(
            controller: _pages,
            itemCount: widget.words.length,
            itemBuilder: (context, i) {
              final w = widget.words[i];
              final e = w[lang];
              final known = p.isKnown(lang, w.id);
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          e.word,
                          textDirection: lang.direction,
                          style: wordStyle(lang, 56),
                        ),
                      ),
                      SpeakButton(text: e.word, lang: lang),
                    ],
                  ),
                  Text(
                    e.transcription,
                    style: TextStyle(
                      fontSize: 18,
                      color: accentOf(context, lang),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Читается: ${e.reading}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  WordDetails(word: w, lang: lang),
                  const SizedBox(height: 8),
                  known
                      ? OutlinedButton.icon(
                          onPressed: () => p.setKnown(lang, w.id, false),
                          icon: const Icon(Icons.replay),
                          label: const Text('Вернуть в повторение'),
                        )
                      : FilledButton.icon(
                          onPressed: () => p.setKnown(lang, w.id, true),
                          icon: const Icon(Icons.check),
                          label: const Text('Отметить как выученное'),
                        ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
