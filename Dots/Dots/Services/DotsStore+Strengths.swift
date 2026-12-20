//
//  DotsStore+Strengths.swift
//  Dots
//
//  여러 인맥에 강점을 한꺼번에 붙인다. 기기 안 분류와 Siri 도구가 같이 쓴다.
//

import CoreData
import Foundation

struct StrengthAssignment {
    var connectionID: UUID
    var strengths: [String]
}

struct StrengthAssignmentSummary: Equatable {
    var updatedConnections = 0
    var addedStrengths = 0
}

extension DotsStore {
    static let maxStrengthsPerConnection = 6
    static let maxStrengthNameLength = 20

    /// 이름을 다듬는다. 비었거나 20자를 넘거나 중복이면 뺀다.
    static func cleanedStrengthNames(_ names: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for name in names {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.count <= maxStrengthNameLength,
                  seen.insert(trimmed.lowercased()).inserted else { continue }
            result.append(trimmed)
        }
        return result
    }

    /// 인맥마다 이미 있는 강점은 그대로 두고, 없는 것만 더한다(최대 6개). 저장은 한 번만 한다.
    @discardableResult
    func applyStrengthAssignments(_ assignments: [StrengthAssignment]) -> StrengthAssignmentSummary {
        var summary = StrengthAssignmentSummary()

        for assignment in assignments {
            guard let person = networkingPeople.first(where: { $0.peopleID == assignment.connectionID }) else { continue }

            let current = (person.strengthSet?.allObjects as? [StrengthEntity] ?? [])
            var have = Set(current.compactMap { $0.strengthName?.lowercased() })
            var toAdd: [StrengthEntity] = []

            for name in Self.cleanedStrengthNames(assignment.strengths) {
                guard current.count + toAdd.count < Self.maxStrengthsPerConnection,
                      !have.contains(name.lowercased()) else { continue }
                let entity = strength.first { $0.strengthName?.lowercased() == name.lowercased() }
                    ?? makeStrengthEntity(name: name)
                toAdd.append(entity)
                have.insert(name.lowercased())
            }

            guard !toAdd.isEmpty else { continue }
            person.addToStrengthSet(NSSet(array: toAdd))
            summary.updatedConnections += 1
            summary.addedStrengths += toAdd.count
        }

        if summary.updatedConnections > 0 {
            if !save() { return StrengthAssignmentSummary() }
        }
        return summary
    }

    /// 강점이 하나도 없는 인맥.
    var connectionsWithoutStrengths: [NetworkingPersonEntity] {
        networkingPeople.filter { ($0.strengthSet?.count ?? 0) == 0 }
    }

    /// 저장은 호출한 쪽이 한다. 새로 만든 강점은 목록에도 바로 반영해서 같은 이름을 두 번 만들지 않는다.
    private func makeStrengthEntity(name: String) -> StrengthEntity {
        let entity = StrengthEntity(context: manager.context)
        entity.strengthName = name
        entity.strengthColor = "red"
        strength.append(entity)
        return entity
    }
}
