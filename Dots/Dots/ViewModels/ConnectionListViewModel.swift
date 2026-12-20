//
//  ConnectionListViewModel.swift
//  Dots
//
//  인맥 목록: 이름 검색, 최근 검색어, 필터 적용, 선택 상태.
//

import CoreData
import SwiftUI

@MainActor
final class ConnectionListViewModel: ObservableObject {
    @Published var selection: NSManagedObjectID?
    @Published var searchText = ""
    @Published var isShowingFilter = false
    @Published var isClassifying = false
    /// 가져오기를 마치고 "강점 자동 분류"를 골랐을 때, 가져오기 시트가 닫힌 뒤에 분류 시트를 연다.
    var shouldClassifyAfterImport = false
    @Published var isFilterApplied = false
    @Published var personPendingDeletion: NetworkingPersonEntity?
    @Published private(set) var recentSearches: [String] = []

    private let defaults: UserDefaults
    private let recentSearchKey = "recentSearchName"
    static let recentSearchLimit = 5

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        recentSearches = defaults.stringArray(forKey: recentSearchKey) ?? []
    }

    func visiblePeople(_ people: [NetworkingPersonEntity], filter: SearchFilterViewModel) -> [NetworkingPersonEntity] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return people
            .filter { person in
                guard !keyword.isEmpty else { return true }
                return (person.name ?? "").localizedCaseInsensitiveContains(keyword)
            }
            .filter { person in
                guard isFilterApplied else { return true }
                return matches(person, filter: filter)
            }
            .sorted { ($0.name ?? "").localizedStandardCompare($1.name ?? "") == .orderedAscending }
    }

    func person(for id: NSManagedObjectID?, in people: [NetworkingPersonEntity]) -> NetworkingPersonEntity? {
        guard let id else { return nil }
        return people.first { $0.objectID == id }
    }

    func saveRecentSearch() {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return }
        recentSearches.removeAll { $0 == keyword }
        recentSearches.insert(keyword, at: 0)
        recentSearches = Array(recentSearches.prefix(Self.recentSearchLimit))
        defaults.set(recentSearches, forKey: recentSearchKey)
    }

    func confirmDeletion(in store: DotsStore) {
        guard let target = personPendingDeletion else { return }
        if selection == target.objectID { selection = nil }
        store.deleteConnection(person: target)
        personPendingDeletion = nil
    }

    private func matches(_ person: NetworkingPersonEntity, filter: SearchFilterViewModel) -> Bool {
        let job = filter.jobName
        let company = filter.companyName
        let strength = filter.strengthName
        let strengths = (person.strengthSet?.allObjects as? [StrengthEntity] ?? []).compactMap(\.strengthName)

        let jobOK = job.isEmpty || (person.job ?? "").localizedCaseInsensitiveContains(job)
        let companyOK = company.isEmpty || (person.company ?? "").localizedCaseInsensitiveContains(company)
        let strengthOK = strength.isEmpty || strengths.contains { $0.localizedCaseInsensitiveContains(strength) }
        return jobOK && companyOK && strengthOK
    }
}
