//
//  ConnectionDetailViewModel.swift
//  Dots
//
//  인맥 한 명의 상세 화면: 공통 강점, 기록 정렬, 연락 링크.
//

import SwiftUI

@MainActor
final class ConnectionDetailViewModel: ObservableObject {
    @Published var showsCommonOnly = false
    @Published var isEditing = false
    @Published var isWritingNote = false
    @Published var isPickingStrengths = false
    @Published var pickedStrengths: [String] = []
    @Published var noteBeingEdited: NetworkingNoteEntity?
    @Published var isAddingGrowthArea = false
    @Published var newGrowthArea = ""

    func strengths(of person: NetworkingPersonEntity) -> [String] {
        (person.strengthSet?.allObjects as? [StrengthEntity] ?? [])
            .compactMap(\.strengthName)
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    func commonStrengths(of person: NetworkingPersonEntity, mine: [MyStrengthEntity]) -> Set<String> {
        let myNames = Set(mine.compactMap { $0.ownStrength?.strengthName })
        return Set(strengths(of: person)).intersection(myNames)
    }

    func growthAreas(of person: NetworkingPersonEntity) -> [String] {
        person.growthAreaList
    }

    func canAddGrowthArea(to person: NetworkingPersonEntity) -> Bool {
        person.growthAreaList.count < DotsStore.maxGrowthAreasPerConnection
    }

    func beginAddingGrowthArea() {
        newGrowthArea = ""
        isAddingGrowthArea = true
    }

    func saveNewGrowthArea(for person: NetworkingPersonEntity, in store: DotsStore) {
        if store.addGrowthAreas([newGrowthArea], to: person) > 0 {
            store.save()
        }
        newGrowthArea = ""
    }

    func sortedNotes(of person: NetworkingPersonEntity) -> [NetworkingNoteEntity] {
        let notes = person.networkingNotes?.allObjects as? [NetworkingNoteEntity] ?? []
        return notes.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
    }

    func subtitle(of person: NetworkingPersonEntity) -> String {
        [person.company, person.job]
            .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    // MARK: - 연락 링크 (값이 없으면 nil이라 버튼이 꺼진다)

    func messageURL(for person: NetworkingPersonEntity) -> URL? {
        phoneDigits(person).flatMap { URL(string: "sms:\($0)") }
    }

    func callURL(for person: NetworkingPersonEntity) -> URL? {
        phoneDigits(person).flatMap { URL(string: "tel:\($0)") }
    }

    func mailURL(for person: NetworkingPersonEntity) -> URL? {
        guard let email = person.email?.trimmingCharacters(in: .whitespaces), !email.isEmpty else { return nil }
        return URL(string: "mailto:\(email)")
    }

    func linkURL(for person: NetworkingPersonEntity) -> URL? {
        guard let link = person.linkedIn?.trimmingCharacters(in: .whitespaces), !link.isEmpty else { return nil }
        let withScheme = link.contains("://") ? link : "https://" + link
        return URL(string: withScheme)
    }

    // MARK: - 강점 편집

    func beginPickingStrengths(for person: NetworkingPersonEntity) {
        pickedStrengths = strengths(of: person)
        isPickingStrengths = true
    }

    func savePickedStrengths(for person: NetworkingPersonEntity, in store: DotsStore) {
        for name in pickedStrengths where store.findStrengthFromName(name) == nil {
            store.addStrength(name: name)
        }
        let entities = pickedStrengths.compactMap { store.findStrengthFromName($0) }
        guard let id = person.peopleID else { return }
        store.updateNetworking(
            id: id,
            profileImgIdx: Int(person.profileImageIndex),
            name: person.name ?? "",
            company: person.company ?? "",
            job: person.job ?? "",
            phoneNum: person.contanctNum ?? "",
            email: person.email ?? "",
            snsUrl: person.linkedIn ?? "",
            strengthList: entities
        )
    }

    private func phoneDigits(_ person: NetworkingPersonEntity) -> String? {
        let digits = (person.contanctNum ?? "").filter { $0.isNumber || $0 == "+" }
        return digits.isEmpty ? nil : digits
    }
}
