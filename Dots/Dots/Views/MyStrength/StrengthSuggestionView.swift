//
//  StrengthSuggestionView.swift
//  Dots
//
//  내 기록을 기기 안에서 분석해서 강점 후보를 보여주고, 고른 것을 버블에 추가한다.
//

import SwiftUI

@available(iOS 26.0, *)
struct StrengthSuggestionView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = StrengthSuggestionViewModel()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("내 기록은 이 기기 안에서만 읽어요. 밖으로 나가지 않아요.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                content

                Spacer(minLength: 0)
            }
            .padding(16)
            .navigationTitle("기록에서 찾은 강점")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                }
            }
            .task { await viewModel.analyze(using: dotsStore) }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.phase {
        case .idle, .loading:
            HStack(spacing: 12) {
                ProgressView()
                Text("기록을 읽고 있어요")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 120)
        case .failed(let message):
            VStack(spacing: 12) {
                Text(message)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                Button("다시 해보기") {
                    Task { await viewModel.analyze(using: dotsStore) }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 120)
        case .ready:
            if viewModel.insights.isEmpty {
                Text("새로 찾은 강점이 없어요. 기록이 더 쌓이면 다시 열어 보세요.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(viewModel.insights, id: \.name) { insight in
                            row(for: insight)
                        }
                    }
                }
            }
        }
    }

    private func row(for insight: StrengthSuggestion) -> some View {
        let added = viewModel.addedNames.contains(insight.name)
        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(insight.name)
                    .font(.headline)
                Text(insight.reason)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Button(added ? "추가됨" : "추가") {
                viewModel.add(insight, using: dotsStore)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color.theme.primary)
            .disabled(added)
        }
        .padding(16)
        .background(Color.theme.bgPrimary)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.theme.gray5, lineWidth: 1))
    }
}
