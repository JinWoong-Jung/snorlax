import Combine
import Foundation

struct QuestionHistoryEntry: Codable, Equatable, Identifiable {
    let id: UUID
    let date: Date
    let question: String
    let answer: AnswerCard
}

@MainActor
final class QuestionHistoryStore: ObservableObject {
    static let limit = 50
    private static let key = "jammanbo.questionHistory.v1"
    private let defaults: UserDefaults
    @Published private(set) var entries: [QuestionHistoryEntry]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([QuestionHistoryEntry].self, from: $0) } ?? []
        entries = Array(saved.prefix(Self.limit))
    }

    func append(question: String, answer: AnswerCard) {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !AnalysisService.normalizedQuestion(trimmed).isEmpty else { return }
        entries.insert(QuestionHistoryEntry(id: UUID(), date: .now, question: trimmed, answer: answer), at: 0)
        if entries.count > Self.limit { entries.removeLast() }
        persist()
    }

    func remove(ids: Set<UUID>) {
        entries.removeAll { ids.contains($0.id) }
        persist()
    }

    private func persist() {
        if entries.isEmpty {
            defaults.removeObject(forKey: Self.key)
        } else if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
