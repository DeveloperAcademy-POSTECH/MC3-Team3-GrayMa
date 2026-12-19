//
//  MyStrengthListPane.swift
//  Dots
//
//  강점 버블과 내 강점 목록. 접힌 화면의 분할 보기와 펼친 화면의 왼쪽 절반이 같이 쓴다.
//

import CoreData
import SwiftUI

struct MyStrengthListPane: View {
    enum RowStyle {
        /// NavigationSplitView 사이드바: 고른 강점이 오른쪽 칸에 열린다.
        case selection
        /// 펼친 화면 왼쪽 절반: 고른 강점이 같은 칸 안으로 밀려 들어온다.
        case push
    }

    @EnvironmentObject var dotsStore: DotsStore
    @ObservedObject var viewModel: MyStrengthViewModel

    var rowStyle: RowStyle = .selection
    var bubbleHeight: CGFloat = 260

    var body: some View {
        let strengths = viewModel.sortedStrengths(dotsStore.myStrength)

        List(selection: rowStyle == .selection ? $viewModel.selection : .constant(nil)) {
            Section {
                bubbles
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets())
            }

            Section {
                if strengths.isEmpty {
                    Button {
                        viewModel.isAddingStrength = true
                    } label: {
                        Label("첫 강점을 추가해 보세요", systemImage: "plus.circle")
                    }
                } else {
                    ForEach(strengths, id: \.objectID) { strength in
                        row(for: strength)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    viewModel.strengthPendingDeletion = strength
                                } label: {
                                    Label("삭제", systemImage: "trash")
                                }
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    viewModel.strengthPendingDeletion = strength
                                } label: {
                                    Label("삭제", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("내 강점")
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if #available(iOS 26.0, *) {
                    Button {
                        viewModel.isFindingStrengths = true
                    } label: {
                        Label("기록에서 강점 찾기", systemImage: "sparkles")
                    }
                }
                Button {
                    viewModel.isAddingStrength = true
                } label: {
                    Label("강점 추가", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $viewModel.isAddingStrength) {
            AddStrengthFlowView()
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $viewModel.isFindingStrengths) {
            if #available(iOS 26.0, *) {
                StrengthSuggestionView()
            }
        }
        .confirmationDialog(
            "이 강점을 삭제할까요?",
            isPresented: Binding(
                get: { viewModel.strengthPendingDeletion != nil },
                set: { if !$0 { viewModel.strengthPendingDeletion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("삭제", role: .destructive) { viewModel.confirmDeletion(in: dotsStore) }
        } message: {
            Text("강점과 강점 기록이 모두 삭제돼요.")
        }
    }

    @ViewBuilder
    private func row(for strength: MyStrengthEntity) -> some View {
        switch rowStyle {
        case .selection:
            MyStrengthRowView(entity: strength)
                .tag(strength.objectID)
        case .push:
            NavigationLink(value: strength.objectID) {
                MyStrengthRowView(entity: strength)
            }
        }
    }

    private var bubbles: some View {
        let bubbleStrengths = viewModel.bubbleStrengths(dotsStore.myStrength)

        return GeometryReader { geometry in
            // 기본 버블 묶음은 대략 340×260 안에 들어간다. 공간이 넓으면 그만큼 키운다.
            let scale = min(max(min(geometry.size.width / 340, geometry.size.height / 260), 1), 2.2)
            Group {
                if bubbleStrengths.isEmpty {
                    Image("myStrengthVisual_none")
                        .resizable()
                        .scaledToFit()
                        .padding(40)
                        .scaleEffect(viewModel.isBubblePulsing ? 1.07 : 1.0)
                        .accessibilityHidden(true)
                } else {
                    StrengthBubbleView(isTapped: .constant(viewModel.isBubblePulsing),
                                       myStrength: bubbleStrengths,
                                       scale: scale)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text("가장 강한 강점: \(bubbleStrengths.compactMap { $0.ownStrength?.strengthName }.formatted(.list(type: .and)))"))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .frame(height: bubbleHeight)
        .contentShape(Rectangle())
        .onTapGesture { viewModel.pulseBubbles() }
    }
}
