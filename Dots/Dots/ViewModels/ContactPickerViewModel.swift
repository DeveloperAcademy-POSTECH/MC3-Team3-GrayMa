//
//  ContactPickerViewModel.swift
//  Dots
//
//  연락처 접근 권한(전체 / 일부 / 거부)을 구분해서 목록을 불러온다.
//

import Contacts
import SwiftUI

struct ContactSummary: Identifiable, Hashable {
    let id: String      // CNContact.identifier
    let name: String
}

@MainActor
final class ContactPickerViewModel: ObservableObject {
    enum Access {
        case unknown
        case full
        case limited    // 사용자가 일부 연락처만 허용한 상태 (iOS 18 이상)
        case denied
    }

    @Published private(set) var access: Access = .unknown
    @Published private(set) var contacts: [ContactSummary] = []
    @Published private(set) var isLoading = false
    @Published var searchText = ""
    @Published private(set) var selectedIDs: Set<String> = []
    @Published private(set) var isImporting = false
    @Published var importSummary: ConnectionImportSummary?

    private let store = CNContactStore()
    private let contactsService = ContactsService()

    var filteredContacts: [ContactSummary] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return contacts }
        return contacts.filter { $0.name.localizedCaseInsensitiveContains(keyword) }
    }

    // MARK: - 선택

    var selectedCount: Int { selectedIDs.count }

    /// 검색 중이면 보이는 사람만 기준으로 전체 선택 여부를 본다.
    var areAllVisibleSelected: Bool {
        let visible = filteredContacts
        return !visible.isEmpty && visible.allSatisfy { selectedIDs.contains($0.id) }
    }

    func isSelected(_ id: String) -> Bool { selectedIDs.contains(id) }

    func toggle(_ id: String) {
        if selectedIDs.contains(id) { selectedIDs.remove(id) } else { selectedIDs.insert(id) }
    }

    func toggleAllVisible() {
        let visibleIDs = Set(filteredContacts.map(\.id))
        if areAllVisibleSelected {
            selectedIDs.subtract(visibleIDs)
        } else {
            selectedIDs.formUnion(visibleIDs)
        }
    }

    /// 한 명만 골랐을 때 인맥 추가 화면으로 넘길 연락처 ID.
    var singleSelectedID: String? {
        selectedIDs.count == 1 ? selectedIDs.first : nil
    }

    /// 고른 사람(없으면 보이는 전체)을 한꺼번에 인맥으로 저장한다.
    func importSelected(into store: DotsStore) async {
        let ids = selectedIDs.isEmpty ? contacts.map(\.id) : Array(selectedIDs)
        guard !ids.isEmpty else { return }

        isImporting = true
        defer { isImporting = false }

        let service = contactsService
        let details = await Task.detached(priority: .userInitiated) {
            service.details(forIdentifiers: ids)
        }.value

        importSummary = store.importConnections(details)
        selectedIDs = []
    }

    /// 처음 열릴 때: 아직 정하지 않았으면 권한을 묻고, 그다음 목록을 불러온다.
    func start() async {
        if CNContactStore.authorizationStatus(for: .contacts) == .notDetermined {
            _ = try? await store.requestAccess(for: .contacts)
        }
        await reload()
    }

    /// 사용자가 허용 범위를 바꾼 뒤(ContactAccessButton, 선택 화면)에 다시 부른다.
    func reload() async {
        access = Self.currentAccess()
        guard access == .full || access == .limited else {
            contacts = []
            return
        }

        isLoading = true
        defer { isLoading = false }

        let loaded = await Task.detached(priority: .userInitiated) { () -> [ContactSummary] in
            // 이름 순서(한국어는 성+이름, 영어는 이름 성)를 기기 설정에 맞춰 만든다.
            let keys = [CNContactFormatter.descriptorForRequiredKeys(for: .fullName)]
            let request = CNContactFetchRequest(keysToFetch: keys)
            request.sortOrder = .userDefault

            var result: [ContactSummary] = []
            let store = CNContactStore()
            try? store.enumerateContacts(with: request) { contact, _ in
                let name = CNContactFormatter.string(from: contact, style: .fullName) ?? ""
                if !name.isEmpty {
                    result.append(ContactSummary(id: contact.identifier, name: name))
                }
            }
            return result
        }.value

        contacts = loaded
        selectedIDs.formIntersection(Set(loaded.map(\.id)))
    }

    private static func currentAccess() -> Access {
        let status = CNContactStore.authorizationStatus(for: .contacts)
        if #available(iOS 18.0, *), status == .limited {
            return .limited
        }
        switch status {
        case .authorized: return .full
        case .denied, .restricted: return .denied
        default: return .unknown
        }
    }
}
