//
//  ConnectionClassificationViewModel.swift
//  Dots
//
//  강점이 없는 인맥을 기기 안에서 분류하고, 사용자가 확인한 것만 적용한다.
//

import SwiftUI

@available(iOS 26.0, *)
@MainActor
final class ConnectionClassificationViewModel: ObservableObject {
    struct Proposal: Identifiable {
        let id: UUID
        let name: String
        let subtitle: String
        var strengths: [String]
        var isIncluded = true
    }

    enum Phase {
        case idle
        case running(done: Int, total: Int)
        case ready
        case failed(String)
    }

    @Published private(set) var phase: Phase = .idle
    @Published var proposals: [Proposal] = []
    @Published private(set) var skippedCount = 0
    @Published private(set) var appliedSummary: StrengthAssignmentSummary?

    private var task: Task<Void, Never>?

    var includedCount: Int { proposals.filter(\.isIncluded).count }

    func start(using store: DotsStore) {
        task?.cancel()
        appliedSummary = nil
        proposals = []
        phase = .running(done: 0, total: 0)

        let targets = store.connectionsWithoutStrengths.compactMap { person -> (ConnectionClassificationService.Profile, NetworkingPersonEntity)? in
            guard let id = person.peopleID else { return nil }
            return (.init(id: id, company: person.company ?? "", job: person.job ?? ""), person)
        }
        let vocabulary = store.strength.compactMap(\.strengthName)
        let infoByID = Dictionary(uniqueKeysWithValues: targets.map { ($0.0.id, $0.1) })

        task = Task { [weak self] in
            do {
                let results = try await ConnectionClassificationService.classify(
                    targets.map(\.0),
                    vocabulary: vocabulary,
                    progress: { done, total in
                        await MainActor.run { self?.phase = .running(done: done, total: total) }
                    }
                )
                guard let self else { return }
                self.proposals = results.compactMap { result in
                    guard let person = infoByID[result.id] else { return nil }
                    let subtitle = [person.company, person.job]
                        .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
                        .filter { !$0.isEmpty }
                        .joined(separator: " · ")
                    return Proposal(id: result.id, name: person.name ?? "", subtitle: subtitle, strengths: result.strengths)
                }
                self.skippedCount = targets.count - self.proposals.count
                self.phase = .ready
            } catch is CancellationError {
                return
            } catch {
                self?.phase = .failed(error.localizedDescription)
            }
        }
    }

    func cancel() { task?.cancel() }

    func toggleAll() {
        let allOn = proposals.allSatisfy(\.isIncluded)
        for index in proposals.indices { proposals[index].isIncluded = !allOn }
    }

    func apply(to store: DotsStore) {
        let chosen = proposals.filter(\.isIncluded).map {
            StrengthAssignment(connectionID: $0.id, strengths: $0.strengths)
        }
        appliedSummary = store.applyStrengthAssignments(chosen)
    }
}
