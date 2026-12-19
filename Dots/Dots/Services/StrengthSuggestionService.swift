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
    @Guide(description: "강점 이름. 20자 이하의 짧은 명사구. 예: 디자인 시스템")
    var name: String

    @Guide(description: "강점 수준. 0은 약함, 1은 보통, 2는 강함", .range(0...2))
    var level: Int

    @Guide(description: "기록에서 그렇게 판단한 근거를 한 문장으로")
    var reason: String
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

    static func analyze(notes: [String], existing: [String]) async throws -> [StrengthSuggestion] {
        if let reason = unavailableReason { throw ServiceError.unavailable(reason) }

        let cleaned = notes
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .prefix(maxNotes)
            .map { String($0.prefix(maxNoteLength)) }
        guard !cleaned.isEmpty else { throw ServiceError.noNotes }

        let session = LanguageModelSession(instructions: """
            당신은 사람이 쓴 학습·업무 기록에서 그 사람의 강점을 찾아 주는 코치입니다.
            기록에 실제로 나온 내용만 근거로 삼고, 없는 사실을 지어내지 않습니다.
            강점 이름은 20자 이하의 짧은 명사구로 씁니다.
            """)

        // 모델에게 주는 지시문은 번역하지 않는다. 대신 답을 쓸 언어를 기기 언어로 정한다.
        let languageCode = Locale.current.language.languageCode?.identifier ?? "ko"
        let languageName = Locale(identifier: "en").localizedString(forLanguageCode: languageCode) ?? "Korean"
        let skip = existing.isEmpty ? "" : "\n이미 등록된 강점은 제외하세요: " + existing.joined(separator: ", ")
        let prompt = "다음은 한 사람의 기록입니다. 여기서 드러난 강점을 찾아 주세요.\(skip)\n"
            + "강점 이름과 근거는 \(languageName)로 쓰세요.\n\n"
            + cleaned.map { "- " + $0 }.joined(separator: "\n")

        let response = try await session.respond(to: prompt, generating: StrengthSuggestionList.self)

        var seen = Set(existing)
        var result: [StrengthSuggestion] = []
        for item in response.content.items {
            let name = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, name.count <= 20, !seen.contains(name) else { continue }
            seen.insert(name)
            result.append(StrengthSuggestion(name: name, level: min(max(item.level, 0), 2), reason: item.reason))
        }
        return result
    }
}
