//
//  StrengthPickerSheet.swift
//  Dots
//
//  인맥의 강점을 고른다. 저장된 강점에서 고르거나 새 이름을 바로 추가한다.
//  새 이름은 저장할 때 만들어지므로, 취소하면 아무것도 남지 않는다.
//

import SwiftUI

struct StrengthPickerSheet: View {
    @EnvironmentObject var dotsStore: DotsStore
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedStrength: [String]
    @State private var query = ""

    static let maxSelection = 6
    static let maxNameLength = 20

    private var trimmedQuery: String {
        String(query.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxNameLength))
    }

    private var savedNames: [String] {
        Array(Set(dotsStore.strength.compactMap(\.strengthName) + selectedStrength))
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    private var filteredNames: [String] {
        guard !trimmedQuery.isEmpty else { return savedNames }
        return savedNames.filter { $0.localizedCaseInsensitiveContains(trimmedQuery) }
    }

    private var canAddQuery: Bool {
        !trimmedQuery.isEmpty && !savedNames.contains(trimmedQuery) && !isFull
    }

    private var isFull: Bool { selectedStrength.count >= Self.maxSelection }

    var body: some View {
        NavigationStack {
            List {
                if !selectedStrength.isEmpty {
                    Section {
                        WrappingHStack(alignment: .leading) {
                            ForEach(selectedStrength, id: \.self) { name in
                                StrengthChip(title: name) { toggle(name) }
                            }
                        }
                        .padding(.vertical, 4)
                    } header: {
                        Text("선택한 강점")
                    } footer: {
                        Text("\(selectedStrength.count)/\(Self.maxSelection)")
                    }
                }

                if canAddQuery {
                    Section {
                        Button {
                            toggle(trimmedQuery)
                            query = ""
                        } label: {
                            Label("“\(trimmedQuery)” 추가", systemImage: "plus.circle.fill")
                        }
                    }
                }

                Section {
                    ForEach(filteredNames, id: \.self) { name in
                        let isSelected = selectedStrength.contains(name)
                        Button {
                            toggle(name)
                        } label: {
                            HStack {
                                Text(name)
                                    .foregroundStyle(Color.theme.gray5Dark)
                                Spacer()
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.theme.primary)
                                }
                            }
                        }
                        .disabled(!isSelected && isFull)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                } header: {
                    Text("저장된 강점")
                } footer: {
                    if isFull {
                        Text("강점은 6개까지 고를 수 있어요.")
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "강점 검색 또는 새로 입력")
            .onSubmit(of: .search) {
                if canAddQuery {
                    toggle(trimmedQuery)
                    query = ""
                }
            }
            .navigationTitle("강점 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("완료", systemImage: "checkmark")
                    }
                }
            }
        }
    }

    private func toggle(_ name: String) {
        if let index = selectedStrength.firstIndex(of: name) {
            selectedStrength.remove(at: index)
        } else if !isFull {
            selectedStrength.append(name)
        }
    }
}
