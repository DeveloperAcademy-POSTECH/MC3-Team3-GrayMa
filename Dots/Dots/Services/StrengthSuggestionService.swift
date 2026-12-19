//
//  StrengthSuggestionService.swift
//  Dots
//
//  기기 안의 언어 모델(SystemLanguageModel)로 내 기록에서 강점 후보를 뽑는다.
//  서버 모델(PrivateCloudCompute)은 쓰지 않고, 이름·연락처 같은 인맥 정보는 보내지 않는다.
//

import Foundation
import FoundationModels

@available(iOS 26.0, *)
@Generable
struct StrengthSuggestion {
    @Guide(description: "강점 이름. 하는 일이 아니라 그 일을 해내는 역량을 20자 이하의 짧은 명사구로. 예: 갈등 조율, 데이터 해석, 발표 구성")
    var name: String

    @Guide(description: "강점 수준. 0은 약함, 1은 보통, 2는 강함. 기록이 한두 개뿐이면 0 또는 1", .range(0...2))
    var level: Int

    @Guide(description: "기록에서 그렇게 판단한 근거를 한 문장으로")
    var reason: String

    @Guide(description: "이미 등록된 강점 중 같은 역량이 있으면 그 강점 이름을 그대로 쓰고, 정말 새로운 역량이면 빈 문자열")
    var existingStrength: String
}

@available(iOS 26.0, *)
@Generable
struct StrengthSuggestionList {
    @Guide(description: "기록에서 드러난 강점 후보", .maximumCount(4))
    var items: [StrengthSuggestion]
}

@available(iOS 26.0, *)
enum StrengthSuggestionService {
    enum ServiceError: LocalizedError {
        case unavailable(String)
        case noNotes

        var errorDescription: String? {
            switch self {
            case .unavailable(let message): return message
            case .noNotes: return String(localized: "읽을 기록이 아직 없어요. 강점에 기록을 먼저 남겨 보세요.", comment: "Shown when the person has no notes to read strengths from.")
            }
        }
    }

    /// 모델을 쓸 수 있으면 nil, 아니면 사용자에게 보여줄 이유.
    static var unavailableReason: String? {
        switch SystemLanguageModel.default.availability {
        case .available:
            return nil
        case .unavailable(let reason):
            switch reason {
            case .deviceNotEligible:
                return String(localized: "이 기기에서는 쓸 수 없어요.", comment: "The device cannot run the on-device model.")
            case .appleIntelligenceNotEnabled:
                return String(localized: "설정에서 Apple Intelligence를 켜 주세요.", comment: "Apple Intelligence is turned off in Settings.")
            case .modelNotReady:
                return String(localized: "준비하는 중이에요. 잠시 뒤에 다시 열어 주세요.", comment: "The on-device model is still downloading or preparing.")
            @unknown default:
                return String(localized: "지금은 기록에서 강점을 찾을 수 없어요.", comment: "Generic reason the strength finder is unavailable.")
            }
        }
    }

    static let maxNotes = 20
    static let maxNoteLength = 300

    /// 기록 한 줄. strength는 사용자가 그 기록을 남긴 강점 이름(없으면 nil).
    struct NoteInput {
        var strength: String?
        var text: String
    }

    static func analyze(notes: [NoteInput], existing: [String]) async throws -> [StrengthSuggestion] {
        if let reason = unavailableReason { throw ServiceError.unavailable(reason) }

        let cleaned = notes
            .map { NoteInput(strength: $0.strength, text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.text.isEmpty }
            .prefix(maxNotes)
            .map { NoteInput(strength: $0.strength, text: String($0.text.prefix(maxNoteLength))) }
        guard !cleaned.isEmpty else { throw ServiceError.noNotes }

        let session = LanguageModelSession(instructions: """
            당신은 사람이 쓴 학습·업무 기록에서 그 사람의 강점을 분류해 주는 코치입니다.
            강점은 '한 일'이 아니라 그 일을 해내는 '역량'입니다.
            예) "사용자 인터뷰 5명 진행" → 역량: 사용자 이해 / "의견이 갈린 두 사람을 조율" → 역량: 갈등 조율.
            기록 제목이나 문장을 그대로 강점 이름으로 쓰지 마세요.
            이미 등록된 강점과 같은 역량이면 새 강점으로 만들지 말고 existingStrength에 그 이름을 그대로 적습니다.
            기록에 실제로 나온 내용만 근거로 삼고, 없는 사실을 지어내지 않습니다.
            """)

        // 모델에게 주는 지시문은 번역하지 않는다. 대신 답을 쓸 언어를 기기 언어로 정한다.
        let languageCode = Locale.current.language.languageCode?.identifier ?? "ko"
        let languageName = Locale(identifier: "en").localizedString(forLanguageCode: languageCode) ?? "Korean"
        let registered = existing.isEmpty ? "(없음)" : existing.joined(separator: ", ")
        let lines = cleaned.map { note -> String in
            if let strength = note.strength, !strength.isEmpty { return "- [\(strength)] \(note.text)" }
            return "- \(note.text)"
        }.joined(separator: "\n")

        let prompt = """
            이미 등록된 강점: \(registered)
            아래는 한 사람의 기록입니다. 각 줄 앞의 [ ]는 그 사람이 직접 고른 강점입니다.
            기록에서 드러나는 역량을 최대 4개 찾아 주세요. 강점 이름과 근거는 \(languageName)로 쓰세요.

            \(lines)
            """

        let response = try await session.respond(to: prompt, generating: StrengthSuggestionList.self)

        let known = Set(existing.map { $0.lowercased() })
        var seen = known
        var result: [StrengthSuggestion] = []
        for item in response.content.items {
            let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let matched = item.existingStrength.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            // 이미 있는 강점이거나, 모델이 이미 있는 강점과 같다고 한 것은 새 강점으로 보여주지 않는다.
            guard !name.isEmpty, name.count <= 20,
                  !seen.contains(name.lowercased()),
                  matched.isEmpty || !known.contains(matched) else { continue }
            seen.insert(name.lowercased())
            result.append(StrengthSuggestion(name: name,
                                             level: min(max(item.level, 0), 2),
                                             reason: item.reason,
                                             existingStrength: ""))
        }
        return result
    }
}
