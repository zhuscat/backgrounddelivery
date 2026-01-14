//
//  HealthKitManager.swift
//  backgrounddelivery
//
//  Created by 朱良臻 on 2025/12/24.
//

import Combine
import Foundation
import HealthKit
import OSLog
import UIKit

class HealthKitManager: ObservableObject {
  static let shared = HealthKitManager()

  private let healthStore = HKHealthStore()
  private let logger = LoggerManager.shared
  private var workoutObserverQuery: HKObserverQuery?
  private var stepCountObserverQuery: HKObserverQuery?

  @Published var isAuthorized = false
  @Published var isObserving = false
  @Published var statusMessage = ""

  // Get current app state description (foreground/background)
  private func getAppStateDescription() -> String {
    var stateDescription = "Unknown"
    let semaphore = DispatchSemaphore(value: 0)
    
    DispatchQueue.main.async {
      let state = UIApplication.shared.applicationState
      switch state {
      case .active:
        stateDescription = "Foreground (Active)"
      case .inactive:
        stateDescription = "Foreground (Inactive)"
      case .background:
        stateDescription = "Background"
      @unknown default:
        stateDescription = "Unknown State"
      }
      semaphore.signal()
    }
    
    semaphore.wait()
    return stateDescription
  }

  // Request authorization for workout and step count data
  func requestAuthorization() {
    logger.info("Requesting HealthKit authorization...")

    guard HKHealthStore.isHealthDataAvailable() else {
      logger.error("HealthKit is not available on this device")
      statusMessage = "HealthKit is not available"
      return
    }

    let workoutType = HKObjectType.workoutType()
    guard
      let stepCountType = HKObjectType.quantityType(forIdentifier: .stepCount)
    else {
      logger.error("Step count type is not available")
      return
    }

    let typesToRead: Set<HKObjectType> = [workoutType, stepCountType]

    healthStore.requestAuthorization(toShare: nil, read: typesToRead) {
      [weak self] success, error in
      DispatchQueue.main.async {
        if let error = error {
          self?.logger.error(
            "Authorization failed: \(error.localizedDescription)"
          )
          self?.statusMessage = "Authorization failed: \(error.localizedDescription)"
          self?.isAuthorized = false
        } else if success {
          self?.logger.info("Authorization granted successfully")
          self?.statusMessage = "Authorization successful"
          self?.isAuthorized = true
          UserDefaults.standard.set(true, forKey: "isAuthorized")
        } else {
          self?.logger.warning("Authorization denied by user")
          self?.statusMessage = "Authorization denied"
          self?.isAuthorized = false
        }
      }
    }
  }

  // Start observing workout and step count changes with background delivery
  func startObserving() {
    logger.info("Starting workout and step count observation...")

    guard HKHealthStore.isHealthDataAvailable() else {
      logger.error("HealthKit is not available")
      statusMessage = "HealthKit is not available"
      return
    }

    startWorkoutObserver()
    startStepCountObserver()
  }

  // Start workout observer
  private func startWorkoutObserver() {
    let workoutType = HKObjectType.workoutType()

    // Create observer query for workouts
    workoutObserverQuery = HKObserverQuery(
      sampleType: workoutType,
      predicate: nil
    ) { [weak self] query, completionHandler, error in
      guard let self = self else {
        completionHandler()
        return
      }

      if let error = error {
        self.logger.error(
          "Workout observer query error: \(error.localizedDescription)"
        )
        DispatchQueue.main.async {
          self.statusMessage = "Workout observer error: \(error.localizedDescription)"
        }
        completionHandler()
        return
      }

      let appState = self.getAppStateDescription()
      self.logger.info("Workout data changed! App State: \(appState), Fetching latest workout...")
      self.fetchLatestWorkout()

      // Call completion handler to let HealthKit know we're done
      completionHandler()
    }

    // Execute the query
    if let query = workoutObserverQuery {
      healthStore.execute(query)

      // Enable background delivery
      healthStore.enableBackgroundDelivery(
        for: workoutType,
        frequency: .immediate
      ) { [weak self] success, error in
        DispatchQueue.main.async {
          if let error = error {
            self?.logger.error(
              "Workout background delivery failed: \(error.localizedDescription)"
            )
            self?.statusMessage = "Workout background delivery failed: \(error.localizedDescription)"
          } else if success {
            self?.logger.info(
              "Workout background delivery enabled successfully"
            )
            self?.statusMessage = "Workout observer started, background delivery enabled"
            self?.isObserving = true
            UserDefaults.standard.set(true, forKey: "isObserving")
          }
        }
      }
    }
  }

