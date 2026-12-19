//
//  ContactPickerView.swift
//  Dots
//
//  연락처에서 한 사람을 골라 인맥 추가 화면으로 넘긴다.
//

import SwiftUI
import ContactsUI

struct ContactPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @StateObject private var viewModel = ContactPickerViewModel()

    @State private var selectedID: String?
    @State private var isShowingForm = false
    @State private var isShowingAccessPicker = false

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
                            Label("다음", systemImage: "chevron.forward")
                        }
                        .disabled(selectedID == nil)
                    }
                }
                .navigationDestination(isPresented: $isShowingForm) {
                    AddConnectionView(contactID: selectedID, showsCancel: false) {
                        dismiss()
                    }
                }
                .safeAreaInset(edge: .bottom) { limitedAccessFooter }
        }
        .task { await viewModel.start() }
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
                    Button {
                        selectedID = contact.id
                    } label: {
                        HStack {
                            Text(contact.name)
                                .foregroundStyle(Color.theme.gray5Dark)
                            Spacer()
                            if selectedID == contact.id {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.theme.primary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .accessibilityAddTraits(selectedID == contact.id ? .isSelected : [])
                }
                .listStyle(.plain)
            }
        }
    }

    // 일부 연락처만 허용한 경우, 앱을 나가지 않고 더 고를 수 있게 한다.
    @ViewBuilder
    private var limitedAccessFooter: some View {
        if #available(iOS 18.0, *), viewModel.access == .limited {
            VStack(spacing: 8) {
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
            .padding()
            .frame(maxWidth: .infinity)
            .background(.bar)
        }
    }
}
