//
//  DotsAppEntities.swift
//  Dots
//
//  Siri와 단축어가 인맥을 찾을 때 쓰는 App Intents 엔티티.
//  전화번호, 이메일, SNS 링크는 일부러 담지 않는다. Siri는 이름, 회사, 직무, 강점만 볼 수 있다.
//

import AppIntents
import CoreData
import CoreSpotlight

struct ConnectionAppEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "인맥")
    static let defaultQuery = ConnectionQuery()

    let id: UUID

    @Property(title: "이름")
    var name: String

    /// "철수"처럼 성을 뺀 이름. 사람들이 말로 부르는 이름으로도 찾을 수 있게 색인한다.
    var otherNames: [String] { Self.spokenNames(for: name) }

    @Property(title: "회사")
    var company: String

    @Property(title: "직무")
    var job: String

    @Property(title: "강점")
    var strengths: [String]

    @Property(title: "보완할 점")
    var growthAreas: [String]

    var displayRepresentation: DisplayRepresentation {
        let subtitle = [company, job].filter { !$0.isEmpty }.joined(separator: " · ")
        if subtitle.isEmpty {
            return DisplayRepresentation(title: "\(name)")
        }
        return DisplayRepresentation(title: "\(name)", subtitle: "\(subtitle)")
    }

    init(id: UUID, name: String, company: String, job: String, strengths: [String], growthAreas: [String] = []) {
        self.id = id
        self.name = name
        self.company = company
        self.job = job
        self.strengths = strengths
        self.growthAreas = growthAreas
    }

    /// 한글 이름 세 글자면 성을 뺀 두 글자를, 공백이 있으면 각 단어를 부르는 이름으로 쓴다.
    static func spokenNames(for name: String) -> [String] {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        var result = Set<String>()
        result.formUnion(trimmed.split(separator: " ").map(String.init))
        if !trimmed.contains(" "), trimmed.count == 3 {
            result.insert(String(trimmed.dropFirst()))
        }
        result.remove(trimmed)
        return result.sorted()
    }

    /// peopleID가 없는 행은 Siri가 가리킬 수 없으므로 변환하지 않는다.
    init?(person: NetworkingPersonEntity) {
        guard let id = person.peopleID else { return nil }
        let strengthNames = (person.strengthSet?.allObjects as? [StrengthEntity])?
            .compactMap { $0.strengthName } ?? []
        self.init(
            id: id,
            name: person.name ?? "",
            company: person.company ?? "",
            job: person.job ?? "",
            strengths: strengthNames.sorted(),
            growthAreas: person.growthAreaList
        )
    }
}

/// Spotlight와 Siri가 인맥을 미리 알 수 있게 하는 색인 정보. 전화번호와 이메일은 넣지 않는다.
@available(iOS 18.0, *)
extension ConnectionAppEntity: IndexedEntity {
    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        attributes.title = name
        attributes.displayName = name
        attributes.alternateNames = otherNames
        attributes.contentDescription = [company, job].filter { !$0.isEmpty }.joined(separator: " · ")
        attributes.keywords = strengths
        return attributes
    }
}

struct ConnectionQuery: EntityStringQuery {
    func entities(for identifiers: [UUID]) async throws -> [ConnectionAppEntity] {
        await MainActor.run {
            DotsIntentStore.connections().filter { identifiers.contains($0.id) }
        }
    }

    func entities(matching string: String) async throws -> [ConnectionAppEntity] {
        await MainActor.run {
            DotsIntentStore.connections().filter {
                $0.name.localizedCaseInsensitiveContains(string)
                    || $0.company.localizedCaseInsensitiveContains(string)
                    || $0.job.localizedCaseInsensitiveContains(string)
            }
        }
    }

    func suggestedEntities() async throws -> [ConnectionAppEntity] {
        await MainActor.run { Array(DotsIntentStore.connections().prefix(10)) }
    }
}

/// Siri가 인맥 한 명에게 정해 준 강점 묶음. 메일 같은 원문은 담지 않고, 이름과 강점 이름만 받는다.
@available(iOS 27.3, *)
struct ConnectionStrengthAssignment: TransientAppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "인맥별 강점")

    @Property(title: "인맥 번호", description: "강점 없는 인맥 목록에서 받은 인맥 번호(id)를 그대로 넣습니다.")
    var connectionID: String

    @Property(title: "인맥 이름")
    var connectionName: String

    @Property(title: "강점", description: "그 인맥에게 붙일 강점 이름들. 각각 20자 이하의 짧은 명사구, 최대 6개.")
    var strengths: [String]

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(connectionName)", subtitle: "\(strengths.formatted(.list(type: .and)))")
    }

    init() {
        connectionID = ""
        connectionName = ""
        strengths = []
    }
}

