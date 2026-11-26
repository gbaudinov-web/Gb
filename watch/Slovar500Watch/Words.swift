import Foundation
import SwiftUI

/// Языки словаря.
enum Lang: String, CaseIterable, Identifiable {
    case zh, ar, en

    var id: String { rawValue }

    /// Подпись на часах.
    var short: String {
        switch self {
        case .zh: return "中文"
        case .ar: return "عربي"
        case .en: return "EN"
        }
    }

    var nameRu: String {
        switch self {
        case .zh: return "Китайский"
        case .ar: return "Арабский"
        case .en: return "Английский"
        }
    }

    var color: Color {
        switch self {
        case .zh: return Color(red: 0.94, green: 0.35, blue: 0.31)
        case .ar: return Color(red: 0.18, green: 0.71, blue: 0.58)
        case .en: return Color(red: 0.42, green: 0.58, blue: 1.00)
        }
    }

    var isRTL: Bool { self == .ar }
}

/// Слово на одном языке.
struct Entry: Decodable {
    let w: String   // слово
    let t: String   // пиньинь / транслитерация / транскрипция
    let r: String   // чтение русскими буквами
    let ex: String? // пример
    let et: String? // транскрипция примера
    let n: String?  // подсказка «Важно знать»
}

/// Одна карточка: одно понятие на трёх языках.
struct Word: Decodable, Identifiable {
    let id: Int
    let ru: String
    let pos: String
    let topic: String
    let exr: String?
    let zh: Entry
    let ar: Entry
    let en: Entry

    func entry(_ lang: Lang) -> Entry {
        switch lang {
        case .zh: return zh
        case .ar: return ar
        case .en: return en
        }
    }
}

enum WordStore {
    /// Все 500 слов. Файл words.json генерирует tools/build_words.py.
    static let all: [Word] = {
        guard let url = Bundle.main.url(forResource: "words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let words = try? JSONDecoder().decode([Word].self, from: data)
        else { return [] }
        return words
    }()

    /// «Слово дня»: каждый день новое, одинаковое на часах и в виджете.
    static func wordOfDay(_ date: Date = .now) -> Word? {
        guard !all.isEmpty else { return nil }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        return all[day % all.count]
    }
}
