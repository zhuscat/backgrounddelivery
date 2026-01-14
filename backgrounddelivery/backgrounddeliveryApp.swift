//
//  backgrounddeliveryApp.swift
//  backgrounddelivery
//
//  Created by 朱良臻 on 2025/12/24.
//

import SwiftUI

@main
struct backgrounddeliveryApp: App {
  @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

  init() {
    // Initialize logger on app start
    _ = LoggerManager.shared
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
    }
  }
}