  // Start step count observer
  private func startStepCountObserver() {
    guard
      let stepCountType = HKObjectType.quantityType(forIdentifier: .stepCount)
    else {
      logger.error("Step count type is not available")
      return
    }

    // Create observer query for step count
    stepCountObserverQuery = HKObserverQuery(
      sampleType: stepCountType,
      predicate: nil
    ) { [weak self] query, completionHandler, error in
      guard let self = self else {
        completionHandler()
        return
      }

      if let error = error {
        self.logger.error(
          "Step count observer query error: \(error.localizedDescription)"
        )
        completionHandler()
        return
      }

      let appState = self.getAppStateDescription()
      self.logger.info("Step count data changed! App State: \(appState), Fetching today's steps...")
      self.fetchTodaySteps()

      // Call completion handler to let HealthKit know we're done
      completionHandler()
    }

    // Execute the query
    if let query = stepCountObserverQuery {
      healthStore.execute(query)

      // Enable background delivery for step count
      healthStore.enableBackgroundDelivery(
        for: stepCountType,
        frequency: .immediate
      ) { [weak self] success, error in
        if let error = error {
          self?.logger.error(
            "Step count background delivery failed: \(error.localizedDescription)"
          )
        } else if success {
          self?.logger.info(
            "Step count background delivery enabled successfully"
          )
        }
      }
    }
  }

  // Stop observing
  func stopObserving() {
    logger.info("Stopping workout and step count observation...")

    // Stop workout observer
    if let query = workoutObserverQuery {
      healthStore.stop(query)
      workoutObserverQuery = nil
    }

    // Stop step count observer
    if let query = stepCountObserverQuery {
      healthStore.stop(query)
      stepCountObserverQuery = nil
    }

    let workoutType = HKObjectType.workoutType()
    healthStore.disableBackgroundDelivery(for: workoutType) {
      [weak self] success, error in
      if let error = error {
        self?.logger.error(
          "Failed to disable workout background delivery: \(error.localizedDescription)"
        )
      } else {
        self?.logger.info("Workout background delivery disabled")
      }
    }

    if let stepCountType = HKObjectType.quantityType(forIdentifier: .stepCount)
    {
      healthStore.disableBackgroundDelivery(for: stepCountType) {
        [weak self] success, error in
        DispatchQueue.main.async {
          if let error = error {
            self?.logger.error(
              "Failed to disable step count background delivery: \(error.localizedDescription)"
            )
          } else {
            self?.logger.info("Step count background delivery disabled")
            self?.statusMessage = "Observation stopped"
            self?.isObserving = false
            UserDefaults.standard.set(false, forKey: "isObserving")
          }
        }
      }
    }
  }

  // Fetch and log latest workout (only the most recent one)
  private func fetchLatestWorkout() {
    let workoutType = HKObjectType.workoutType()
    let sortDescriptor = NSSortDescriptor(
      key: HKSampleSortIdentifierEndDate,
      ascending: false
    )

    let query = HKSampleQuery(
      sampleType: workoutType,
      predicate: nil,
      limit: 1,
      sortDescriptors: [sortDescriptor]
    ) { [weak self] query, samples, error in
      guard let self = self else { return }

      if let error = error {
        self.logger.error(
          "Failed to fetch workout: \(error.localizedDescription)"
        )
        return
      }

      guard let workouts = samples as? [HKWorkout], let workout = workouts.first else {
        self.logger.info("No workouts found")
        return
      }

      let activityType = workout.workoutActivityType.name
      let startDate = workout.startDate
      let endDate = workout.endDate
      
      let dateFormatter = DateFormatter()
      dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
      let startDateStr = dateFormatter.string(from: startDate)
      let endDateStr = dateFormatter.string(from: endDate)
      let appState = self.getAppStateDescription()

      self.logger.info(
        "Latest Workout - App State: \(appState), Activity Type: \(activityType), Start Time: \(startDateStr), End Time: \(endDateStr)"
      )

      DispatchQueue.main.async {
        self.statusMessage = "Workout detected: \(activityType)"
      }
    }

    healthStore.execute(query)
  }

