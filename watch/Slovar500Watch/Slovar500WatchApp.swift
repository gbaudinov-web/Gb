import SwiftUI

@main
struct Slovar500WatchApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
        }
    }
}

/// Главный экран: слово дня и выбор языка.
struct HomeView: View {
    @AppStorage("lang") private var langRaw = Lang.zh.rawValue

    var body: some View {
        NavigationStack {
            List {
                if let word = WordStore.wordOfDay() {
                    Section("Слово дня") {
                        NavigationLink {
                            WordOfDayView(word: word)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(word.ru).font(.headline)
                                Text("\(word.zh.w) · \(word.ar.w) · \(word.en.w)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                Section("Карточки") {
                    ForEach(Lang.allCases) { lang in
                        NavigationLink {
                            CardsView(lang: lang)
                                .onAppear { langRaw = lang.rawValue }
                        } label: {
                            HStack {
                                Text(lang.short)
                                    .font(.title3.weight(.bold))
                                    .foregroundStyle(lang.color)
                                    .frame(width: 52, alignment: .leading)
                                Text(lang.nameRu)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Словарь 500")
        }
    }
}

/// Слово дня сразу на трёх языках.
struct WordOfDayView: View {
    let word: Word

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Text(word.ru)
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)
                ForEach(Lang.allCases) { lang in
                    let e = word.entry(lang)
                    VStack(spacing: 2) {
                        Text(e.w)
                            .font(.title3.weight(.semibold))
                            .environment(\.layoutDirection, lang.isRTL ? .rightToLeft : .leftToRight)
                        Text(e.t)
                            .font(.caption)
                            .foregroundStyle(lang.color)
                        Text("«\(e.r)»")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .navigationTitle("Слово дня")
    }
}
