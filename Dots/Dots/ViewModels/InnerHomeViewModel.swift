//
//  InnerHomeViewModel.swift
//  Dots
//
//  펼친 화면의 세 칸(버블 · 인맥 목록 · 인맥 상세) 중 어느 두 칸을 보여줄지 정한다.
//

import CoreData
import SwiftUI

@MainActor
final class InnerHomeViewModel: ObservableObject {
    /// false: 버블 | 인맥 목록, true: 인맥 목록 | 인맥 상세
    @Published private(set) var showsDetail = false
    /// 상세 칸이 닫히는 동안에도 내용이 비지 않도록, 닫을 때 지우지 않는다.
    @Published private(set) var detailID: NSManagedObjectID?

    static let slide = Animation.spring(response: 0.45, dampingFraction: 0.88)
    /// 오른쪽으로 이만큼 끌면 상세를 닫는다.
    static let closeDragDistance: CGFloat = 120

    func open(_ person: NetworkingPersonEntity) {
        if showsDetail && detailID == person.objectID { return }
        detailID = person.objectID
        withAnimation(Self.slide) { showsDetail = true }
    }

    func closeDetail() {
        withAnimation(Self.slide) { showsDetail = false }
    }

    func person(in people: [NetworkingPersonEntity]) -> NetworkingPersonEntity? {
        guard let detailID else { return nil }
        return people.first { $0.objectID == detailID }
    }

    func handleDragEnd(translation: CGSize) {
        guard showsDetail,
              translation.width > Self.closeDragDistance,
              abs(translation.height) < translation.width / 2 else { return }
        closeDetail()
    }
}
