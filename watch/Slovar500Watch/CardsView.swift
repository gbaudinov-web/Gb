import SwiftUI

/// Карточки на часах: одно крупное слово, тап — перевод,
/// колёсико Digital Crown листает слова.
struct CardsView: View {
    let lang: Lang

    @State private var index: Int = 0
    @State private var flipped = false
    @AppStorage private var savedIndex: Int

    init(lang: Lang) {
        self.lang = lang
        // Своя позиция для каждого языка, чтобы продолжать с того же места.
        _savedIndex = AppStorage(wrappedValue: 0, "index_\(lang.rawValue)")
    }

    private var words: [Word] { WordStore.all }

    var body: some View {
        TabView(selection: $index) {
            ForEach(words.indices, id: \.self) { i in
                CardFace(word: words[i], lang: lang, flipped: flipped && i == index)
                    .tag(i)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.25)) { flipped.toggle() }
                    }
            }
        }
        .tabViewStyle(.verticalPage)
        .navigationTitle(lang.short)
        .onAppear { index = min(savedIndex, max(words.count - 1, 0)) }
        .onChange(of: index) { _, newValue in
            flipped = false
            savedIndex = newValue
        }
    }
}

private struct CardFace: View {
    let word: Word
    let lang: Lang
    let flipped: Bool

    var body: some View {
        let e = word.entry(lang)
        VStack(spacing: 4) {
            if flipped {
                Text(word.ru)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                Text(e.w)
                    .font(.headline)
                    .foregroundStyle(lang.color)
                    .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
                Text(word.pos)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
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
            Text("\(word.id) / \(WordStore.all.count)")
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 8)
        .accessibilityElement(children: .combine)
    }
}
