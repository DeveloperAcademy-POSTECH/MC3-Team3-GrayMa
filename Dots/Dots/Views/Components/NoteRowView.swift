//
//  NoteRowView.swift
//  Dots
//
//  기록 한 줄: 첫 줄은 제목, 다음 줄은 날짜와 미리보기.
//

import SwiftUI

struct NoteRowView: View {
    let content: String
    let date: Date?

    private var lines: [Substring] {
        content.split(separator: "\n", omittingEmptySubsequences: true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let first = lines.first {
                Text(first)
                    .font(.headline)
                    .foregroundStyle(Color.theme.gray5Dark)
                    .lineLimit(1)
            } else {
                Text("제목 없음")
                    .font(.headline)
                    .foregroundStyle(Color.theme.gray)
            }

            HStack(spacing: 8) {
                if let date {
                    NoteDateText(date: date)
                }
                if lines.count > 1 {
                    Text(lines[1])
                        .lineLimit(1)
                }
            }
            .font(.subheadline)
            .foregroundStyle(Color.theme.text)
        }
        .padding(.vertical, 4)
    }
}

/// 오늘이면 시각, 어제면 "어제", 그보다 전이면 날짜. 형식은 기기 언어와 지역을 따른다.
struct NoteDateText: View {
    let date: Date

    var body: some View {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            Text(date, style: .time)
        } else if calendar.isDateInYesterday(date) {
            Text("어제")
        } else {
            Text(date.formatted(date: .numeric, time: .omitted))
        }
    }
}
