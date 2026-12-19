//
//  ChangeLevelView.swift
//  Dots
//
//  강점의 레벨을 바꾼다.
//

import SwiftUI

struct ChangeLevelView: View {
    @EnvironmentObject var dotsStore: DotsStore
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedLevel: Int
    let strengthName: String

    private var levelBinding: Binding<StrengthLevel> {
        Binding(
            get: { StrengthLevel(level: Int16(selectedLevel)) },
            set: { selectedLevel = StrengthLevel.allCases.firstIndex(of: $0) ?? 0 }
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                StrengthLevelPicker(selection: levelBinding)
                Spacer()
            }
            .padding()
            .navigationTitle("레벨 변경")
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
                        dotsStore.changeLevel(strengthLevel: Int16(selectedLevel), strengthName: strengthName)
                        dismiss()
                    } label: {
                        Label("저장", systemImage: "checkmark")
                    }
                }
            }
        }
    }
}
