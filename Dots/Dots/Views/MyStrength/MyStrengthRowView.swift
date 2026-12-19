//
//  MyStrengthRowView.swift
//  Dots
//
//  내 강점 한 줄: 레벨 그림, 이름, 기록 수.
//

import SwiftUI

struct MyStrengthRowView: View {
    @ObservedObject var entity: MyStrengthEntity

    private var level: StrengthLevel { StrengthLevel(level: entity.strengthLevel) }
    private var noteCount: Int { entity.notes?.count ?? 0 }

    var body: some View {
        HStack(spacing: 12) {
            Image(level.rawValue)
                .resizable()
                .scaledToFit()
                .frame(width: 36, height: 36)
                .accessibilityHidden(true)

            Text(entity.ownStrength?.strengthName ?? "")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.theme.gray5Dark)
                .lineLimit(2)

            if noteCount > 0 {
                Text("\(noteCount)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.theme.text)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 4).fill(Color.theme.secondary))
                    .accessibilityLabel(Text("기록 \(noteCount)개"))
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(level.title))
    }
}
