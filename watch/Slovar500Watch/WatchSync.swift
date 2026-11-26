import Foundation
import WatchConnectivity

/// Отметка о слове: выучено или нет и когда это поменяли (мс с 1970 года).
struct Mark: Equatable {
    let known: Bool
    let time: Int64
}

/// Выученные слова на часах и их синхронизация с iPhone.
///
/// Формат тот же, что в приложении на телефоне (app/lib/progress.dart):
/// {"v":1,"marks":{"zh":{"12":[1,1732612345000]}}}. При слиянии для каждого
/// слова побеждает более позднее изменение — неважно, где его сделали.
@MainActor
final class WatchSync: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = WatchSync()

    nonisolated private static let stateKey = "state"
    private static let storageKey = "marks_v2"

    @Published private(set) var marks: [Lang: [Int: Mark]] = [:]

    override init() {
        super.init()
        if let saved = UserDefaults.standard.string(forKey: Self.storageKey) {
            marks = Self.decode(saved)
        }
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    // MARK: Выученные слова

    func isKnown(_ lang: Lang, _ id: Int) -> Bool { marks[lang]?[id]?.known ?? false }

    func knownCount(_ lang: Lang) -> Int { marks[lang]?.values.filter(\.known).count ?? 0 }

    func setKnown(_ lang: Lang, _ id: Int, _ known: Bool) {
        guard isKnown(lang, id) != known else { return }
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        marks[lang, default: [:]][id] = Mark(known: known, time: now)
        save()
        send()
    }

    // MARK: Синхронизация

    private func save() {
        UserDefaults.standard.set(Self.encode(marks), forKey: Self.storageKey)
    }

    private func send() {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated else { return }
        try? WCSession.default.updateApplicationContext([Self.stateKey: Self.encode(marks)])
    }

    /// Слить состояние с телефона. Если у часов есть что-то новее — отправить обратно.
    private func receive(_ json: String) {
        let incoming = Self.decode(json)
        var merged = marks
        for (lang, byId) in incoming {
            for (id, mark) in byId {
                if let current = merged[lang]?[id], current.time >= mark.time { continue }
                merged[lang, default: [:]][id] = mark
            }
        }
        if merged != marks {
            marks = merged
            save()
        }
        if merged != incoming { send() }
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        guard state == .activated else { return }
        let pending = session.receivedApplicationContext[Self.stateKey] as? String
        Task { @MainActor in
            if let pending { self.receive(pending) } else { self.send() }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        guard let json = context[Self.stateKey] as? String else { return }
        Task { @MainActor in self.receive(json) }
    }

    // MARK: JSON

    private static func encode(_ marks: [Lang: [Int: Mark]]) -> String {
        var byLang: [String: [String: [Int64]]] = [:]
        for (lang, byId) in marks {
            byLang[lang.rawValue] = Dictionary(uniqueKeysWithValues: byId.map {
                ("\($0.key)", [$0.value.known ? 1 : 0, $0.value.time])
            })
        }
        let object: [String: Any] = ["v": 1, "marks": byLang]
        guard let data = try? JSONSerialization.data(withJSONObject: object) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }

    private static func decode(_ json: String) -> [Lang: [Int: Mark]] {
        guard let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              let byLang = object["marks"] as? [String: Any]
        else { return [:] }
        var result: [Lang: [Int: Mark]] = [:]
        for lang in Lang.allCases {
            guard let byId = byLang[lang.rawValue] as? [String: Any] else { continue }
            for (key, value) in byId {
                guard let id = Int(key), let pair = value as? [NSNumber], pair.count == 2 else { continue }
                result[lang, default: [:]][id] = Mark(known: pair[0].intValue == 1, time: pair[1].int64Value)
            }
        }
        return result
    }
}
