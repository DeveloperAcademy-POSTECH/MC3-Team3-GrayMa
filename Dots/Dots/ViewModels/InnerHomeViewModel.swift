//
//  InnerHomeViewModel.swift
//  Dots
//
//  펼친 화면의 세 칸(버블 · 인맥 목록 · 인맥 상세) 중 어느 두 칸을 보여줄지, 두 칸을 어떤 비율로 나눌지 정한다.
//

import CoreData
import SwiftUI

@MainActor
final class InnerHomeViewModel: ObservableObject {
    /// false: 버블 | 인맥 목록, true: 인맥 목록 | 인맥 상세
    @Published private(set) var showsDetail = false
    /// 상세 칸이 닫히는 동안에도 내용이 비지 않도록, 닫을 때 지우지 않는다.
    @Published private(set) var detailID: NSManagedObjectID?
    /// 인맥 목록이 차지하는 비율(목록 | 상세). 사용자가 끌어서 바꾸고, 다음 실행에도 남는다.
    @Published private(set) var listFraction: Double

    nonisolated static let slide = Animation.spring(response: 0.45, dampingFraction: 0.88)
    nonisolated static let defaultListFraction = 0.3
    nonisolated static let listFractionRange = 0.2...0.6
    /// 반쯤 접히면 접히는 선을 기준으로 두 칸이 같은 폭을 갖는다.
    nonisolated static let foldedListFraction = 0.5
    /// 오른쪽으로 이만큼 끌면 상세를 닫는다.
    nonisolated static let closeDragDistance: CGFloat = 120

    private let defaults: UserDefaults
    private let fractionKey = "innerHome.listFraction"
    /// 칸 경계를 끄는 동안에는 "오른쪽으로 끌어 닫기"가 같이 반응하지 않게 한다.
    private var isResizing = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.object(forKey: fractionKey) as? Double
        listFraction = Self.clamp(saved ?? Self.defaultListFraction)
    }

    // MARK: - 상세 열고 닫기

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
        defer { isResizing = false }
        guard showsDetail, !isResizing,
              translation.width > Self.closeDragDistance,
              abs(translation.height) < translation.width / 2 else { return }
        closeDetail()
    }

    // MARK: - 비율

    /// 칸 경계를 끄는 중. width는 전체 폭, x는 손가락의 가로 위치.
    func resize(toX x: CGFloat, totalWidth: CGFloat) {
        guard totalWidth > 0 else { return }
        isResizing = true
        listFraction = Self.clamp(Double(x / totalWidth))
    }

    func finishResizing() {
        defaults.set(listFraction, forKey: fractionKey)
    }

    /// VoiceOver나 키보드로 비율을 바꿀 때.
    func nudge(by delta: Double) {
        listFraction = Self.clamp(listFraction + delta)
        defaults.set(listFraction, forKey: fractionKey)
    }

    func resetFraction() {
        listFraction = Self.defaultListFraction
        defaults.set(listFraction, forKey: fractionKey)
    }

    nonisolated private static func clamp(_ value: Double) -> Double {
        min(max(value, listFractionRange.lowerBound), listFractionRange.upperBound)
    }
}
