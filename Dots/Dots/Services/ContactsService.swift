//
//  ContactsService.swift
//  Dots
//
//  연락처 앱에서 한 사람의 정보를 읽는다. 사용자가 허용한 연락처만 읽을 수 있다.
//

import Contacts

struct ContactDetails {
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
        return ContactDetails(
            name: CNContactFormatter.string(from: contact, style: .fullName) ?? "",
            company: contact.organizationName,
            job: contact.jobTitle,
            phone: contact.phoneNumbers.first?.value.stringValue ?? "",
            email: (contact.emailAddresses.first?.value as String?) ?? ""
        )
    }
}
