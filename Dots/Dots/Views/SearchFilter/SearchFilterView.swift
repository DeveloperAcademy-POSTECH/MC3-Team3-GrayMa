//
//  SearchFilterView.swift
//  Dots
//
//  회사, 직무, 강점으로 인맥 목록을 거른다. 값은 저장된 인맥에서 가져온다.
//

import SwiftUI

struct SearchFilterView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @EnvironmentObject var filterViewModel: SearchFilterViewModel

    @Binding var isFilterd: Bool
    @Binding var isFilterSheetOn: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    picker(LocalizedStringResource("filter.company", defaultValue: "회사", comment: "Filter picker label: one company."), selection: $filterViewModel.companyName,
                           options: unique(dotsStore.networkingPeople.compactMap(\.company)))
                    picker(LocalizedStringResource("filter.job", defaultValue: "직무", comment: "Filter picker label: one job title."), selection: $filterViewModel.jobName,
                           options: unique(dotsStore.networkingPeople.compactMap(\.job)))
                    picker(LocalizedStringResource("filter.strength", defaultValue: "강점", comment: "Filter picker label: one strength."), selection: $filterViewModel.strengthName,
                           options: unique(dotsStore.strength.compactMap(\.strengthName)))
                } footer: {
                    Text("고른 조건을 모두 만족하는 인맥만 보여줘요.")
                }

                Section {
                    Button("조건 모두 지우기", role: .destructive) {
                        filterViewModel.companyName = ""
                        filterViewModel.jobName = ""
                        filterViewModel.strengthName = ""
                    }
                    .disabled(!hasAnyCondition)
                }
            }
            .navigationTitle("필터")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        isFilterd = hasAnyCondition
                        isFilterSheetOn = false
                    } label: {
                        Label("적용", systemImage: "checkmark")
                    }
                }
            }
        }
    }

    private var hasAnyCondition: Bool {
        !filterViewModel.companyName.isEmpty || !filterViewModel.jobName.isEmpty || !filterViewModel.strengthName.isEmpty
    }

    private func picker(_ title: LocalizedStringResource, selection: Binding<String>, options: [String]) -> some View {
        Picker(selection: selection) {
            Text("모두").tag("")
            ForEach(options, id: \.self) { option in
                Text(option).tag(option)
            }
        } label: {
            Text(title)
        }
    }

    private func unique(_ values: [String]) -> [String] {
        Array(Set(values.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }))
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }
}
