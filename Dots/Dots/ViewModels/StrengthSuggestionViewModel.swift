//
//  StrengthSuggestionViewModel.swift
//  Dots
//
//  내 기록에서 강점 후보를 찾고, 고른 것을 내 강점에 추가한다.
//

import SwiftUI

@available(iOS 26.0, *)
@MainActor
final class StrengthSuggestionViewModel: ObservableObject {
    enum Phase {
        case idle
        case loading
        case ready
        case failed(String)
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var insights: [StrengthSuggestion] = []
    @Published private(set) var addedNames: Set<String> = []

    func analyze(using model: DotsStore) async {
        phase = .loading
        insights = []
        addedNames = []

        let notes = model.myNotes.compactMap { note -> StrengthSuggestionService.NoteInput? in
            guard let content = note.content else { return nil }
            return .init(strength: note.relatedStrength?.ownStrength?.strengthName, text: content)
        }
        let existing = model.myStrength.compactMap { $0.ownStrength?.strengthName }

        do {
            insights = try await StrengthSuggestionService.analyze(notes: notes, existing: existing)
            phase = .ready
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    func add(_ insight: StrengthSuggestion, using model: DotsStore) {
        guard !addedNames.contains(insight.name) else { return }
        guard DotsIntentStore.addMyStrength(
            name: insight.name,
            level: StrengthSuggestionViewModel.option(for: insight.level),
            evidence: nil
        ) else { return }

        // DotsIntentStore가 만든 강점에, 찾은 근거를 기록으로 남긴다.
        model.getModel()
        if let mine = model.findMyStrengthFromName(insight.name) {
            model.addNote(date: Date(), content: String(localized: "[기록에서 찾음] \(insight.reason)", comment: "Saved note text. The placeholder is the reason the strength was found in the notes."), entity: mine)
        }
        addedNames.insert(insight.name)
    }

    private static func option(for level: Int) -> StrengthLevelOption {
        switch level {
        case 2: return .strong
        case 1: return .moderate
        default: return .weak
        }
    }
}
