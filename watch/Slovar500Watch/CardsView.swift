import SwiftUI

/// Карточки на часах: одно крупное слово, тап — перевод и кнопка «Знаю»,
/// колёсико Digital Crown листает слова. Показываются невыученные слова;
/// отметки сразу уходят на iPhone.
struct CardsView: View {
    let lang: Lang

    @EnvironmentObject private var sync: WatchSync
    /// Невыученные слова на момент открытия: список не прыгает, пока учишь.
    @State private var words: [Word] = []
    @State private var index: Int = 0
    @State private var flipped = false
    @AppStorage private var savedWordId: Int

    init(lang: Lang) {
        self.lang = lang
        // Своё место для каждого языка, чтобы продолжать с того же слова.
        _savedWordId = AppStorage(wrappedValue: 0, "word_\(lang.rawValue)")
    }

    var body: some View {
        Group {
            if words.isEmpty {
                VStack(spacing: 6) {
                    Text("🎉").font(.largeTitle)
                    Text("Все слова выучены!")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                }
            } else {
                TabView(selection: $index) {
                    ForEach(words.indices, id: \.self) { i in
                        CardFace(
                            word: words[i],
                            lang: lang,
                            flipped: flipped && i == index,
                            known: sync.isKnown(lang, words[i].id),
                            onToggleKnown: {
                                let id = words[i].id
                                sync.setKnown(lang, id, !sync.isKnown(lang, id))
                            }
                        )
                        .tag(i)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.25)) { flipped.toggle() }
                        }
                    }
                }
                .tabViewStyle(.verticalPage)
            }
        }
        .navigationTitle(lang.short)
        .onAppear {
            words = WordStore.all.filter { !sync.isKnown(lang, $0.id) }
            index = words.firstIndex { $0.id >= savedWordId } ?? 0
        }
        .onChange(of: index) { _, newValue in
            flipped = false
            if words.indices.contains(newValue) { savedWordId = words[newValue].id }
        }
    }
}

private struct CardFace: View {
    let word: Word
    let lang: Lang
    let flipped: Bool
    let known: Bool
    let onToggleKnown: () -> Void

    var body: some View {
        let e = word.entry(lang)
        VStack(spacing: 4) {
            if flipped {
                Text(word.ru)
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                Text(e.w)
                    .font(.headline)
                    .foregroundStyle(lang.color)
                    .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
                Button(action: onToggleKnown) {
                    Text(known ? "Вернуть в повторение" : "Знаю ✓")
                        .font(.footnote.weight(.semibold))
                        .minimumScaleFactor(0.7)
                }
                .tint(known ? .gray : lang.color)
                .padding(.top, 4)
            } else {
                Text(e.w)
                    .font(.system(size: lang == .en ? 30 : 40, weight: .semibold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.4)
                    .multilineTextAlignment(.center)
                    .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
                Text(e.t)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(lang.color)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("«\(e.r)»")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("тап — перевод")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 2)
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                if known {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(lang.color)
                }
                Text("№\(word.id)")
                    .foregroundStyle(.tertiary)
            }
            .font(.system(size: 10).monospacedDigit())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 8)
    }
}
