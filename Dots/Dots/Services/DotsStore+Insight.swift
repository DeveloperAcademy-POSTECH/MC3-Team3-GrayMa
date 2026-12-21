//
//  DotsStore+Insight.swift
//  Dots
//
//  인맥 한 명의 강점과 보완할 점을 함께 정리해 저장한다. Siri 도구가 쓴다.
//  메일이나 메시지 원문은 받지 않고, 짧은 이름과 근거 한두 문장만 저장한다.
//

import CoreData
import Foundation

struct ConnectionInsight {
    var connectionID: UUID
    var strengths: [String]
    var growthAreas: [String]
    var evidence: String?
}

struct ConnectionInsightSummary: Equatable {
    var addedStrengths = 0
    var addedGrowthAreas = 0
    var didFindConnection = true

    var isEmpty: Bool { addedStrengths == 0 && addedGrowthAreas == 0 }
}

extension NetworkingPersonEntity {
    /// 보완할 점 목록. 한 줄에 하나씩 저장한다.
    var growthAreaList: [String] {
        (growthAreas ?? "")
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }
}

extension DotsStore {
    static let maxGrowthAreasPerConnection = 4
    static let maxGrowthAreaLength = 30

    /// 이름을 다듬는다. 비었거나 길이를 넘거나 중복이면 뺀다. 줄바꿈은 공백으로 바꾼다.
    static func cleanedGrowthAreas(_ names: [String]) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for name in names {
            let trimmed = name
                .components(separatedBy: .newlines)
                .joined(separator: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.count <= maxGrowthAreaLength,
                  seen.insert(trimmed.lowercased()).inserted else { continue }
            result.append(trimmed)
        }
        return result
    }

    /// 새 보완할 점을 더한다. 이미 있는 것은 그대로 두고, 최대 개수까지만 채운다. 저장은 호출한 쪽이 한다.
    @discardableResult
    func addGrowthAreas(_ names: [String], to person: NetworkingPersonEntity) -> Int {
        var list = person.growthAreaList
        var have = Set(list.map { $0.lowercased() })
        var added = 0
        for name in Self.cleanedGrowthAreas(names) {
            guard list.count < Self.maxGrowthAreasPerConnection, !have.contains(name.lowercased()) else { continue }
            list.append(name)
            have.insert(name.lowercased())
            added += 1
        }
        if added > 0 { person.growthAreas = list.joined(separator: "\n") }
        return added
    }

    /// 화면에서 직접 하나를 지운다.
    func removeGrowthArea(_ name: String, from person: NetworkingPersonEntity) {
        let rest = person.growthAreaList.filter { $0 != name }
        person.growthAreas = rest.isEmpty ? nil : rest.joined(separator: "\n")
        save()
    }

    /// 사람 한 명의 강점과 보완할 점을 저장한다. 근거가 있으면 기록으로 남긴다.
    @discardableResult
    func applyInsight(_ insight: ConnectionInsight) -> ConnectionInsightSummary {
        guard let person = networkingPeople.first(where: { $0.peopleID == insight.connectionID }) else {
            return ConnectionInsightSummary(didFindConnection: false)
        }

        var summary = ConnectionInsightSummary()
        summary.addedStrengths = applyStrengthAssignments(
            [StrengthAssignment(connectionID: insight.connectionID, strengths: insight.strengths)]
        ).addedStrengths
        summary.addedGrowthAreas = addGrowthAreas(insight.growthAreas, to: person)

        let note = insight.evidence?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if summary.addedGrowthAreas > 0 {
            if !save() { return ConnectionInsightSummary() }
        }
        if !note.isEmpty, !summary.isEmpty {
            addNote(
                date: Date(),
                content: String(localized: "[Siri가 알려줌] \(note)", comment: "Saved note text. The placeholder is the reason Siri gave for the strengths and areas to improve."),
                entity: person
            )
        }
        return summary
    }
}
