//
//  MyStrengthDetailViewModel.swift
//  Dots
//
//  강점 하나의 상세 화면: 같은 강점을 가진 인맥, 기록 정렬, 시트 상태.
//

import SwiftUI

@MainActor
final class MyStrengthDetailViewModel: ObservableObject {
    @Published var isChangingLevel = false
    @Published var isWritingNote = false
    @Published var noteBeingEdited: MyStrengthNoteEntity?

    func relatedPeople(for strength: MyStrengthEntity, in people: [NetworkingPersonEntity]) -> [NetworkingPersonEntity] {
        guard let name = strength.ownStrength?.strengthName else { return [] }
        return people.filter { person in
            let strengths = person.strengthSet?.allObjects as? [StrengthEntity] ?? []
            return strengths.contains { $0.strengthName == name }
        }
    }

    func sortedNotes(for strength: MyStrengthEntity) -> [MyStrengthNoteEntity] {
        let notes = strength.notes?.allObjects as? [MyStrengthNoteEntity] ?? []
        return notes.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
    }
}
