//
//  ConnectionSpotlightIndexer.swift
//  Dots
//
//  인맥을 Spotlight와 Siri가 미리 알 수 있게 색인한다.
//  이름, 회사, 직무, 강점만 올리고 전화번호와 이메일은 올리지 않는다.
//

import CoreSpotlight
import AppIntents
import CoreData
import os

@MainActor
final class ConnectionSpotlightIndexer {
    static let shared = ConnectionSpotlightIndexer()

    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Dots", category: "Spotlight")
    private var observer: NSObjectProtocol?
    private var pending: Task<Void, Never>?

    private init() {}

    /// 앱이 켜질 때 한 번 부른다. 이후 저장될 때마다 알아서 다시 색인한다.
    func start() {
        guard #available(iOS 18.0, *), observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextDidSave,
            object: PersistenceController.shared.context,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.scheduleReindex() }
        }
        scheduleReindex()
    }

    /// 저장이 연달아 일어나도 한 번만 색인하도록 잠깐 모아 둔다.
    @available(iOS 18.0, *)
    private func scheduleReindex() {
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            await self?.reindex()
        }
    }

    @available(iOS 18.0, *)
    private func reindex() async {
        let entities = DotsIntentStore.connections()
        let index = CSSearchableIndex.default()
        do {
            try await index.deleteAppEntities(ofType: ConnectionAppEntity.self)
            if !entities.isEmpty {
                try await index.indexAppEntities(entities)
            }
        } catch {
            let nsError = error as NSError
            logger.error("Spotlight index failed. code=\(nsError.code, privacy: .public) domain=\(nsError.domain, privacy: .public)")
        }
    }
}
