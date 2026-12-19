//
//  AddStrengthViewModel.swift
//  Dots
//
//  내 강점 추가: 이름 고르기 → 레벨 고르기 → 저장.
//

import SwiftUI

@MainActor
final class AddStrengthViewModel: ObservableObject {
    @Published var name = "" {
        didSet {
            if name.count > Self.maxNameLength { name = String(name.prefix(Self.maxNameLength)) }
            isDuplicate = false
        }
    }
    @Published var level: StrengthLevel = .weakDot
    @Published var isChoosingLevel = false
    @Published private(set) var isDuplicate = false

    static let maxNameLength = 20

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var canProceed: Bool { !trimmedName.isEmpty }

    /// 이미 있는 강점 이름 중 입력과 맞는 것. 내 강점에 이미 있는 것은 뺀다.
    func suggestions(in store: DotsStore) -> [String] {
        let mine = Set(store.myStrength.compactMap { $0.ownStrength?.strengthName })
        let keyword = trimmedName
        return store.strength
            .compactMap(\.strengthName)
            .filter { !mine.contains($0) && $0 != keyword }
            .filter { keyword.isEmpty || $0.localizedCaseInsensitiveContains(keyword) }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    /// 다음 단계로 갈 수 있으면 true. 내 강점에 이미 있으면 중복으로 표시한다.
    func proceed(in store: DotsStore) -> Bool {
        guard canProceed else { return false }
        if store.findMyStrengthFromName(trimmedName) != nil {
            isDuplicate = true
            return false
        }
        isChoosingLevel = true
        return true
    }

    func save(in store: DotsStore) {
        guard store.addStrength(name: trimmedName) != .redunant else {
            isDuplicate = true
            return
        }
        let index = StrengthLevel.allCases.firstIndex(of: level) ?? 0
        store.addMyStrength(strengthLevel: Int16(index), strengthName: trimmedName)
    }
}