  // Fetch and log today's total steps
  private func fetchTodaySteps() {
    guard
      let stepCountType = HKObjectType.quantityType(forIdentifier: .stepCount)
    else {
      logger.error("Step count type is not available")
      return
    }

    // Create predicate for today's data
    let calendar = Calendar.current
    let now = Date()
    let startOfDay = calendar.startOfDay(for: now)
    let predicate = HKQuery.predicateForSamples(
      withStart: startOfDay,
      end: now,
      options: .strictStartDate
    )

    // Use statistics query to get total steps for today
    let query = HKStatisticsQuery(
      quantityType: stepCountType,
      quantitySamplePredicate: predicate,
      options: .cumulativeSum
    ) { [weak self] query, result, error in
      guard let self = self else { return }

      if let error = error {
        self.logger.error(
          "Failed to fetch today's steps: \(error.localizedDescription)"
        )
        return
      }

      let appState = self.getAppStateDescription()
      
      guard let result = result, let sum = result.sumQuantity() else {
        self.logger.info("Today's steps - App State: \(appState), Steps: 0")
        DispatchQueue.main.async {
          self.statusMessage = "Today's steps: 0"
        }
        return
      }

      let steps = Int(sum.doubleValue(for: HKUnit.count()))
      self.logger.info("Today's steps - App State: \(appState), Steps: \(steps)")

      DispatchQueue.main.async {
        self.statusMessage = "Today's steps: \(steps)"
      }
    }

    healthStore.execute(query)
  }

  // Restore observer queries after app restart
  func restoreObserverQueries() {
    logger.info("Restoring observer queries...")

    guard HKHealthStore.isHealthDataAvailable() else {
      logger.error("HealthKit is not available")
      statusMessage = "HealthKit is not available"
      return
    }

    // Restore workout observer
    restoreWorkoutObserver()

    // Restore step count observer
    restoreStepCountObserver()
  }

  // Restore workout observer
  private func restoreWorkoutObserver() {
    let workoutType = HKObjectType.workoutType()

    // Create observer query for workouts
    workoutObserverQuery = HKObserverQuery(
      sampleType: workoutType,
      predicate: nil
    ) { [weak self] query, completionHandler, error in
      guard let self = self else {
        completionHandler()
        return
      }

      if let error = error {
        self.logger.error(
          "Workout observer query error: \(error.localizedDescription)"
        )
        DispatchQueue.main.async {
          self.statusMessage = "Workout observer error: \(error.localizedDescription)"
        }
        completionHandler()
        return
      }

      let appState = self.getAppStateDescription()
      self.logger.info("Workout data changed! (Restored observer) App State: \(appState)")
      self.fetchLatestWorkout()
      completionHandler()
    }

    // Execute the query
    if let query = workoutObserverQuery {
      healthStore.execute(query)

      // Re-enable background delivery
      healthStore.enableBackgroundDelivery(
        for: workoutType,
        frequency: .immediate
      ) { [weak self] success, error in
        if let error = error {
          self?.logger.error(
            "Failed to restore workout background delivery: \(error.localizedDescription)"
          )
        } else if success {
          self?.logger.info("Workout background delivery restored successfully")
          DispatchQueue.main.async {
            self?.statusMessage = "Workout observation restored"
          }
        }
      }
    }
  }

  // Restore step count observer
  private func restoreStepCountObserver() {
    guard
      let stepCountType = HKObjectType.quantityType(forIdentifier: .stepCount)
    else {
      logger.error("Step count type is not available")
      return
    }

    // Create observer query for step count
    stepCountObserverQuery = HKObserverQuery(
      sampleType: stepCountType,
      predicate: nil
    ) { [weak self] query, completionHandler, error in
      guard let self = self else {
        completionHandler()
        return
      }

      if let error = error {
        self.logger.error(
          "Step count observer query error: \(error.localizedDescription)"
        )
        completionHandler()
        return
      }

      let appState = self.getAppStateDescription()
      self.logger.info("Step count data changed! (Restored observer) App State: \(appState)")
      self.fetchTodaySteps()
      completionHandler()
    }

    // Execute the query
    if let query = stepCountObserverQuery {
      healthStore.execute(query)

      // Re-enable background delivery for step count
      healthStore.enableBackgroundDelivery(
        for: stepCountType,
        frequency: .immediate
      ) { [weak self] success, error in
        if let error = error {
          self?.logger.error(
            "Failed to restore step count background delivery: \(error.localizedDescription)"
          )
        } else if success {
          self?.logger.info("Step count background delivery restored successfully")
        }
      }
    }
  }
}

// Extension to get readable workout type names
extension HKWorkoutActivityType {
  var name: String {
    switch self {
    case .running: return "Running"
    case .walking: return "Walking"
    case .cycling: return "Cycling"
    case .swimming: return "Swimming"
    case .yoga: return "Yoga"
    case .functionalStrengthTraining: return "Functional Strength Training"
    case .traditionalStrengthTraining: return "Traditional Strength Training"
    case .elliptical: return "Elliptical"
    case .stairClimbing: return "Stair Climbing"
    case .hiking: return "Hiking"
    case .dance: return "Dance"
    case .basketball: return "Basketball"
    case .soccer: return "Soccer"
    default: return "Other Workout (\(self.rawValue))"
    }
  }
}
