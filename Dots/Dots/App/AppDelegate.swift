//
//  AppDelegate.swift
//  Dots
//
//  Created by Jae Ho Yoon on 7/31/23.
//

import UIKit

class AppDelegate: NSObject, UIApplicationDelegate {
  private let quickActionService = QuickActionService.shared

  func application(
    _ application: UIApplication,
    configurationForConnecting connectingSceneSession: UISceneSession,
    options: UIScene.ConnectionOptions
  ) -> UISceneConfiguration {

    if let shortcutItem = options.shortcutItem {
      quickActionService.action = QuickAction(shortcutItem: shortcutItem)
    }

    let configuration = UISceneConfiguration(
      name: connectingSceneSession.configuration.name,
      sessionRole: connectingSceneSession.role
    )
    configuration.delegateClass = SceneDelegate.self
    return configuration
  }
}

class SceneDelegate: NSObject, UIWindowSceneDelegate {
  private let quickActionService = QuickActionService.shared

  // 7
  func windowScene(
    _ windowScene: UIWindowScene,
    performActionFor shortcutItem: UIApplicationShortcutItem,
    completionHandler: @escaping (Bool) -> Void
  ) {
    // 8
    quickActionService.action = QuickAction(shortcutItem: shortcutItem)
    completionHandler(true)
  }
}
