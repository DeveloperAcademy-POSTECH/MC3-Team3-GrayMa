//
//  AddConnectionViewModel.swift
//  Dots
//
//  인맥 추가와 편집에 같이 쓰는 입력 상태, 검사, 저장.
//

import SwiftUI

@MainActor
final class AddConnectionViewModel: ObservableObject {
    enum Mode {
        case add
        case edit(NetworkingPersonEntity)
    }

    @Published var profileImageIndex = 1
    @Published var name = ""
    @Published var company = ""
    @Published var job = ""
    @Published var phone = ""
    @Published var email = ""
    @Published var link = ""
    @Published var strengths: [String] = []
    @Published var isPickingStrengths = false
    /// 저장을 한 번 시도한 뒤부터 오류 문구를 보여준다.
    @Published var showsErrors = false

    let mode: Mode

    static let maxStrengths = 6
    static let maxNameLength = 30
    static let profileImageRange = 1...5

    init(mode: Mode = .add, contactID: String? = nil, contacts: ContactsService = ContactsService()) {
        self.mode = mode

        switch mode {
        case .add:
            if let contactID, let details = contacts.details(forIdentifier: contactID) {
                name = details.name
                company = details.company
                job = details.job
                phone = details.phone
                email = details.email
            }
        case .edit(let person):
            profileImageIndex = Self.profileImageRange.contains(Int(person.profileImageIndex)) ? Int(person.profileImageIndex) : 1
            name = person.name ?? ""
            company = person.company ?? ""
            job = person.job ?? ""
            phone = person.contanctNum ?? ""
            email = person.email ?? ""
            link = person.linkedIn ?? ""
            strengths = (person.strengthSet?.allObjects as? [StrengthEntity] ?? []).compactMap(\.strengthName).sorted()
        }
    }

    var title: LocalizedStringKey {
        switch mode {
        case .add: return "새 인맥"
        case .edit: return "인맥 편집"
        }
    }

    // MARK: - 검사 (nil이면 통과)

    var nameError: LocalizedStringKey? {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return "이름을 입력해 주세요." }
        if trimmed.count > Self.maxNameLength { return "이름은 \(Self.maxNameLength)자 이하로 입력해 주세요." }
        return nil
    }

    var jobError: LocalizedStringKey? {
        job.trimmingCharacters(in: .whitespaces).isEmpty ? "직무를 입력해 주세요." : nil
    }

    var phoneError: LocalizedStringKey? {
        guard !phone.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        return PhoneNumber.isValid(phone) ? nil : "전화번호를 다시 확인해 주세요."
    }

    var emailError: LocalizedStringKey? {
        let trimmed = email.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        let pattern = #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#
        return trimmed.range(of: pattern, options: .regularExpression) == nil ? "이메일 주소를 다시 확인해 주세요." : nil
    }

    var linkError: LocalizedStringKey? {
        let trimmed = link.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        let candidate = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let url = URL(string: candidate), let host = url.host, host.contains(".") else {
            return "링크 주소를 다시 확인해 주세요."
        }
        return nil
    }

    var strengthError: LocalizedStringKey? {
        if strengths.isEmpty { return "강점을 하나 이상 선택해 주세요." }
        if strengths.count > Self.maxStrengths { return "강점은 6개까지 저장할 수 있어요." }
        return nil
    }

    var canSave: Bool {
        [nameError, jobError, phoneError, emailError, linkError, strengthError].allSatisfy { $0 == nil }
    }

    // MARK: - 자동 완성

    func companySuggestions(from people: [NetworkingPersonEntity]) -> [String] {
        suggestions(people.compactMap(\.company), matching: company)
    }

    func jobSuggestions(from people: [NetworkingPersonEntity]) -> [String] {
        suggestions(people.compactMap(\.job), matching: job)
    }

    private func suggestions(_ values: [String], matching input: String) -> [String] {
        let keyword = input.trimmingCharacters(in: .whitespaces)
        let unique = Set(values.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
        return unique
            .filter { $0 != keyword && (keyword.isEmpty || $0.localizedCaseInsensitiveContains(keyword)) }
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
            .prefix(8)
            .map { $0 }
    }

    func removeStrength(_ name: String) {
        strengths.removeAll { $0 == name }
    }

    func formatPhone() {
        phone = PhoneNumber.formatted(phone)
    }

    // MARK: - 저장

    /// 저장에 성공하면 true. 검사에 걸리면 오류 문구를 켜고 false.
    func save(in store: DotsStore) -> Bool {
        guard canSave else {
            showsErrors = true
            return false
        }

        // 아직 없는 강점 이름은 먼저 만들어 둔다.
        for strength in strengths where store.findStrengthFromName(strength) == nil {
            store.addStrength(name: strength)
        }

        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let formattedPhone = PhoneNumber.formatted(phone)

        switch mode {
        case .add:
            store.addNetworking(
                profileImgIdx: profileImageIndex,
                name: trimmedName,
                company: company.trimmingCharacters(in: .whitespaces),
                job: job.trimmingCharacters(in: .whitespaces),
                phoneNum: formattedPhone,
                email: email.trimmingCharacters(in: .whitespaces),
                snsUrl: link.trimmingCharacters(in: .whitespaces),
                strengthStringList: strengths
            )
        case .edit(let person):
            guard let id = person.peopleID else { return false }
            store.updateNetworking(
                id: id,
                profileImgIdx: profileImageIndex,
                name: trimmedName,
                company: company.trimmingCharacters(in: .whitespaces),
                job: job.trimmingCharacters(in: .whitespaces),
                phoneNum: formattedPhone,
                email: email.trimmingCharacters(in: .whitespaces),
                snsUrl: link.trimmingCharacters(in: .whitespaces),
                strengthList: strengths.compactMap { store.findStrengthFromName($0) }
            )
        }
        return true
    }
}
