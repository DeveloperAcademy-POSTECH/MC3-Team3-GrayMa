//
//  AddStrengthFlowView.swift
//  Dots
//
//  내 강점 추가. 1단계 이름, 2단계 레벨.
//

import SwiftUI

struct AddStrengthFlowView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = AddStrengthViewModel()
    @FocusState private var isNameFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("예) 디자인 시스템", text: $viewModel.name)
                            .focused($isNameFocused)
                            .submitLabel(.next)
                            .onSubmit { _ = viewModel.proceed(in: dotsStore) }
                        Text("\(viewModel.name.count)/\(AddStrengthViewModel.maxNameLength)")
                            .font(.footnote.monospacedDigit())
                            .foregroundStyle(Color.theme.gray)
                    }
                } header: {
                    Text("강점 이름")
                } footer: {
                    if viewModel.isDuplicate {
                        Text("이미 내 강점에 있는 이름이에요.")
                            .foregroundStyle(Color.theme.primary)
                    }
                }

                let suggestions = viewModel.suggestions(in: dotsStore)
                if !suggestions.isEmpty {
                    Section {
                        ForEach(suggestions, id: \.self) { suggestion in
                            Button {
                                viewModel.name = suggestion
                            } label: {
                                HStack {
                                    Text(suggestion)
                                        .foregroundStyle(Color.theme.gray5Dark)
                                    Spacer()
                                    if viewModel.trimmedName == suggestion {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(Color.theme.primary)
                                    }
                                }
                            }
                        }
                    } header: {
                        Text("저장된 강점")
                    }
                }
            }
            .navigationTitle("강점 추가")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("취소", systemImage: "xmark")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        _ = viewModel.proceed(in: dotsStore)
                    } label: {
                        Label("다음", systemImage: "chevron.forward")
                    }
                    .disabled(!viewModel.canProceed)
                }
            }
            .navigationDestination(isPresented: $viewModel.isChoosingLevel) {
                levelStep
            }
            .onAppear { isNameFocused = true }
        }
    }

    private var levelStep: some View {
        VStack(spacing: 24) {
            Text(viewModel.trimmedName)
                .font(.title3.bold())
                .foregroundStyle(Color.theme.gray5Dark)
            StrengthLevelPicker(selection: $viewModel.level)
            Spacer()
        }
        .padding()
        .navigationTitle("레벨 선택")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    viewModel.save(in: dotsStore)
                    dismiss()
                } label: {
                    Label("저장", systemImage: "checkmark")
                }
            }
        }
    }
}
