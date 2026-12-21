//
//  DotsIntents.swift
//  Dots
//
//  Siri가 도구로 호출할 수 있는 동작들.
//  @AppIntent(.tool)은 Siri AI Developer Preview(iOS 27.3 이상)에서만 쓸 수 있어서
//  인텐트 전체를 iOS 27.3 이상으로 제한한다.
//

import AppIntents

// MARK: - 읽기

@available(iOS 27.3, *)
@AppIntent(.tool)
struct FindConnectionsByStrengthIntent: AppIntent {
    static let title: LocalizedStringResource = "강점으로 인맥 찾기"
    static let description = IntentDescription("특정 강점을 가진 인맥을 찾아 이름, 회사, 직무를 알려줍니다.")

    @Parameter(title: LocalizedStringResource("intent.parameter.strength", defaultValue: "강점", comment: "Title of a Siri parameter that holds one strength name."), description: "찾을 강점의 이름. 예: 디자인 시스템")
    var strength: String

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[ConnectionAppEntity]> & ProvidesDialog {
        let found = DotsIntentStore.connections(withStrength: strength)
        if found.isEmpty {
            return .result(value: [], dialog: "\(strength) 강점을 가진 인맥이 없어요.")
        }
        // 목록 이음말(쉼표, "그리고")은 언어마다 달라서 시스템 목록 형식을 쓴다.
        let names = found.prefix(5).map(\.name).formatted(.list(type: .and))
        return .result(value: found, dialog: "\(strength) 강점을 가진 인맥은 \(names)이에요.")
    }
}

@available(iOS 27.3, *)
@AppIntent(.tool)
struct CommonStrengthsIntent: AppIntent {
    static let title: LocalizedStringResource = "인맥과 공통 강점 보기"
    static let description = IntentDescription("내 강점과 선택한 인맥의 강점 중 겹치는 것을 알려줍니다.")

    @Parameter(title: "인맥", description: "공통 강점을 비교할 인맥")
    var connection: ConnectionAppEntity

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[String]> & ProvidesDialog {
        let mine = Set(DotsIntentStore.myStrengthNames())
        let common = connection.strengths.filter { mine.contains($0) }
        if common.isEmpty {
            return .result(value: [], dialog: "\(connection.name)님과 겹치는 강점은 아직 없어요.")
        }
        return .result(
            value: common,
            dialog: "\(connection.name)님과 겹치는 강점은 \(common.formatted(.list(type: .and)))이에요."
        )
    }
}

/// 강점 분류 흐름의 1단계. Siri가 이 목록을 받아서 인맥마다 강점을 정한 뒤 SetConnectionStrengthsIntent로 돌려준다.
@available(iOS 27.3, *)
@AppIntent(.tool)
struct FindConnectionsWithoutStrengthsIntent: AppIntent {
    static let title: LocalizedStringResource = "강점이 없는 인맥 찾기"
    static let description = IntentDescription(
        "아직 강점이 하나도 없는 인맥의 이름, 회사, 직무와 인맥 번호를 알려줍니다. 각 인맥의 강점을 정하려면 이 결과를 바탕으로 '인맥별 강점 정하기'를 부르세요."
    )

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<[ConnectionAppEntity]> & ProvidesDialog {
        let found = DotsIntentStore.connectionsWithoutStrengths()
        if found.isEmpty {
            return .result(value: [], dialog: "강점이 없는 인맥이 없어요.")
        }
        return .result(value: found, dialog: "강점이 없는 인맥이 \(found.count)명 있어요.")
    }
}

// MARK: - 쓰기 (실행 전에 항상 확인을 받는다)

@available(iOS 27.3, *)
@AppIntent(.tool)
struct AddConnectionNoteIntent: AppIntent {
    static let title: LocalizedStringResource = "인맥에 기록 추가"
    static let description = IntentDescription("선택한 인맥에 대한 기록을 한 줄 추가합니다.")

    @Parameter(title: "인맥", description: "기록을 남길 인맥")
    var connection: ConnectionAppEntity

    @Parameter(title: LocalizedStringResource("intent.parameter.note", defaultValue: "기록", comment: "Title of a Siri parameter that holds the text of one note."), description: "남길 내용. 예: 커피챗에서 햅틱 직무 준비 조언을 들음")
    var note: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await requestConfirmation(
            actionName: .add,
            dialog: "\(connection.name)님에게 \"\(note)\" 기록을 추가할까요?"
        )
        guard DotsIntentStore.addNote(to: connection.id, text: note) else {
            return .result(dialog: "기록을 추가하지 못했어요.")
        }
        return .result(dialog: "\(connection.name)님에게 기록을 추가했어요.")
    }
}

@available(iOS 27.3, *)
@AppIntent(.tool)
struct AddMyStrengthIntent: AppIntent {
    static let title: LocalizedStringResource = "내 강점 추가"
    static let description = IntentDescription(
        "내 강점을 추가하거나 레벨을 바꿉니다. 근거가 있으면 그 강점의 기록으로 남기고, 강점 버블에 반영됩니다."
    )

