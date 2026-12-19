//
//  MyStrengthViewModel.swift
//  Dots
//
//  내 강점 목록 화면의 상태와 정렬 규칙.
//

import CoreData
import SwiftUI

@MainActor
final class MyStrengthViewModel: ObservableObject {
    @Published var selection: NSManagedObjectID?
    @Published var isAddingStrength = false
    @Published var isFindingStrengths = false
    @Published var strengthPendingDeletion: MyStrengthEntity?
    @Published private(set) var isBubblePulsing = false

    static let bubbleLimit = 3

    /// 최근에 기록을 남긴 강점이 위로 온다. 기록이 없는 강점은 아래로 간다.
    func sortedStrengths(_ strengths: [MyStrengthEntity]) -> [MyStrengthEntity] {
        strengths.sorted { latestNoteDate(of: $0) > latestNoteDate(of: $1) }
    }

    /// 버블에는 레벨이 높은 강점부터, 같은 레벨이면 기록이 많은 강점부터 최대 3개를 보여준다.
    func bubbleStrengths(_ strengths: [MyStrengthEntity]) -> [MyStrengthEntity] {
        let sorted = strengths.sorted { lhs, rhs in
            if lhs.strengthLevel != rhs.strengthLevel {
                return lhs.strengthLevel > rhs.strengthLevel
            }
            return (lhs.notes?.count ?? 0) > (rhs.notes?.count ?? 0)
        }
        return Array(sorted.prefix(Self.bubbleLimit))
    }

    func strength(for id: NSManagedObjectID?, in strengths: [MyStrengthEntity]) -> MyStrengthEntity? {
        guard let id else { return nil }
        return strengths.first { $0.objectID == id }
    }

    func pulseBubbles() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { isBubblePulsing = true }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 300_000_000)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { self.isBubblePulsing = false }
        }
    }

    func confirmDeletion(in store: DotsStore) {
        guard let target = strengthPendingDeletion else { return }
        if selection == target.objectID { selection = nil }
        store.deleteMyStrength(myStrength: target)
        strengthPendingDeletion = nil
    }

    private func latestNoteDate(of strength: MyStrengthEntity) -> Date {
        let notes = strength.notes?.allObjects as? [MyStrengthNoteEntity] ?? []
        return notes.compactMap(\.date).max() ?? .distantPast
    }
}
