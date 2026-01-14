//
//  LogView.swift
//  backgrounddelivery
//
//  Created by 朱良臻 on 2025/12/24.
//

import SwiftUI

struct LogView: View {
    @State private var logEntries: [String] = []
    @State private var timer: Timer?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "doc.text.fill")
                    .foregroundColor(.orange)
                Text("Log Entries")
                    .font(.headline)
                
                Spacer()
                
                Text("\(logEntries.count) entries")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if logEntries.isEmpty {
                Text("No logs available")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                      ForEach(Array(logEntries.reversed().enumerated()), id: \.offset) { index, entry in
                            Text(entry)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundColor(colorForLogLevel(entry))
                                .textSelection(.enabled)
                                .padding(.vertical, 2)
                            
                            if index < logEntries.count - 1 {
                                Divider()
                            }
                        }
                    }
                    .padding(8)
                }
                .frame(height: 300)
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .gray.opacity(0.2), radius: 5, x: 0, y: 2)
        .onAppear {
            loadLogs()
            startAutoRefresh()
        }
        .onDisappear {
            stopAutoRefresh()
        }
    }
    
    private func loadLogs() {
        logEntries = LoggerManager.shared.getRecentLogs(limit: 100)
    }
    
    private func startAutoRefresh() {
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { _ in
            loadLogs()
        }
    }
    
    private func stopAutoRefresh() {
        timer?.invalidate()
        timer = nil
    }
    
    private func colorForLogLevel(_ entry: String) -> Color {
        if entry.contains("ERROR") || entry.contains("❌") {
            return .red
        } else if entry.contains("WARNING") || entry.contains("⚠️") {
            return .orange
        } else if entry.contains("INFO") || entry.contains("ℹ️") {
            return .blue
        } else if entry.contains("DEBUG") || entry.contains("🔍") {
            return .green
        } else if entry.contains("VERBOSE") {
            return .gray
        }
        return .primary
    }
}

#Preview {
    LogView()
        .padding()
}
