//
//  MyStrengthView.swift
//  Dots
//
//  Created by 김다빈 on 2023/07/19.
//

import SwiftUI

/// 접힌 화면의 내 강점 탭. 목록을 고르면 상세로 넘어간다.
struct MyStrengthView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @StateObject private var viewModel = MyStrengthViewModel()

    var body: some View {
        NavigationSplitView {
            MyStrengthListPane(viewModel: viewModel, rowStyle: .selection)
        } detail: {
            NavigationStack {
                if let strength = viewModel.strength(for: viewModel.selection, in: dotsStore.myStrength) {
                    MyStrengthDetailView(myStrengthEntity: strength)
                        .id(strength.objectID)
                } else {
                    EmptyStateView(title: "강점을 선택하세요",
                                   message: "목록에서 강점을 고르면 기록과 같은 강점을 가진 인맥을 볼 수 있어요.",
                                   systemImage: "circle.hexagongrid")
                }
            }
        }
        .tint(Color.theme.primary)
    }
}
