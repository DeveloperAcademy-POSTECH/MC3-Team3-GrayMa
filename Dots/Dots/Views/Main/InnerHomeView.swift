//
//  InnerHomeView.swift
//  Dots
//
//  펼친 화면(넓은 화면). 세 칸을 옆으로 늘어놓고 두 칸씩 보여준다.
//  처음에는 왼쪽이 강점 버블, 오른쪽이 인맥 목록이다. 인맥을 누르면 전체가 왼쪽으로 한 칸 밀려서
//  버블은 왼쪽 밖으로 나가고, 인맥 목록이 왼쪽 절반, 인맥 상세가 오른쪽 절반에 온다.
//  두 칸의 경계가 화면 가운데(접히는 곳)에 오도록 반씩 나눈다.
//

import CoreData
import SwiftUI

struct InnerHomeView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @StateObject private var homeViewModel = InnerHomeViewModel()
    @StateObject private var strengthViewModel = MyStrengthViewModel()
    @StateObject private var connectionViewModel = ConnectionListViewModel()

    @Binding var isPickingContact: Bool
    @Binding var isAddingConnection: Bool

    var body: some View {
        GeometryReader { geometry in
            // 옆 막대(시스템 툴바, 상태 표시)까지 포함한 화면 전체 폭의 절반이라, 칸 경계가 접히는 곳과 맞는다.
            // 각 칸 안의 내비게이션과 목록은 자기 쪽 안전 영역을 스스로 피한다.
            let paneWidth = geometry.size.width / 2
            let showsDetail = homeViewModel.showsDetail

            HStack(spacing: 0) {
                strengthPane(height: geometry.size.height)
                    .frame(width: paneWidth)
                    .allowsHitTesting(!showsDetail)
                    .accessibilityHidden(showsDetail)

                connectionPane
                    .frame(width: paneWidth)

                detailPane
                    .frame(width: paneWidth)
                    .allowsHitTesting(showsDetail)
                    .accessibilityHidden(!showsDetail)
            }
            .frame(width: paneWidth * 3, height: geometry.size.height, alignment: .leading)
            .offset(x: showsDetail ? -paneWidth : 0)
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .leading)
            .clipped()
            .simultaneousGesture(
                DragGesture(minimumDistance: 30)
                    .onEnded { homeViewModel.handleDragEnd(translation: $0.translation) }
            )
        }
        .ignoresSafeArea(.container)
        .tint(Color.theme.primary)
        .onChange(of: dotsStore.networkingPeople) { people in
            // 상세에 열린 인맥이 지워지면 목록으로 돌아간다.
            if homeViewModel.showsDetail && homeViewModel.person(in: people) == nil {
                homeViewModel.closeDetail()
            }
        }
    }

    // MARK: - 칸

    /// 버블이 가장 중요하므로 칸 높이의 절반 넘게 버블에 준다.
    private func strengthPane(height: CGFloat) -> some View {
        NavigationStack {
            MyStrengthListPane(viewModel: strengthViewModel,
                               rowStyle: .push,
                               bubbleHeight: max(height * 0.55, 260))
                .navigationDestination(for: NSManagedObjectID.self) { id in
                    if let strength = strengthViewModel.strength(for: id, in: dotsStore.myStrength) {
                        MyStrengthDetailView(myStrengthEntity: strength)
                    }
                }
        }
    }

    private var connectionPane: some View {
        NavigationStack {
            ConnectionListPane(viewModel: connectionViewModel,
                               isPickingContact: $isPickingContact,
                               isAddingConnection: $isAddingConnection,
                               onSelect: { homeViewModel.open($0) },
                               highlightedID: homeViewModel.showsDetail ? homeViewModel.detailID : nil)
        }
    }

    private var detailPane: some View {
        NavigationStack {
            Group {
                if let person = homeViewModel.person(in: dotsStore.networkingPeople) {
                    ConnectionDetailView(person: person)
                        .id(person.objectID)
                } else {
                    EmptyStateView(title: "인맥을 선택하세요",
                                   message: "목록에서 인맥을 고르면 강점과 기록을 볼 수 있어요.",
                                   systemImage: "person.2")
                }
            }
            // 오른쪽 끝 칸의 툴바는 시스템이 옆 막대로 옮기므로, 칸이 화면 밖에 있을 때는 숨긴다.
            .toolbar(homeViewModel.showsDetail ? .visible : .hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        homeViewModel.closeDetail()
                    } label: {
                        Label("강점 버블로 돌아가기", systemImage: "chevron.backward")
                    }
                }
            }
        }
    }
}
