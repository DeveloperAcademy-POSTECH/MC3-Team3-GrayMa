//
//  StrengthLevelPicker.swift
//  Dots
//
//  강점 레벨 세 가지 중 하나를 고른다. 화면 폭에 따라 간격이 늘어난다.
//

import SwiftUI

struct StrengthLevelPicker: View {
    @Binding var selection: StrengthLevel

    var body: some View {
        HStack(spacing: 0) {
            ForEach(StrengthLevel.allCases, id: \.self) { level in
                let isSelected = level == selection
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selection = level }
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    VStack(spacing: 8) {
                        Image(level.rawValue)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 64, height: 64)
                            .padding(8)
                            .overlay(Circle().strokeBorder(isSelected ? Color.theme.primary : .clear, lineWidth: 3))
                            .scaleEffect(isSelected ? 1.05 : 1)
                        Text(level.title)
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? Color.theme.gray5Dark : Color.theme.text)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(level.title))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}
