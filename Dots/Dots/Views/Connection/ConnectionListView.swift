//
//  ConnectionListView.swift
//  Dots
//
//  인맥 목록. 접힌 화면에서는 목록만, 펼친 화면에서는 목록과 상세를 나란히 보여준다.
//

import CoreData
import SwiftUI

/// 접힌 화면의 인맥 관리 탭. 목록을 고르면 상세로 넘어간다.
struct ConnectionListView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @StateObject private var viewModel = ConnectionListViewModel()

    /// 홈 화면 퀵 액션에서 바로 열 수 있도록 밖에서 받는다.
    @Binding var isPickingContact: Bool
    @Binding var isAddingConnection: Bool

    var body: some View {
        NavigationSplitView {
            ConnectionListPane(viewModel: viewModel,
                               isPickingContact: $isPickingContact,
                               isAddingConnection: $isAddingConnection)
        } detail: {
            NavigationStack {
                if let person = viewModel.person(for: viewModel.selection, in: dotsStore.networkingPeople) {
                    ConnectionDetailView(person: person)
                        .id(person.objectID)
                } else {
                    EmptyStateView(title: "인맥을 선택하세요",
                                   message: "목록에서 인맥을 고르면 강점과 기록을 볼 수 있어요.",
                                   systemImage: "person.2")
                }
            }
        }
        .tint(Color.theme.primary)
    }
}

/// 인맥 목록, 검색, 필터, 추가, 삭제. 접힌 화면의 사이드바와 펼친 화면의 가운데 칸이 같이 쓴다.
struct ConnectionListPane: View {
    @EnvironmentObject var dotsStore: DotsStore
    @EnvironmentObject var filterViewModel: SearchFilterViewModel
    @ObservedObject var viewModel: ConnectionListViewModel

    @Binding var isPickingContact: Bool
    @Binding var isAddingConnection: Bool

    /// 값이 있으면 줄을 누를 때 이 함수를 부른다(펼친 화면). 없으면 목록 선택을 쓴다(분할 보기).
    var onSelect: ((NetworkingPersonEntity) -> Void)?
    var highlightedID: NSManagedObjectID?

    var body: some View {
        let people = viewModel.visiblePeople(dotsStore.networkingPeople, filter: filterViewModel)

        List(selection: onSelect == nil ? $viewModel.selection : .constant(nil)) {
            ForEach(people, id: \.objectID) { person in
                row(for: person)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            viewModel.personPendingDeletion = person
                        } label: {
                            Label("삭제", systemImage: "trash")
                        }
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            viewModel.personPendingDeletion = person
                        } label: {
                            Label("삭제", systemImage: "trash")
                        }
                    }
            }
        }
        .listStyle(.plain)
        .overlay {
            if people.isEmpty {
                emptyList
            }
        }
        .navigationTitle("인맥 관리")
        .searchable(text: $viewModel.searchText, prompt: "이름 검색")
        .searchSuggestions {
            if viewModel.searchText.isEmpty {
                ForEach(viewModel.recentSearches, id: \.self) { recent in
                    Label(recent, systemImage: "clock.arrow.circlepath")
                        .searchCompletion(recent)
                }
            }
        }
        .onSubmit(of: .search) { viewModel.saveRecentSearch() }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    viewModel.isShowingFilter = true
                } label: {
                    Label("필터",
                          systemImage: viewModel.isFilterApplied
                              ? "line.3.horizontal.decrease.circle.fill"
                              : "line.3.horizontal.decrease.circle")
                }

                Menu {
                    Button {
                        isPickingContact = true
                    } label: {
                        Label("연락처에서 가져오기", systemImage: "person.crop.circle.badge.plus")
                    }
                    Button {
                        isAddingConnection = true
                    } label: {
                        Label("새로 입력하기", systemImage: "square.and.pencil")
                    }
                    if #available(iOS 26.0, *), !dotsStore.connectionsWithoutStrengths.isEmpty {
                        Divider()
                        Button {
                            viewModel.isClassifying = true
                        } label: {
                            Label("강점 자동 분류", systemImage: "sparkles")
                        }
                    }
                } label: {
                    Label("인맥 추가", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isPickingContact, onDismiss: {
            if viewModel.shouldClassifyAfterImport {
                viewModel.shouldClassifyAfterImport = false
                viewModel.isClassifying = true
            }
        }) {
            ContactPickerView { wantsClassification in
                viewModel.shouldClassifyAfterImport = wantsClassification
            }
        }
        .sheet(isPresented: $viewModel.isClassifying) {
            if #available(iOS 26.0, *) {
                ConnectionClassificationView()
            }
        }
        .sheet(isPresented: $isAddingConnection) {
            NavigationStack { AddConnectionView() }
        }
        .sheet(isPresented: $viewModel.isShowingFilter) {
            SearchFilterView(isFilterd: $viewModel.isFilterApplied, isFilterSheetOn: $viewModel.isShowingFilter)
        }
        .confirmationDialog(
            "인맥을 삭제할까요?",
            isPresented: Binding(
                get: { viewModel.personPendingDeletion != nil },
                set: { if !$0 { viewModel.personPendingDeletion = nil } }
            ),
            titleVisibility: .visible,
            presenting: viewModel.personPendingDeletion
        ) { _ in
            Button("삭제", role: .destructive) { viewModel.confirmDeletion(in: dotsStore) }
        } message: { person in
            Text("\(person.name ?? "") 님과 관련된 기록이 모두 삭제돼요.")
        }
    }

    @ViewBuilder
    private func row(for person: NetworkingPersonEntity) -> some View {
        if let onSelect {
            let isHighlighted = highlightedID == person.objectID
            Button {
                onSelect(person)
            } label: {
                ConnectionCardView(entity: person)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowBackground(isHighlighted ? Color.theme.secondary : Color.clear)
            .accessibilityAddTraits(isHighlighted ? .isSelected : [])
        } else {
            ConnectionCardView(entity: person)
                .tag(person.objectID)
        }
    }

    @ViewBuilder
    private var emptyList: some View {
        if dotsStore.networkingPeople.isEmpty {
            EmptyStateView(title: "저장된 인맥이 없어요",
                           message: "오른쪽 위의 추가 버튼으로 첫 인맥을 저장해 보세요.",
                           systemImage: "person.badge.plus")
        } else {
            EmptyStateView(title: "검색 결과가 없어요",
                           message: "다른 이름이나 필터로 찾아보세요.",
                           systemImage: "magnifyingglass")
        }
    }
}

/// 빈 화면 안내. iOS 16에서도 쓰려고 ContentUnavailableView 대신 직접 그린다.
struct EmptyStateView: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let systemImage: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.largeTitle)
                .foregroundStyle(Color.theme.gray)
            Text(title)
                .font(.headline)
                .foregroundStyle(Color.theme.gray5Dark)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Color.theme.gray)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
