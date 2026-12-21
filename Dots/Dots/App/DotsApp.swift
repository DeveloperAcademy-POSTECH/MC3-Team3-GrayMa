//
//  DotsApp.swift
//  Dots
//
//  Created by 김다빈 on 2023/07/17.
//

import SwiftUI

@main
struct DotsApp: App {
    @StateObject var dotsStore: DotsStore = DotsStore()
    @StateObject var filterViewModel = SearchFilterViewModel(companyName: "", jobName: "", strengthName: "")
    private let quickActionService = QuickActionService.shared
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(dotsStore)
                .environmentObject(filterViewModel)
                .environmentObject(quickActionService)
                .task { ConnectionSpotlightIndexer.shared.start() }
        }
    }
}
