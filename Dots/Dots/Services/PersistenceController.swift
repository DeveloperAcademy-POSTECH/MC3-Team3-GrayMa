//
//  PersistenceController.swift
//  Dots
//
//  Created by 정승균 on 2023/07/17.
//

import Foundation
import CoreData
import os

class PersistenceController {
    static let shared = PersistenceController() // singleton
    let container: NSPersistentContainer
    let context: NSManagedObjectContext

    /// 저장소를 열지 못했을 때의 오류. nil이면 정상.
    private(set) var loadError: Error?

    // 개인정보(연락처, 메모)가 로그에 남지 않도록 오류 코드만 기록한다.
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Dots", category: "CoreData")

    init() {
        // Container 지정 = Database
        container = NSPersistentContainer(name: "DotsDataContainer")

        // 기기가 잠겨 있는 동안에는 새 파일 접근을 막는다. 이미 열린 파일은 계속 쓸 수 있다.
        container.persistentStoreDescriptions.first?.setOption(
            FileProtectionType.completeUnlessOpen as NSObject,
            forKey: NSPersistentStoreFileProtectionKey
        )

        var capturedError: Error?
        container.loadPersistentStores { _, error in
            capturedError = error
        }
        loadError = capturedError
        if let nsError = capturedError as NSError? {
            logger.error("Core Data load failed. code=\(nsError.code, privacy: .public) domain=\(nsError.domain, privacy: .public)")
        }

        // context 지정 = Database 저장 관리자
        context = container.viewContext
        context.automaticallyMergesChangesFromParent = true
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    /// 변경사항을 저장한다. 실패하면 저장하지 못한 변경을 되돌리고 false를 반환한다.
    @discardableResult
    func save() -> Bool {
        guard context.hasChanges else { return true }
        do {
            try context.save()
            return true
        } catch {
            let nsError = error as NSError
            logger.error("Core Data save failed. code=\(nsError.code, privacy: .public) domain=\(nsError.domain, privacy: .public)")
            context.rollback()
            return false
        }
    }
}
