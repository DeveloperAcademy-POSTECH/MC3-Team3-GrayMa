//
//  DotsStore+Editing.swift
//  Dots
//
//  Created by 정승균 on 2023/07/19.
//

import Foundation
import CoreData

enum CreateStatus {
    case redunant
    case ok
}

enum RedundantCheck {
    case exist
    case redunant
    case new
}

extension DotsStore {
    @discardableResult
    func addStrength(name: String) -> CreateStatus {
        switch checkRedundantVaildation(name) {
        case .exist:
            // 이미 존재하는 강점이라 새로 만들지 않아도 된다.
            return .ok
        case .redunant:
            return .redunant
        case .new:
            createStrengthEntity(name: name)
            return .ok
        }
    }

    // 인맥 강점 추가용 - 텍스트 중복 검사 후 db 추가
    func addConnectionStrengthName(person: NetworkingPersonEntity, name: String) -> CreateStatus {
        switch checkRedundantVaildationForConnection(person: person, name: name) {
        case .exist:
            return .ok
        case .redunant:
            return .redunant
        case .new:
            createStrengthEntity(name: name)
            return .ok
        }
    }

    private func createStrengthEntity(name: String) {
        let newStrength = StrengthEntity(context: manager.context)
        newStrength.strengthName = name
        newStrength.strengthColor = "red"
        save()
    }

    func addMyStrength(strengthLevel: Int16, strengthName: String) {
        // 강점을 찾지 못했을 때 빈 엔티티가 남지 않도록 먼저 확인한다.
        guard let strength = findStrengthFromName(strengthName) else { return }

        let newMyStrength = MyStrengthEntity(context: manager.context)
        newMyStrength.myStrengthUUID = UUID()
        newMyStrength.strengthLevel = strengthLevel
        newMyStrength.ownStrength = strength

        save()
    }

    // 실제 해당 인맥에 강점을 추가하는 함수
    func addConnectionStrength(id: UUID, strengthNameList: [String] = []) {
        guard let personIndex = networkingPeople.firstIndex(where: { $0.peopleID == id }) else { return }

        var strengthList: [StrengthEntity] = []

        for name in strengthNameList {
            guard let strength = findStrengthFromName(name) else { return }
            strengthList.append(strength)
        }

        networkingPeople[personIndex].addToStrengthSet(NSSet(array: strengthList))

        save()
    }

    func findStrengthFromName(_ name: String) -> StrengthEntity? {
        return strength.first { entity in
            entity.strengthName == name
        }
    }

    func changeLevel(strengthLevel: Int16, strengthName: String) {
        guard let myStrength = findMyStrengthFromName(strengthName) else { return }

        myStrength.strengthLevel = strengthLevel

        save()
    }

    func findMyStrengthFromName(_ name: String) -> MyStrengthEntity? {
        return myStrength.first { entity in
            entity.ownStrength?.strengthName == name
        }
    }

    func checkRedundantVaildation(_ name: String) -> RedundantCheck {
        if myStrength.contains(where: { entity in
            entity.ownStrength?.strengthName == name
        }) {
            return .redunant
        } else if strength.contains(where: { entity in
            entity.strengthName == name
        }) {
            return .exist
        } else {
            return .new
        }
    }

    func checkRedundantVaildationForConnection(person: NetworkingPersonEntity, name: String) -> RedundantCheck {
        let strengthSet = person.strengthSet?.allObjects as? [StrengthEntity] ?? []

        if strengthSet.contains(where: { entity in
            entity.strengthName == name
        }) {
            return .redunant
        } else if strength.contains(where: { entity in
            entity.strengthName == name
        }) {
            return .exist
        } else {
            return .new
        }
    }

