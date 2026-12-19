//
//  AddConnectionView.swift
//  Dots
//
//  인맥 추가와 편집 화면. 시스템 Form을 써서 화면 폭, 안전 영역, 글자 크기에 맞춰 늘어난다.
//

import SwiftUI

struct AddConnectionView: View {
    private enum Field: Hashable {
        case name, company, job, phone, email, link
    }

    @EnvironmentObject var dotsStore: DotsStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: AddConnectionViewModel
    @FocusState private var focusedField: Field?

    /// 연락처 선택 화면에서 밀려 들어오면 뒤로 가기가 있으므로 취소 버튼을 숨긴다.
    private let showsCancel: Bool
    private let onSaved: () -> Void

    init(mode: AddConnectionViewModel.Mode = .add,
         contactID: String? = nil,
         showsCancel: Bool = true,
         onSaved: @escaping () -> Void = {}) {
        _viewModel = StateObject(wrappedValue: AddConnectionViewModel(mode: mode, contactID: contactID))
        self.showsCancel = showsCancel
        self.onSaved = onSaved
    }

    var body: some View {
        Form {
            Section {
                profileImagePicker
            } header: {
                Text("프로필 이미지")
            }

            Section {
                TextField("이름", text: $viewModel.name)
                    .textContentType(.name)
                    .focused($focusedField, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .company }
            } header: {
                requiredHeader("이름")
            } footer: {
                errorText(viewModel.nameError, showing: viewModel.showsErrors)
            }

            Section {
                TextField("회사 이름", text: $viewModel.company)
                    .textContentType(.organizationName)
                    .focused($focusedField, equals: .company)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .job }
                if focusedField == .company {
                    suggestionChips(viewModel.companySuggestions(from: dotsStore.networkingPeople)) { viewModel.company = $0 }
                }
            } header: {
                Text("회사")
            }

            Section {
                TextField("예) 프로덕트 디자이너", text: $viewModel.job)
                    .textContentType(.jobTitle)
                    .focused($focusedField, equals: .job)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .phone }
                if focusedField == .job {
                    suggestionChips(viewModel.jobSuggestions(from: dotsStore.networkingPeople)) { viewModel.job = $0 }
                }
            } header: {
                requiredHeader("직무")
            } footer: {
                errorText(viewModel.jobError, showing: viewModel.showsErrors)
            }

            Section {
                LabeledContent("전화") {
                    TextField("010-0000-0000", text: $viewModel.phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                        .focused($focusedField, equals: .phone)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("이메일") {
                    TextField("name@example.com", text: $viewModel.email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .email)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("LinkedIn") {
                    TextField("linkedin.com/in/…", text: $viewModel.link)
                        .keyboardType(.URL)
                        .textContentType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .link)
                        .multilineTextAlignment(.trailing)
                }
            } header: {
                Text("연락처")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    errorText(viewModel.phoneError, showing: viewModel.showsErrors || focusedField != .phone)
                    errorText(viewModel.emailError, showing: viewModel.showsErrors || focusedField != .email)
                    errorText(viewModel.linkError, showing: viewModel.showsErrors || focusedField != .link)
                }
            }

            Section {
                if !viewModel.strengths.isEmpty {
                    WrappingHStack(alignment: .leading) {
                        ForEach(viewModel.strengths, id: \.self) { strength in
                            StrengthChip(title: strength) { viewModel.removeStrength(strength) }
                        }
                    }
                    .padding(.vertical, 4)
                }
                Button {
                    viewModel.isPickingStrengths = true
                } label: {
                    Label("강점 선택", systemImage: "plus.circle")
                }
            } header: {
                requiredHeader("강점")
            } footer: {
                if viewModel.showsErrors, let error = viewModel.strengthError {
                    Text(error).foregroundStyle(Color.theme.primary)
                } else {
                    Text("강점은 6개까지 저장할 수 있어요.")
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsCancel {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("취소", systemImage: "xmark")
                    }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    if viewModel.save(in: dotsStore) {
                        onSaved()
                        dismiss()
                    }
                } label: {
                    Label("저장", systemImage: "checkmark")
                }
            }
        }
        .onChange(of: focusedField) { field in
            if field != .phone { viewModel.formatPhone() }
        }
        .sheet(isPresented: $viewModel.isPickingStrengths) {
            StrengthPickerSheet(selectedStrength: $viewModel.strengths)
        }
    }

    // MARK: - 부분 화면

    private var profileImagePicker: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { profileImageButtons }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) { profileImageButtons }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private var profileImageButtons: some View {
        ForEach(Array(AddConnectionViewModel.profileImageRange), id: \.self) { index in
            let isSelected = viewModel.profileImageIndex == index
            Button {
                viewModel.profileImageIndex = index
            } label: {
                ProfileAvatar(imageIndex: index, size: 56)
                    .overlay(
                        Circle().strokeBorder(isSelected ? Color.theme.primary : .clear, lineWidth: 3)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("프로필 이미지 \(index)"))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        }
    }

    private func requiredHeader(_ title: LocalizedStringKey) -> some View {
        HStack(spacing: 2) {
            Text(title)
            Text(verbatim: "*").foregroundStyle(Color.theme.primary)
                .accessibilityLabel(Text("필수"))
        }
    }

    @ViewBuilder
    private func errorText(_ error: LocalizedStringKey?, showing: Bool) -> some View {
        if showing, let error {
            Text(error).foregroundStyle(Color.theme.primary)
        }
    }

    private func suggestionChips(_ items: [String], pick: @escaping (String) -> Void) -> some View {
        Group {
            if !items.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(items, id: \.self) { item in
                            Button(item) { pick(item) }
                                .buttonStyle(.bordered)
                                .tint(Color.theme.text)
                        }
                    }
                }
            }
        }
    }
}

/// 기본 프로필 그림 1~5번.
struct ProfileAvatar: View {
    let imageIndex: Int
    var size: CGFloat = 64

    var body: some View {
        Image("user_default_profile \(min(max(imageIndex, 1), 5))")
            .resizable()
            .scaledToFit()
            .background(Circle().fill(Color.theme.secondary))
            .clipShape(Circle())
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// 지울 수 있는 강점 칩.
struct StrengthChip: View {
    let title: String
    var onRemove: (() -> Void)?

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .lineLimit(1)
            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.theme.disabled)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("\(title) 지우기"))
            }
        }
        .font(.callout)
        .foregroundStyle(Color.theme.text)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Capsule().fill(Color.theme.secondary))
    }
}
