//
//  ConnectionClassificationService.swift
//  Dots
//
//  기기 안의 언어 모델로, 강점이 없는 인맥의 회사와 직무를 보고 강점 후보를 정한다.
//  메일이나 메시지는 읽지 않는다. 이름, 전화번호, 이메일도 모델에 보내지 않는다.
//

import Foundation
import FoundationModels

@available(iOS 26.0, *)
@Generable
struct ConnectionStrengthGuess {
    @Guide(description: "입력에 적힌 인맥 번호. 그대로 돌려준다")
    var number: Int

    @Guide(description: "그 직무에서 보통 드러나는 역량. 20자 이하의 짧은 명사구, 최대 3개. 정보가 부족하면 빈 목록", .maximumCount(3))
    var strengths: [String]
}

@available(iOS 26.0, *)
@Generable
struct ConnectionStrengthGuessList {
    @Guide(description: "인맥마다 하나씩")
    var items: [ConnectionStrengthGuess]
}

@available(iOS 26.0, *)
enum ConnectionClassificationService {
    struct Profile: Sendable {
        var id: UUID
        var company: String
        var job: String

        var hasInformation: Bool {
            !job.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    struct Result: Sendable {
        var id: UUID
        var strengths: [String]
    }

    static let batchSize = 12

    /// 직무가 있는 인맥만 분류한다. 이미 쓰는 강점 이름(vocabulary)이 맞으면 그대로 쓴다.
    /// progress는 끝낸 인맥 수와 전체 수.
    static func classify(_ profiles: [Profile],
                         vocabulary: [String],
                         progress: @Sendable (Int, Int) async -> Void = { _, _ in }) async throws -> [Result] {
        if let reason = StrengthSuggestionService.unavailableReason {
            throw StrengthSuggestionService.ServiceError.unavailable(reason)
        }

        let candidates = profiles.filter(\.hasInformation)
        var results: [Result] = []
        var done = 0
        await progress(0, candidates.count)

        let languageCode = Locale.current.language.languageCode?.identifier ?? "ko"
        let languageName = Locale(identifier: "en").localizedString(forLanguageCode: languageCode) ?? "Korean"
        let words = vocabulary.isEmpty ? "(없음)" : vocabulary.prefix(40).joined(separator: ", ")

        for start in stride(from: 0, to: candidates.count, by: batchSize) {
            try Task.checkCancellation()
            let batch = Array(candidates[start..<min(start + batchSize, candidates.count)])

            // 한 번에 한 묶음씩, 새 세션으로 물어서 앞 묶음의 내용이 섞이지 않게 한다.
            let session = LanguageModelSession(instructions: """
                당신은 사람의 회사와 직무를 보고 그 사람이 보통 갖고 있을 역량을 분류하는 도우미입니다.
                강점은 하는 일이 아니라 그 일을 해내는 역량입니다. 예) 프로덕트 디자이너 → 사용자 이해, 프로토타이핑.
                이미 쓰는 강점 이름 중 맞는 것이 있으면 그 이름을 그대로 씁니다. 없을 때만 새 이름을 만듭니다.
                직무 이름에서 짐작되는 것만 쓰고, 개인에 대해 지어내지 않습니다. 확신이 없으면 빈 목록을 돌려줍니다.
                """)

            let lines = batch.enumerated().map { index, profile in
                let company = profile.company.trimmingCharacters(in: .whitespaces)
                return "\(index + 1). 직무: \(profile.job)" + (company.isEmpty ? "" : ", 회사: \(company)")
            }.joined(separator: "\n")

            let prompt = """
                이미 쓰는 강점 이름: \(words)
                아래 인맥마다 강점을 최대 3개 정해 주세요. 강점 이름은 \(languageName)로 쓰세요.

                \(lines)
                """

            let response = try await session.respond(to: prompt, generating: ConnectionStrengthGuessList.self)

            for guess in response.content.items {
                guard (1...batch.count).contains(guess.number) else { continue }
                let names = DotsStore.cleanedStrengthNames(guess.strengths)
                guard !names.isEmpty else { continue }
                results.append(Result(id: batch[guess.number - 1].id, strengths: Array(names.prefix(3))))
            }

            done += batch.count
            await progress(done, candidates.count)
        }
        return results
    }
}
