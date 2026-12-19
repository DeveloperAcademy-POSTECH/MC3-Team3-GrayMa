//
//  RelatedPersonView.swift
//  Dots
//
//  같은 강점을 가진 인맥 한 명. 누르면 그 인맥의 상세로 간다.
//

import SwiftUI

struct RelatedPersonView: View {
    @ObservedObject var entity: NetworkingPersonEntity

    var body: some View {
        NavigationLink {
            ConnectionDetailView(person: entity)
        } label: {
            VStack(spacing: 6) {
                ProfileAvatar(imageIndex: Int(entity.profileImageIndex), size: 64)
                    .padding(4)
                    .background(
                        Circle().fill(LinearGradient(
                            colors: [Color(red: 0.87, green: 0.29, blue: 0.28), Color(red: 0.96, green: 0.93, blue: 0.86)],
                            startPoint: .top, endPoint: .bottom))
                    )
                Text(entity.name ?? "")
                    .font(.caption)
                    .foregroundStyle(Color.theme.text)
                    .lineLimit(1)
            }
            .frame(width: 80)
        }
        .buttonStyle(.plain)
    }
}
