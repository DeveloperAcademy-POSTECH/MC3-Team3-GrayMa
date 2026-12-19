//
//  MainTabView.swift
//  Dots
//
//  Created by 김다빈 on 2023/07/17.
//

import SwiftUI

enum MainTab {
    case myStrength
    case searchConnection
}

/// 좁은 화면(접힌 Duo, 일반 iPhone)은 탭 두 개, 넓은 화면(펼친 Duo)은 버블과 인맥을 한 화면에 보여준다.
/// 탭 바는 시스템 위치를 그대로 쓴다. iPhone Duo에서는 시스템이 옆으로 옮긴다.
struct MainTabView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State var selection: MainTab = .myStrength
    @State var newContact: Bool = false
    @State var fromContact: Bool = false
    // 퀵 액션
    @EnvironmentObject var quickActionService: QuickActionService
    @Environment(\.scenePhase) var scenePhase

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                InnerHomeView(isPickingContact: $fromContact, isAddingConnection: $newContact)
            } else {
                tabs
            }
        }
        .onChange(of: scenePhase) { newValue in
            if newValue == .active {
                performActionIfNeeded()
            }
        }
    }

    private var tabs: some View {
        TabView(selection: $selection) {
            MyStrengthView()
                .tabItem {
                    Label {
                        Text("내 강점")
                    } icon: {
                        Image("myStrengthTabIcon").renderingMode(.template)
                    }
                }
                .tag(MainTab.myStrength)

            ConnectionListView(isPickingContact: $fromContact, isAddingConnection: $newContact)
                .tabItem {
                    Label {
                        Text("인맥 관리")
                    } icon: {
                        Image("networkingTabIcon").renderingMode(.template)
                    }
                }
                .tag(MainTab.searchConnection)
        }
        .tint(Color.theme.primary)
    }

    func performActionIfNeeded() {
        guard let action = quickActionService.action else { return }

        switch action {
        case .newContact:
            selection = .searchConnection
            newContact = true
            fromContact = false
        case .fromContact:
            selection = .searchConnection
            newContact = false
            fromContact = true
        }

        quickActionService.action = nil
    }
}
