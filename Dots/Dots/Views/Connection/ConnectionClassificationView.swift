//
//  ConnectionClassificationView.swift
//  Dots
//
//  강점이 없는 인맥에 강점을 자동으로 붙인다. 정해진 결과는 사용자가 확인하고, 고른 것만 적용한다.
//

import SwiftUI

@available(iOS 26.0, *)
struct ConnectionClassificationView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = ConnectionClassificationViewModel()

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("강점 자동 분류")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            viewModel.cancel()
                            dismiss()
                        } label: {
                            Label("닫기", systemImage: "xmark")
                        }
                    }
                }
        }
        .task { viewModel.start(using: dotsStore) }
    }

    @ViewBuilder
    private var content: some View {
        if let summary = viewModel.appliedSummary {
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(Color.theme.alertGreen)
                Text("\(summary.updatedConnections)명에게 강점 \(summary.addedStrengths)개를 붙였어요")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                Button("완료") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.theme.primary)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            switch viewModel.phase {
            case .idle:
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            case .running(let done, let total):
                VStack(spacing: 12) {
                    ProgressView(value: total == 0 ? nil : Double(done), total: Double(max(total, 1)))
                        .frame(maxWidth: 240)
                    Text(total == 0 ? "인맥을 살펴보고 있어요" : "\(done)/\(total)명 살펴봤어요")
                        .font(.subheadline)
                        .foregroundStyle(Color.theme.gray)
                    Text("회사와 직무만 이 기기 안에서 읽어요.")
                        .font(.footnote)
                        .foregroundStyle(Color.theme.gray)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed(let message):
                VStack(spacing: 12) {
                    Text(message)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.theme.gray)
                    Button("다시 해보기") { viewModel.start(using: dotsStore) }
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .ready:
                if viewModel.proposals.isEmpty {
                    EmptyStateView(title: "붙일 강점이 없어요",
                                   message: "직무가 적힌 인맥이 없거나, 이미 모두 강점이 있어요.",
                                   systemImage: "checkmark.circle")
                } else {
                    proposalList
                }
            }
        }
    }

    private var proposalList: some View {
        List {
            Section {
                ForEach($viewModel.proposals) { $proposal in
                    Toggle(isOn: $proposal.isIncluded) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(proposal.name)
                                .font(.headline)
                            if !proposal.subtitle.isEmpty {
                                Text(proposal.subtitle)
                                    .font(.subheadline)
                                    .foregroundStyle(Color.theme.text)
                            }
                            WrappingHStack(alignment: .leading) {
                                ForEach(proposal.strengths, id: \.self) { strength in
                                    StrengthChip(title: strength)
                                }
                            }
                        }
                    }
                    .tint(Color.theme.primary)
                }
            } footer: {
                if viewModel.skippedCount > 0 {
                    Text("직무 정보가 부족한 \(viewModel.skippedCount)명은 건너뛰었어요.")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            HStack(spacing: 12) {
                Button {
                    viewModel.toggleAll()
                } label: {
                    Text(viewModel.proposals.allSatisfy(\.isIncluded) ? "전체 선택 해제" : "전체 선택")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    viewModel.apply(to: dotsStore)
                } label: {
                    Text("선택한 \(viewModel.includedCount)명에게 적용")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.theme.primary)
                .disabled(viewModel.includedCount == 0)
            }
            .padding()
            .background(.bar)
        }
    }
}
