//
//  ContactPickerView.swift
//  Dots
//
//  연락처에서 인맥을 가져온다. 여러 명을 고르거나 전체를 한꺼번에 가져올 수 있고,
//  한 명만 고르면 인맥 추가 화면에서 강점을 붙이며 저장할 수도 있다.
//

import SwiftUI
import ContactsUI

struct ContactPickerView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @StateObject private var viewModel = ContactPickerViewModel()

    /// 가져오기를 마친 뒤 닫힐 때 부른다. true면 이어서 강점 자동 분류를 연다.
    var onFinished: (Bool) -> Void = { _ in }

    @State private var isShowingForm = false
    @State private var isShowingAccessPicker = false
    @State private var isConfirmingImport = false

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("연락처에서 가져오기")
                .navigationBarTitleDisplayMode(.inline)
                .searchable(text: $viewModel.searchText, prompt: "이름 검색")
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
                            isShowingForm = true
                        } label: {
                            Label("강점 붙이며 추가", systemImage: "chevron.forward")
                        }
                        .disabled(viewModel.singleSelectedID == nil)
                    }
                }
                .navigationDestination(isPresented: $isShowingForm) {
                    AddConnectionView(contactID: viewModel.singleSelectedID, showsCancel: false) {
                        dismiss()
                    }
                }
                .safeAreaInset(edge: .bottom) { bottomBar }
                .confirmationDialog(importDialogTitle, isPresented: $isConfirmingImport, titleVisibility: .visible) {
                    Button("가져오기") {
                        Task { await viewModel.importSelected(into: dotsStore) }
                    }
                    Button("취소", role: .cancel) { }
                } message: {
                    Text("이미 저장된 인맥은 건너뛰어요. 가져온 인맥의 강점은 나중에 인맥 상세에서 붙일 수 있어요.")
                }
                .alert(item: $viewModel.importSummary) { summary in
                    let message = Text("\(summary.imported)명을 가져왔고, 이미 저장된 \(summary.skipped)명은 건너뛰었어요.")
                    if #available(iOS 26.0, *), summary.imported > 0 {
                        return Alert(
                            title: Text("가져오기를 마쳤어요"),
                            message: message,
                            primaryButton: .default(Text("강점 자동 분류")) {
                                onFinished(true)
                                dismiss()
                            },
                            secondaryButton: .cancel(Text("나중에")) { dismiss() }
                        )
                    }
                    return Alert(
                        title: Text("가져오기를 마쳤어요"),
                        message: message,
                        dismissButton: .default(Text("확인")) { dismiss() }
                    )
                }
                .overlay {
                    if viewModel.isImporting {
                        ProgressView("가져오는 중")
                            .padding(24)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
        }
        .task { await viewModel.start() }
    }

    private var importDialogTitle: LocalizedStringKey {
        let count = viewModel.selectedCount == 0 ? viewModel.contacts.count : viewModel.selectedCount
        return "연락처 \(count)명을 가져올까요?"
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.access {
        case .unknown:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .denied:
            VStack(spacing: 12) {
                Text("연락처 접근이 꺼져 있어요.")
                    .foregroundStyle(Color.theme.gray)
                Button("설정에서 켜기") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .full, .limited:
            if viewModel.filteredContacts.isEmpty && !viewModel.isLoading {
                Text(viewModel.contacts.isEmpty ? "가져올 수 있는 연락처가 없어요." : "검색 결과가 없어요.")
                    .foregroundStyle(Color.theme.gray)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(viewModel.filteredContacts) { contact in
                    let isSelected = viewModel.isSelected(contact.id)
                    Button {
                        viewModel.toggle(contact.id)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? Color.theme.primary : Color.theme.disabled)
                                .imageScale(.large)
                            Text(contact.name)
                                .foregroundStyle(Color.theme.gray5Dark)
                            Spacer()
                        }
                        .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
                .listStyle(.plain)
            }
        }
    }

    // MARK: - 아래 막대

    @ViewBuilder
    private var bottomBar: some View {
        if viewModel.access == .full || viewModel.access == .limited {
            VStack(spacing: 10) {
                if #available(iOS 18.0, *), viewModel.access == .limited {
                    ContactAccessButton(queryString: viewModel.searchText) { _ in
                        Task { await viewModel.reload() }
                    }
                    Button("연락처 더 선택하기") {
                        isShowingAccessPicker = true
                    }
                    .contactAccessPicker(isPresented: $isShowingAccessPicker) { _ in
                        Task { await viewModel.reload() }
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        viewModel.toggleAllVisible()
                    } label: {
                        Text(viewModel.areAllVisibleSelected ? "전체 선택 해제" : "전체 선택")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(viewModel.filteredContacts.isEmpty)

                    Button {
                        isConfirmingImport = true
                    } label: {
                        Group {
                            if viewModel.selectedCount == 0 {
                                Text("전체 \(viewModel.contacts.count)명 가져오기")
                            } else {
                                Text("선택한 \(viewModel.selectedCount)명 가져오기")
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.theme.primary)
                    .disabled(viewModel.contacts.isEmpty || viewModel.isImporting)
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(.bar)
        }
    }
}

extension ConnectionImportSummary: Identifiable {
    var id: String { "\(imported)-\(skipped)" }
}