    func addNetworking(profileImgIdx: Int, name: String, company: String, job: String, phoneNum: String, email: String, snsUrl: String, strengthStringList: [String]) {
        // 강점을 모두 찾은 뒤에 엔티티를 만들어서, 중간에 실패해도 반쪽짜리 인맥이 저장되지 않게 한다.
        var strengthList: [StrengthEntity] = []

        for strengthName in strengthStringList {
            guard let strength = findStrengthFromName(strengthName) else { return }
            strengthList.append(strength)
        }

        let newNetworking = NetworkingPersonEntity(context: manager.context)

        newNetworking.peopleID = UUID()
        newNetworking.profileImageIndex = Int16(profileImgIdx)
        newNetworking.name = name
        newNetworking.company = company
        newNetworking.contanctNum = phoneNum
        newNetworking.email = email
        newNetworking.job = job
        newNetworking.linkedIn = snsUrl

        newNetworking.addToStrengthSet(NSSet(array: strengthList))

        save()
    }

    /// strengthList가 nil이면 강점은 그대로 두고, 값이 있으면 그 목록으로 교체한다.
    func updateNetworking(id: UUID, profileImgIdx: Int, name: String, company: String, job: String, phoneNum: String, email: String, snsUrl: String, strengthList: [StrengthEntity]? = nil) {
        guard let person = networkingPeople.first(where: { $0.peopleID == id }) else { return }

        person.profileImageIndex = Int16(profileImgIdx)
        person.name = name
        person.company = company
        person.contanctNum = phoneNum
        person.email = email
        person.job = job
        person.linkedIn = snsUrl

        if let strengthList = strengthList {
            person.strengthSet = NSSet(array: strengthList)
        }

        save()
    }

    // entity는 MyStrengthEntity 또는 NetworkingPersonEntity여야 한다. 그 외 타입은 무시한다.
    func addNote(date: Date, content: String, entity: NSObject) {
        if let strengthEntity = entity as? MyStrengthEntity {
            let note = MyStrengthNoteEntity(context: manager.context)

            note.myStrengthNoteID = UUID()
            note.date = date
            note.content = content
            note.relatedStrength = strengthEntity
        } else if let person = entity as? NetworkingPersonEntity {
            let note = NetworkingNoteEntity(context: manager.context)

            note.networkingNoteID = UUID()
            note.date = date
            note.content = content
            note.relatedPerson = person
        } else {
            return
        }

        save()
    }

    func updateNote(id: UUID, date: Date, content: String, entity: NSObject) {
        if entity is MyStrengthNoteEntity {
            guard let note = myNotes.first(where: { $0.myStrengthNoteID == id }) else { return }
            note.date = date
            note.content = content
        } else if entity is NetworkingNoteEntity {
            guard let note = networkingNotes.first(where: { $0.networkingNoteID == id }) else { return }
            note.date = date
            note.content = content
        } else {
            return
        }

        save()
    }
}

extension DotsStore {
    func deleteConnection(offsets: IndexSet) {
        guard let firstIndex = offsets.first, firstIndex < networkingPeople.count else { return }

        manager.context.delete(networkingPeople[firstIndex])

        save()
    }

    func deleteConnection(person: NetworkingPersonEntity) {
        // peopleID가 비어 있는 엔티티도 정확히 구분하려고 objectID로 비교한다.
        guard let targetEntity = networkingPeople.first(where: { $0.objectID == person.objectID }) else { return }

        manager.context.delete(targetEntity)

        save()
    }

    func deleteMyStrength(myStrength entity: MyStrengthEntity) {
        guard let targetEntity = myStrength.first(where: { $0.objectID == entity.objectID }) else { return }

        manager.context.delete(targetEntity)

        save()
    }

    func deleteNote(entity: NSObject) {
        if let note = entity as? MyStrengthNoteEntity {
            guard let target = myNotes.first(where: { $0.objectID == note.objectID }) else { return }
            manager.context.delete(target)
        } else if let note = entity as? NetworkingNoteEntity {
            guard let target = networkingNotes.first(where: { $0.objectID == note.objectID }) else { return }
            manager.context.delete(target)
        } else {
            return
        }

        save()
    }
}
