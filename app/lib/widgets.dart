import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'speech.dart';

/// Цвет выбранного языка с учётом тёмной темы.
Color accentOf(BuildContext context, Lang lang) =>
    Theme.of(context).brightness == Brightness.dark
    ? lang.darkColor
    : lang.color;

/// Шрифт для слова на нужном языке (системные шрифты с иероглифами и арабицей).
TextStyle wordStyle(Lang lang, double size) => TextStyle(
  fontSize: switch (lang) {
    Lang.zh => size,
    Lang.ar => size * 0.85,
    Lang.en => size * 0.72,
  },
  fontWeight: lang == Lang.en ? FontWeight.w800 : FontWeight.w600,
  height: lang == Lang.ar ? 1.5 : 1.2,
  fontFamilyFallback: const [
    'PingFang SC',
    'Noto Sans CJK SC',
    'Noto Sans SC',
    'Geeza Pro',
    'Noto Naskh Arabic',
  ],
);

class Chip2 extends StatelessWidget {
  const Chip2(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color ?? scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class SpeakButton extends StatelessWidget {
  const SpeakButton({super.key, required this.text, required this.lang});
  final String text;
  final Lang lang;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Озвучить',
    icon: Icon(Icons.volume_up_rounded, color: accentOf(context, lang)),
    onPressed: () => Speech.instance.say(text, lang),
  );
}

/// Карточка, которая переворачивается по нажатию.
class FlashCard extends StatefulWidget {
  const FlashCard({super.key, required this.word, required this.lang});
  final Word word;
  final Lang lang;

  @override
  State<FlashCard> createState() => _FlashCardState();
}

class _FlashCardState extends State<FlashCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void didUpdateWidget(FlashCard old) {
    super.didUpdateWidget(old);
    if (old.word.id != widget.word.id || old.lang != widget.lang) {
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _flip() => _c.value < 0.5 ? _c.forward() : _c.reverse();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Перевернуть карточку',
      child: GestureDetector(
        onTap: _flip,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final angle = Curves.easeInOut.transform(_c.value) * math.pi;
            final showBack = angle > math.pi / 2;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(angle),
              child: showBack
                  ? Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()..rotateY(math.pi),
                      child: _CardBack(word: widget.word, lang: widget.lang),
                    )
                  : _CardFront(word: widget.word, lang: widget.lang),
            );
          },
        ),
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: child,
    );
  }
}

class _CardFront extends StatelessWidget {
  const _CardFront({required this.word, required this.lang});
  final Word word;
  final Lang lang;

  @override
  Widget build(BuildContext context) {
    final e = word[lang];
    final accent = accentOf(context, lang);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return _CardShell(
      child: Stack(
        children: [
          Positioned(
            top: 12,
            left: 12,
            right: 52,
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Chip2('№${word.id}', color: accent),
                Chip2(word.partOfSpeech),
                Chip2(word.topic),
              ],
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: SpeakButton(text: e.word, lang: lang),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 36),
              // На маленьком экране содержимое уменьшается, а не обрезается.
              child: LayoutBuilder(
                builder: (context, box) => Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: box.maxWidth),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              e.word,
                              textDirection: lang.direction,
                              textAlign: TextAlign.center,
                              style: wordStyle(lang, 64),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            e.transcription,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(text: 'Читается: '),
                                TextSpan(
                                  text: e.reading,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 14, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Text(
              'Нажмите, чтобы увидеть перевод',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack({required this.word, required this.lang});
  final Word word;
  final Lang lang;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [WordDetails(word: word, lang: lang, compact: true)],
      ),
    );
  }
}

/// Перевод, пример, подсказка и это же слово на других языках.
class WordDetails extends StatelessWidget {
  const WordDetails({
    super.key,
    required this.word,
    required this.lang,
    this.compact = false,
  });
  final Word word;
  final Lang lang;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final e = word[lang];
    final accent = accentOf(context, lang);
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          word.ru,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${lang.nameRu} · ${word.partOfSpeech}',
          style: TextStyle(fontSize: 13, color: muted),
        ),
        const SizedBox(height: 12),
        if (e.example.isNotEmpty)
          _Block(
            title: 'Пример',
            trailing: SpeakButton(text: e.example, lang: lang),
            children: [
              Text(
                e.example,
                textDirection: lang.direction,
                style: wordStyle(lang, 22).copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: lang == Lang.ar ? 20 : 17,
                ),
              ),
              if (e.exampleTranscription.isNotEmpty)
                Text(
                  e.exampleTranscription,
                  style: TextStyle(
                    fontSize: 13,
                    color: accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              if (word.exampleRu.isNotEmpty)
                Text(
                  word.exampleRu,
                  style: TextStyle(fontSize: 13, color: muted),
                ),
            ],
          ),
        if (e.note.isNotEmpty)
          _Block(
            title: 'Важно знать',
            children: [
              Text(e.note, style: const TextStyle(fontSize: 14, height: 1.35)),
            ],
          ),
        _Block(
          title: 'В других языках',
          children: [
            for (final other in Lang.values.where((l) => l != lang))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            word[other].word,
                            textDirection: other.direction,
                            style: wordStyle(other, 22),
                          ),
                          Text(
                            word[other].transcription,
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      other.nameRu,
                      style: TextStyle(
                        fontSize: 12,
                        color: accentOf(context, other),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.children, this.trailing});
  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  ...children,
                ],
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
