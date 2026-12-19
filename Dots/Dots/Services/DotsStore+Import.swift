//
//  DotsStore+Import.swift
//  Dots
//
//  연락처에서 여러 명을 한꺼번에 인맥으로 저장한다. 이미 저장된 사람은 건너뛴다.
//

import CoreData
import Foundation

struct ConnectionImportSummary: Equatable {
    var imported = 0
    var skipped = 0
}

extension DotsStore {
    /// 가져온 사람은 강점 없이 저장하고, 나중에 인맥 상세에서 강점을 붙인다.
    /// 전화번호, 이메일, 이름+회사 중 하나라도 같은 사람이 이미 있으면 같은 사람으로 본다.
    @discardableResult
    func importConnections(_ contacts: [ContactDetails]) -> ConnectionImportSummary {
        var known = Set(networkingPeople.flatMap { identityKeys(name: $0.name, company: $0.company, phone: $0.contanctNum, email: $0.email) })
        var summary = ConnectionImportSummary()

        for contact in contacts {
            let keys = identityKeys(name: contact.name, company: contact.company, phone: contact.phone, email: contact.email)
            if !known.isDisjoint(with: keys) {
                summary.skipped += 1
                continue
            }
            known.formUnion(keys)

            let person = NetworkingPersonEntity(context: manager.context)
            person.peopleID = UUID()
            person.profileImageIndex = Int16(defaultProfileImage(for: contact.name))
            person.name = contact.name.trimmingCharacters(in: .whitespaces)
            person.company = contact.company.trimmingCharacters(in: .whitespaces)
            person.job = contact.job.trimmingCharacters(in: .whitespaces)
            person.contanctNum = PhoneNumber.formatted(contact.phone)
            person.email = contact.email.trimmingCharacters(in: .whitespaces)
            person.linkedIn = ""
            summary.imported += 1
        }

        if summary.imported > 0 {
            if !save() {
                // 저장에 실패하면 한 명도 저장되지 않은 것으로 돌려준다.
                return ConnectionImportSummary(imported: 0, skipped: summary.skipped)
            }
        }
        return summary
    }

    private func identityKeys(name: String?, company: String?, phone: String?, email: String?) -> [String] {
        var keys: [String] = []
        let digits = PhoneNumber.digits(of: phone ?? "")
        if digits.count >= 7 { keys.append("tel:" + digits) }
        let mail = (email ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        if !mail.isEmpty { keys.append("mail:" + mail) }
        let normalizedName = (name ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        if !normalizedName.isEmpty {
            keys.append("name:" + normalizedName + "|" + (company ?? "").trimmingCharacters(in: .whitespaces).lowercased())
        }
        return keys
    }

    /// 같은 이름은 늘 같은 기본 그림을 받도록 이름에서 1~5번을 고른다.
    private func defaultProfileImage(for name: String) -> Int {
        let sum = name.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return sum % 5 + 1
    }
}
