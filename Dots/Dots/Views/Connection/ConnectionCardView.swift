//
//  ConnectionCardView.swift
//  Dots
//
//  인맥 목록의 한 줄: 프로필, 이름, 회사·직무, 강점 일부.
//

import SwiftUI

struct ConnectionCardView: View {
    @ObservedObject var entity: NetworkingPersonEntity

    static let visibleStrengthCount = 2

    private var subtitle: String {
        [entity.company, entity.job]
            .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    private var strengths: [String] {
        (entity.strengthSet?.allObjects as? [StrengthEntity] ?? [])
            .compactMap(\.strengthName)
            .sorted { $0.localizedStandardCompare($1) == .orderedAscending }
    }

    var body: some View {
        HStack(spacing: 14) {
            ProfileAvatar(imageIndex: Int(entity.profileImageIndex), size: 56)

            VStack(alignment: .leading, spacing: 6) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { nameText; subtitleText }
                    VStack(alignment: .leading, spacing: 2) { nameText; subtitleText }
                }

                if !strengths.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(strengths.prefix(Self.visibleStrengthCount), id: \.self) { strength in
                            Text(strength)
                                .font(.caption)
                                .lineLimit(1)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(RoundedRectangle(cornerRadius: 4).fill(Color.theme.secondary))
                        }
                        if strengths.count > Self.visibleStrengthCount {
                            Text("+\(strengths.count - Self.visibleStrengthCount)")
                                .font(.caption)
                                .foregroundStyle(Color.theme.gray)
                        }
                    }
                    .foregroundStyle(Color.theme.text)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    private var nameText: some View {
        Text(entity.name ?? "")
            .font(.headline)
            .foregroundStyle(Color.theme.gray5Dark)
            .lineLimit(1)
    }

    @ViewBuilder
    private var subtitleText: some View {
        if !subtitle.isEmpty {
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Color.theme.text)
                .lineLimit(1)
        }
    }
}
