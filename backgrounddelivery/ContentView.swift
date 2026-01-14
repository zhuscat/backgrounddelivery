//
//  ContentView.swift
//  backgrounddelivery
//
//  Created by 朱良臻 on 2025/12/24.
//

import SwiftUI

struct ContentView: View {
    @ObservedObject private var healthKitManager = HealthKitManager.shared
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    // Header
                    VStack(spacing: 10) {
                        Image(systemName: "heart.text.square.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.pink.gradient)
                        
                        Text("HealthKit Data Observer")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Workout & Step Count Background Delivery Demo")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 20)
                    
                    // Status Card
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.blue)
                            Text("Status")
                                .font(.headline)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            StatusRow(
                                title: "Authorization",
                                value: healthKitManager.isAuthorized ? "Authorized" : "Not Authorized",
                                color: healthKitManager.isAuthorized ? .green : .gray
                            )
                            
                            StatusRow(
                                title: "Observer",
                                value: healthKitManager.isObserving ? "Observing" : "Not Observing",
                                color: healthKitManager.isObserving ? .green : .gray
                            )
                        }
                        
                        if !healthKitManager.statusMessage.isEmpty {
                            Divider()
                            
                            Text(healthKitManager.statusMessage)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.top, 4)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // Buttons
                    VStack(spacing: 16) {
                        // Authorization Button
                        Button(action: {
                            healthKitManager.requestAuthorization()
                        }) {
                            HStack {
                                Image(systemName: "lock.shield.fill")
                                    .font(.title3)
                                Text("Request Data Access")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                healthKitManager.isAuthorized ?
                                Color.green.gradient : Color.blue.gradient
                            )
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .disabled(healthKitManager.isAuthorized)
                        .opacity(healthKitManager.isAuthorized ? 0.6 : 1.0)
                        
                        // Observer Button
                        Button(action: {
                            if healthKitManager.isObserving {
                                healthKitManager.stopObserving()
                            } else {
                                healthKitManager.startObserving()
                            }
                        }) {
                            HStack {
                                Image(systemName: healthKitManager.isObserving ? "stop.circle.fill" : "play.circle.fill")
                                    .font(.title3)
                                Text(healthKitManager.isObserving ? "Stop Observing" : "Start Observing")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                healthKitManager.isObserving ?
                                Color.red.gradient : Color.purple.gradient
                            )
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .disabled(!healthKitManager.isAuthorized)
                        .opacity(!healthKitManager.isAuthorized ? 0.6 : 1.0)
                    }
                    .padding(.horizontal)
                    
                    // Log View
                    LogView()
                        .padding(.horizontal)
                    
                    // Info Footer
                    VStack(spacing: 8) {
                        Text("💡 Tips")
                            .font(.caption)
                            .fontWeight(.semibold)
                        
                        Text("After starting observation, when new workout or step data is detected,\nthe system will automatically wake the app and log the event")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.bottom, 20)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// Status Row Component
struct StatusRow: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Spacer()
            
            HStack(spacing: 6) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
        }
    }
}

#Preview {
    ContentView()
}
