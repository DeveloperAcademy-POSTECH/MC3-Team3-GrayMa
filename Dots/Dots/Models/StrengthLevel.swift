//
//  StrengthLevel.swift
//  Dots
//
//  Created by 정승균 on 2023/07/27.
//

import Foundation

enum StrengthLevel: String, CaseIterable {
    case weakDot
    case moderateDot
    case strongDot
    
    var ballSize: CGFloat {
        switch self {
        case .weakDot:
            return 70
        case .moderateDot:
            return 85
        case .strongDot:
            return 100
        }
    }
    /// 화면과 VoiceOver에 쓰는 레벨 이름.
    var title: LocalizedStringResource {
        switch self {
        case .weakDot: return "약함"
        case .moderateDot: return "보통"
        case .strongDot: return "강함"
        }
    }

    /// Core Data에 저장된 레벨 값(0...2)을 안전하게 바꾼다. 범위를 벗어나면 가장 가까운 값.
    init(level: Int16) {
        let index = min(max(Int(level), 0), StrengthLevel.allCases.count - 1)
        self = StrengthLevel.allCases[index]
    }

    var size: CGFloat { return 76 }
    var sizeSmall: CGFloat { return 36 }
}
