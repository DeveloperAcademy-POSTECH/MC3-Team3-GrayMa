//
//  QuickActionService.swift
//  Dots
//
//  Created by Jae Ho Yoon on 7/31/23.
//  퀵 액션 정의

import UIKit

enum QuickActionType: String {
    case newContact = "newContact"
    case fromContact = "fromContact"
}

enum QuickAction: Equatable {
    case newContact
    case fromContact
    
    init?(shortcutItem: UIApplicationShortcutItem) {
        guard let type = QuickActionType(rawValue: shortcutItem.type) else {
            return nil
        }
        
        switch type {
        case .newContact:
            self = .newContact
        case .fromContact:
            self = .fromContact
        }
    }
}

class QuickActionService: ObservableObject {
    static let shared = QuickActionService()
    
    @Published var action: QuickAction?
}