    @Parameter(title: LocalizedStringResource("intent.parameter.strength", defaultValue: "강점", comment: "Title of a Siri parameter that holds one strength name."), description: "강점 이름. 20자 이하의 짧은 명사구. 예: 프로토타이핑")
    var strength: String

    @Parameter(title: "레벨", description: "강점 수준. 약함, 보통, 강함 중 하나", default: .moderate)
    var level: StrengthLevelOption

    @Parameter(title: "근거", description: "이 강점이라고 판단한 이유를 한두 문장으로. 없으면 비워둡니다.")
    var evidence: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await requestConfirmation(
            actionName: .add,
            dialog: "내 강점에 \"\(strength)\"을(를) 추가할까요?"
        )
        guard DotsIntentStore.addMyStrength(name: strength, level: level, evidence: evidence) else {
            return .result(dialog: "강점을 추가하지 못했어요. 이름은 20자 이하여야 해요.")
        }
        return .result(dialog: "\"\(strength)\" 강점을 추가했어요. 버블에서 확인해 보세요.")
    }
}

/// 강점 분류 흐름의 2단계. Siri가 아는 그 사람과의 메일, 일정, 대화를 바탕으로 정한 강점을 여러 명분 한꺼번에 받는다.
/// 메일 원문은 받지 않는다. 강점 이름만 저장한다.
@available(iOS 27.3, *)
@AppIntent(.tool)
struct SetConnectionStrengthsIntent: AppIntent {
    static let title: LocalizedStringResource = "인맥별 강점 정하기"
    static let description = IntentDescription(
        "인맥마다 그 사람의 강점을 정해서 저장합니다. Siri가 알고 있는 그 사람과의 메일, 일정, 대화 내용을 바탕으로 정하되, 원문은 옮기지 말고 강점 이름만 넘기세요. 이미 있는 강점은 그대로 두고 새 강점만 더합니다."
    )

    @Parameter(title: "인맥별 강점", description: "인맥 번호와 그 인맥에게 붙일 강점 이름들")
    var assignments: [ConnectionStrengthAssignment]

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let count = assignments.count
        try await requestConfirmation(
            actionName: .add,
            dialog: "\(count)명의 인맥에 강점을 붙일까요?"
        )
        let summary = DotsIntentStore.applyStrengthAssignments(assignments)
        if summary.updatedConnections == 0 {
            return .result(dialog: "새로 붙일 강점이 없었어요.")
        }
        return .result(dialog: "\(summary.updatedConnections)명에게 강점 \(summary.addedStrengths)개를 붙였어요.")
    }
}

/// 사람 한 명 기준 분석. Siri가 그 사람과 주고받은 메일, 메시지, 사진 속 상황을 바탕으로 정한 강점과 보완할 점을 받는다.
/// 원문은 받지 않는다. 짧은 이름과 근거 한두 문장만 저장한다.
@available(iOS 27.3, *)
@AppIntent(.tool)
struct SetConnectionInsightIntent: AppIntent {
    static let title: LocalizedStringResource = "인맥의 강점과 보완할 점 정하기"
    static let description = IntentDescription(
        "인맥 한 명에 대해 강점과 보완할 점을 정해서 저장합니다. Siri가 알고 있는 그 사람과 주고받은 메일, 메시지, 사진 속 상황을 바탕으로 정하되, 원문은 옮기지 말고 짧은 이름과 근거 한두 문장만 넘기세요. 이미 있는 항목은 그대로 두고 새 항목만 더합니다."
    )

    @Parameter(title: "인맥", description: "분석할 인맥. 이름으로 찾습니다.")
    var connection: ConnectionAppEntity

    @Parameter(title: LocalizedStringResource("intent.parameter.strengths", defaultValue: "강점", comment: "Title of a Siri parameter that holds strength names."), description: "그 사람의 강점. 각각 20자 이하의 짧은 명사구, 최대 6개.")
    var strengths: [String]

    @Parameter(title: "보완할 점", description: "그 사람이 더 키우면 좋을 점. 각각 30자 이하의 부드러운 표현, 최대 4개. 확실한 근거가 있는 것만 넘기고, 없으면 비워둡니다.")
    var growthAreas: [String]

    @Parameter(title: "근거", description: "그렇게 판단한 이유를 한두 문장으로. 메일이나 메시지 원문은 옮기지 않습니다.")
    var evidence: String?

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try await requestConfirmation(
            actionName: .add,
            dialog: "\(connection.name)님의 강점 \(strengths.count)개와 보완할 점 \(growthAreas.count)개를 저장할까요?"
        )
        let summary = DotsIntentStore.applyInsight(
            connectionID: connection.id,
            strengths: strengths,
            growthAreas: growthAreas,
            evidence: evidence
        )
        guard summary.didFindConnection else {
            return .result(dialog: "인맥을 찾지 못했어요.")
        }
        if summary.isEmpty {
            return .result(dialog: "새로 저장할 내용이 없었어요.")
        }
        return .result(dialog: "\(connection.name)님에게 강점 \(summary.addedStrengths)개, 보완할 점 \(summary.addedGrowthAreas)개를 저장했어요.")
    }
}
