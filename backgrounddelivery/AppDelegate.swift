//
//  AppDelegate.swift
//  backgrounddelivery
//
//  Created by 朱良臻 on 2025/12/24.
//

import UIKit
import SwiftUI

class AppDelegate: NSObject, UIApplicationDelegate {
  let healthKitManager = HealthKitManager.shared

  func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
  ) -> Bool {
    LoggerManager.shared.info("App did finish launching")
    restoreObservingState()
    return true
  }

  private func restoreObservingState() {
    // Check if user was previously authorized and observing
    let wasAuthorized = UserDefaults.standard.bool(forKey: "isAuthorized")
    let wasObserving = UserDefaults.standard.bool(forKey: "isObserving")

    guard wasAuthorized else {
      LoggerManager.shared.info("User was not previously authorized, skipping restore")
      return
    }

    // Update the state
    DispatchQueue.main.async {
      self.healthKitManager.isAuthorized = true
    }

    // If was observing, restore the observer queries
    if wasObserving {
      LoggerManager.shared.info("Restoring observer queries from previous session")
      DispatchQueue.main.async {
        self.healthKitManager.isObserving = true
      }
      healthKitManager.restoreObserverQueries()
    }
  }
}
