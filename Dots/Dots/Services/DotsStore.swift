//
//  DotsStore.swift
//  Dots
//
//  Created by 정승균 on 2023/07/17.
//

import Foundation
import CoreData

class DotsStore: ObservableObject {
    let manager = PersistenceController.shared
    @Published var myStrength: [MyStrengthEntity] = []
    @Published var strength: [StrengthEntity] = []
    @Published var myNotes: [MyStrengthNoteEntity] = []
    @Published var networkingPeople: [NetworkingPersonEntity] = []
    @Published var networkingNotes: [NetworkingNoteEntity] = []

    private var saveObserver: NSObjectProtocol?

    init() {
        getModel()

        // Siri 인텐트처럼 다른 경로에서 저장돼도 화면이 최신 상태를 따라가게 한다.
        saveObserver = NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextDidSave,
            object: manager.context,
            queue: .main
        ) { [weak self] _ in
            self?.getModel()
        }
    }

    deinit {
        if let saveObserver = saveObserver {
            NotificationCenter.default.removeObserver(saveObserver)
        }
    }

    /// 저장 후 최신 상태를 다시 읽는다. 목록을 비우지 않으므로 화면이 깜빡이지 않는다.
    /// 저장에 실패하면 manager가 변경을 되돌리고, 목록은 저장된 상태 그대로 유지된다.
    @discardableResult
    func save() -> Bool {
        let didSave = manager.save()
        getModel()
        return didSave
    }
}

// Get Methods
extension DotsStore {
    func getModel() {
        getMyStrength()
        getStrength()
        getMyNotes()
        getNetworkingPeople()
        getNetworkingNotes()
    }

    func getMyStrength() {
        let request = NSFetchRequest<MyStrengthEntity>(entityName: "MyStrengthEntity")
        if let result = try? manager.context.fetch(request) {
            myStrength = result
        }
    }

    func getStrength() {
        let request = NSFetchRequest<StrengthEntity>(entityName: "StrengthEntity")
        if let result = try? manager.context.fetch(request) {
            strength = result
        }
    }

    func getMyNotes() {
        let request = NSFetchRequest<MyStrengthNoteEntity>(entityName: "MyStrengthNoteEntity")

        // 최신순 정렬
        request.sortDescriptors = [NSSortDescriptor(keyPath: \MyStrengthNoteEntity.date, ascending: false)]

        if let result = try? manager.context.fetch(request) {
            myNotes = result
        }
    }

    func getNetworkingPeople() {
        let request = NSFetchRequest<NetworkingPersonEntity>(entityName: "NetworkingPersonEntity")
        if let result = try? manager.context.fetch(request) {
            networkingPeople = result
        }
    }

    func getNetworkingNotes() {
        let request = NSFetchRequest<NetworkingNoteEntity>(entityName: "NetworkingNoteEntity")
        if let result = try? manager.context.fetch(request) {
            networkingNotes = result
        }
    }
}
