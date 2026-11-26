import SwiftUI
import WidgetKit

// Усложнение (complication) для циферблата: «слово дня».
// Добавьте этот файл в цель Widget Extension часов и подключите к ней
// Words.swift и words.json из папки Slovar500Watch.

struct WordOfDayEntry: TimelineEntry {
    let date: Date
    let word: Word?
}

struct WordOfDayProvider: TimelineProvider {
    func placeholder(in context: Context) -> WordOfDayEntry {
        WordOfDayEntry(date: .now, word: WordStore.all.first)
    }

    func getSnapshot(in context: Context, completion: @escaping (WordOfDayEntry) -> Void) {
        completion(WordOfDayEntry(date: .now, word: WordStore.wordOfDay()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WordOfDayEntry>) -> Void) {
        let now = Date.now
        let entry = WordOfDayEntry(date: now, word: WordStore.wordOfDay(now))
        // Новое слово — в полночь.
        let midnight = Calendar.current.startOfDay(for: now).addingTimeInterval(24 * 3600)
        completion(Timeline(entries: [entry], policy: .after(midnight)))
    }
}

struct WordOfDayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WordOfDayEntry

    var body: some View {
        if let word = entry.word {
            switch family {
            case .accessoryCircular:
                Text(word.zh.w)
                    .font(.title3.weight(.semibold))
                    .minimumScaleFactor(0.5)
            case .accessoryInline:
                Text("\(word.zh.w) \(word.en.w) — \(word.ru)")
            default:
                VStack(alignment: .leading, spacing: 1) {
                    Text("Слово дня").font(.caption2).foregroundStyle(.secondary)
                    Text(word.ru).font(.headline).lineLimit(1)
                    Text("\(word.zh.w) · \(word.en.w)").font(.caption).lineLimit(1)
                }
            }
        } else {
            Text("Словарь 500")
        }
    }
}

@main
struct WordOfDayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WordOfDay", provider: WordOfDayProvider()) { entry in
            WordOfDayWidgetView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Слово дня")
        .description("Каждый день новое слово на трёх языках.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}
