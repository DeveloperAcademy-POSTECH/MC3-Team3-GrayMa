//
//  InnerHomeView.swift
//  Dots
//
//  펼친 화면(넓은 화면). 세 칸을 옆으로 늘어놓고 두 칸씩 보여준다.
//  처음에는 왼쪽이 강점 버블, 오른쪽이 인맥 목록이다(반반). 인맥을 누르면 전체가 왼쪽으로 한 칸 밀려서
//  버블은 왼쪽 밖으로 나가고, 인맥 목록이 왼쪽 30%, 인맥 상세가 오른쪽 70%에 온다.
//  가운데 경계를 끌어서 비율을 바꿀 수 있고, 기기가 반쯤 접혀 있으면 접히는 선을 기준으로 반반으로 나눈다.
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

    /// 칸 경계의 손잡이 폭. 눈에 띄는 선은 가늘게, 손가락이 닿는 영역은 넓게.
    private let handleTouchWidth: CGFloat = 28

    var body: some View {
        GeometryReader { geometry in
            let layout = PaneLayout(
                totalWidth: geometry.size.width,
                fold: foldLine(in: geometry),
                showsDetail: homeViewModel.showsDetail,
                listFraction: homeViewModel.listFraction
            )

            ZStack(alignment: .topLeading) {
                strengthPane(height: geometry.size.height)
                    .frame(width: layout.bubbleWidth, height: geometry.size.height)
                    .offset(x: layout.bubbleX)
                    .allowsHitTesting(!homeViewModel.showsDetail)
                    .accessibilityHidden(homeViewModel.showsDetail)

                connectionPane
                    .frame(width: layout.listWidth, height: geometry.size.height)
                    .offset(x: layout.listX)

                detailPane
                    .frame(width: layout.detailWidth, height: geometry.size.height)
                    .offset(x: layout.detailX)
                    .allowsHitTesting(homeViewModel.showsDetail)
                    .accessibilityHidden(!homeViewModel.showsDetail)

                if homeViewModel.showsDetail && !layout.isFolded {
                    resizeHandle(layout: layout, totalWidth: geometry.size.width, height: geometry.size.height)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            .coordinateSpace(name: Self.spaceName)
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

    // MARK: - 접히는 선

    /// 기기가 반쯤 접혀서 화면 가운데에 세로로 접히는 영역이 생기면 그 영역의 가로 범위.
    private func foldLine(in geometry: GeometryProxy) -> ClosedRange<CGFloat>? {
        guard #available(iOS 27.1, *) else { return nil }
        let frame = geometry.frame(in: .global)
        let region = geometry.reservedRegions(kind: .division).first { region in
            // 세로로 길쭉한 영역만 좌우를 나누는 선으로 본다.
            region.isActive && region.frame.height > region.frame.width
        }
        guard let region else { return nil }
        let minX = region.frame.minX - frame.minX
        let maxX = region.frame.maxX - frame.minX
        guard maxX > minX, minX > 0, maxX < geometry.size.width else { return nil }
        return minX...maxX
    }

    // MARK: - 칸 계산

    /// 세 칸의 가로 위치와 폭. 상세가 열리면 버블은 자기 폭만큼 왼쪽 밖으로 나간다.
    private struct PaneLayout {
        let bubbleWidth: CGFloat
        let bubbleX: CGFloat
        let listWidth: CGFloat
        let listX: CGFloat
        let detailWidth: CGFloat
        let detailX: CGFloat
        let isFolded: Bool

        init(totalWidth: CGFloat, fold: ClosedRange<CGFloat>?, showsDetail: Bool, listFraction: Double) {
            isFolded = fold != nil
            let gap = fold.map { $0.upperBound - $0.lowerBound } ?? 0

            /// (왼쪽 폭, 오른쪽 폭). 접혀 있으면 접히는 선 양쪽, 아니면 비율대로.
            func split(fraction: Double) -> (CGFloat, CGFloat) {
                if let fold { return (fold.lowerBound, totalWidth - fold.upperBound) }
                let left = totalWidth * CGFloat(fraction)
                return (left, totalWidth - left)
            }

            let first = split(fraction: InnerHomeViewModel.foldedListFraction)   // 버블 | 목록
            let second = split(fraction: listFraction)                            // 목록 | 상세

            bubbleWidth = first.0
            if showsDetail {
                bubbleX = -first.0 - gap
                listWidth = second.0
                listX = 0
                detailWidth = second.1
                detailX = second.0 + gap
            } else {
                bubbleX = 0
                listWidth = first.1
                listX = first.0 + gap
                detailWidth = second.1
                detailX = totalWidth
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

    // MARK: - 비율 손잡이

    private func resizeHandle(layout: PaneLayout, totalWidth: CGFloat, height: CGFloat) -> some View {
        ZStack {
            Capsule()
                .fill(Color.theme.gray5)
                .frame(width: 4, height: 44)
        }
        .frame(width: handleTouchWidth, height: height)
        .contentShape(Rectangle())
        .offset(x: layout.detailX - handleTouchWidth / 2)
        .gesture(
            DragGesture(minimumDistance: 2, coordinateSpace: .named(Self.spaceName))
                .onChanged { homeViewModel.resize(toX: $0.location.x, totalWidth: totalWidth) }
                .onEnded { _ in homeViewModel.finishResizing() }
        )
        .onTapGesture(count: 2) { homeViewModel.resetFraction() }
        .accessibilityElement()
        .accessibilityLabel(Text("목록과 상세 비율"))
        .accessibilityValue(Text("목록 \(Int(homeViewModel.listFraction * 100))퍼센트"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: homeViewModel.nudge(by: 0.05)
            case .decrement: homeViewModel.nudge(by: -0.05)
            @unknown default: break
            }
        }
    }

    private static let spaceName = "innerHome"
}