@available(iOS 27.3, *)
extension ConnectionStrengthAssignment: GenerableEntity {}

enum StrengthLevelOption: String, AppEnum {
    case weak
    case moderate
    case strong

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "강점 레벨")
    static let caseDisplayRepresentations: [StrengthLevelOption: DisplayRepresentation] = [
        .weak: "약함",
        .moderate: "보통",
        .strong: "강함"
    ]

    var level: Int16 {
        switch self {
        case .weak: return 0
        case .moderate: return 1
        case .strong: return 2
        }
    }
}

/// 인텐트가 앱의 Core Data 저장소를 읽고 쓰는 유일한 통로.
@MainActor
enum DotsIntentStore {
    static let maxStrengthNameLength = 20

    static func connections() -> [ConnectionAppEntity] {
        let request = NSFetchRequest<NetworkingPersonEntity>(entityName: "NetworkingPersonEntity")
        request.sortDescriptors = [NSSortDescriptor(keyPath: \NetworkingPersonEntity.name, ascending: true)]
        let people = (try? PersistenceController.shared.context.fetch(request)) ?? []
        return people.compactMap { ConnectionAppEntity(person: $0) }
    }

    static func connections(withStrength strength: String) -> [ConnectionAppEntity] {
        let keyword = strength.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return [] }
        return connections().filter { entity in
            entity.strengths.contains { $0.localizedCaseInsensitiveContains(keyword) }
        }
    }

    /// 강점이 하나도 없는 인맥. Siri가 이 목록을 보고 한 명씩 강점을 정한다.
    static func connectionsWithoutStrengths() -> [ConnectionAppEntity] {
        DotsStore().connectionsWithoutStrengths.compactMap { ConnectionAppEntity(person: $0) }
    }

    /// Siri가 정한 강점을 인맥들에 한꺼번에 붙인다. 이미 있는 강점은 그대로 두고 없는 것만 더한다.
    @available(iOS 27.3, *)
    static func applyStrengthAssignments(_ items: [ConnectionStrengthAssignment]) -> StrengthAssignmentSummary {
        let assignments = items.compactMap { item -> StrengthAssignment? in
            guard let id = UUID(uuidString: item.connectionID) else { return nil }
            return StrengthAssignment(connectionID: id, strengths: item.strengths)
        }
        return DotsStore().applyStrengthAssignments(assignments)
    }

    /// 인맥 한 명의 강점과 보완할 점을 저장한다.
    static func applyInsight(connectionID: UUID, strengths: [String], growthAreas: [String], evidence: String?) -> ConnectionInsightSummary {
        DotsStore().applyInsight(
            ConnectionInsight(connectionID: connectionID, strengths: strengths, growthAreas: growthAreas, evidence: evidence)
        )
    }

    static func myStrengthNames() -> [String] {
        let model = DotsStore()
        return model.myStrength.compactMap { $0.ownStrength?.strengthName }
    }

    /// 상대 기록을 추가한다. 인맥을 찾지 못하면 false.
    static func addNote(to connectionID: UUID, text: String) -> Bool {
        let content = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return false }
        let model = DotsStore()
        guard let person = model.networkingPeople.first(where: { $0.peopleID == connectionID }) else { return false }
        model.addNote(date: Date(), content: content, entity: person)
        return true
    }

    /// 내 강점을 추가하거나, 이미 있으면 레벨을 바꾼다. 근거가 있으면 기록으로 남긴다.
    static func addMyStrength(name: String, level: StrengthLevelOption, evidence: String?) -> Bool {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, cleaned.count <= maxStrengthNameLength else { return false }

        let model = DotsStore()
        if model.addStrength(name: cleaned) == .redunant {
            model.changeLevel(strengthLevel: level.level, strengthName: cleaned)
        } else {
            model.addMyStrength(strengthLevel: level.level, strengthName: cleaned)
        }

        guard let mine = model.findMyStrengthFromName(cleaned) else { return false }

        let note = evidence?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !note.isEmpty {
            model.addNote(date: Date(), content: String(localized: "[Siri가 알려줌] \(note)", comment: "Saved note text. The placeholder is the reason Siri gave for the strength."), entity: mine)
        }
        return true
    }
}
