//
//  ContactsService.swift
//  Dots
//
//  연락처 앱에서 한 사람의 정보를 읽는다. 사용자가 허용한 연락처만 읽을 수 있다.
//

import Contacts

struct ContactDetails {
    var id: String = ""
    var name: String
    var company: String
    var job: String
    var phone: String
    var email: String
}

struct ContactsService {
    private let store = CNContactStore()

    private static let keys: [CNKeyDescriptor] = [
        CNContactFormatter.descriptorForRequiredKeys(for: .fullName),
        CNContactOrganizationNameKey as CNKeyDescriptor,
        CNContactJobTitleKey as CNKeyDescriptor,
        CNContactPhoneNumbersKey as CNKeyDescriptor,
        CNContactEmailAddressesKey as CNKeyDescriptor
    ]

    /// identifier는 CNContact.identifier. 찾지 못하거나 권한이 없으면 nil.
    func details(forIdentifier identifier: String) -> ContactDetails? {
        guard let contact = try? store.unifiedContact(withIdentifier: identifier, keysToFetch: Self.keys) else {
            return nil
        }
        return Self.details(from: contact)
    }

    /// 여러 연락처를 한 번에 읽는다. 허용된 연락처만 돌아오고, 이름이 없는 연락처는 뺀다.
    func details(forIdentifiers identifiers: [String]) -> [ContactDetails] {
        guard !identifiers.isEmpty else { return [] }
        let predicate = CNContact.predicateForContacts(withIdentifiers: identifiers)
        let contacts = (try? store.unifiedContacts(matching: predicate, keysToFetch: Self.keys)) ?? []
        return contacts.map(Self.details(from:)).filter { !$0.name.isEmpty }
    }

    private static func details(from contact: CNContact) -> ContactDetails {
        ContactDetails(
            id: contact.identifier,
            name: CNContactFormatter.string(from: contact, style: .fullName) ?? "",
            company: contact.organizationName,
            job: contact.jobTitle,
            phone: contact.phoneNumbers.first?.value.stringValue ?? "",
            email: (contact.emailAddresses.first?.value as String?) ?? ""
        )
    }
}
