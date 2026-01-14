//
//  LoggerManager.swift
//  backgrounddelivery
//
//  Created by 朱良臻 on 2025/12/24.
//

import Foundation

enum LogLevel: String {
    case verbose = "VERBOSE"
    case debug = "DEBUG"
    case info = "INFO"
    case warning = "WARNING"
    case error = "ERROR"
    
    var emoji: String {
        switch self {
        case .verbose: return "💬"
        case .debug: return "🔍"
        case .info: return "ℹ️"
        case .warning: return "⚠️"
        case .error: return "❌"
        }
    }
}

class FileLogger {
    private let logDirectory: URL
    private let logQueue = DispatchQueue(label: "com.backgrounddelivery.filelogger", qos: .background)
    private let dateFormatter: DateFormatter
    private let timeFormatter: DateFormatter
    
    init() {
        // Get Documents directory
        let fileManager = FileManager.default
        let documentsURL = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        
        // Create logs/native directory
        logDirectory = documentsURL.appendingPathComponent("logs/native")
        
        // Create directory if it doesn't exist
        try? fileManager.createDirectory(at: logDirectory, withIntermediateDirectories: true)
        
        // Setup date formatters - aggregate logs by month
        dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM"
        
        timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    }
    
    func log(_ level: LogLevel, _ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        logQueue.async { [weak self] in
            guard let self = self else { return }
            
            let timestamp = self.timeFormatter.string(from: Date())
            let fileName = (file as NSString).lastPathComponent
            let logEntry = "\(timestamp) \(level.emoji) [\(level.rawValue)] \(fileName):\(line) - \(message)\n"
            print(logEntry)
            self.writeToFile(logEntry)
        }
    }
    
    private func writeToFile(_ entry: String) {
        let dateString = dateFormatter.string(from: Date())
        let logFileURL = logDirectory.appendingPathComponent("\(dateString).txt")
        
        let fileManager = FileManager.default
        
        // Create file if it doesn't exist
        if !fileManager.fileExists(atPath: logFileURL.path) {
            fileManager.createFile(atPath: logFileURL.path, contents: nil)
        }
        
        // Append to file
        if let fileHandle = try? FileHandle(forWritingTo: logFileURL) {
            fileHandle.seekToEndOfFile()
            if let data = entry.data(using: .utf8) {
                fileHandle.write(data)
            }
            fileHandle.closeFile()
        }
    }
    
    func getRecentLogs(limit: Int = 1000) -> [String] {
        let dateString = dateFormatter.string(from: Date())
        let logFileURL = logDirectory.appendingPathComponent("\(dateString).txt")
        
        guard let logContent = try? String(contentsOf: logFileURL, encoding: .utf8) else {
            return []
        }
        
        let lines = logContent.components(separatedBy: .newlines)
            .filter { !$0.isEmpty }
        
        // Return last 'limit' lines
        return Array(lines.suffix(limit))
    }
    
    func getLogFilePath() -> String {
        let dateString = dateFormatter.string(from: Date())
        return logDirectory.appendingPathComponent("\(dateString).txt").path
    }
}

class LoggerManager {
    static let shared = LoggerManager()
    private let fileLogger: FileLogger
    
    private init() {
        fileLogger = FileLogger()
        info("LoggerManager initialized, log file: \(fileLogger.getLogFilePath())")
    }
    
    func verbose(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        fileLogger.log(.verbose, message, file: file, function: function, line: line)
    }
    
    func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        fileLogger.log(.debug, message, file: file, function: function, line: line)
    }
    
    func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        fileLogger.log(.info, message, file: file, function: function, line: line)
    }
    
    func warning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        fileLogger.log(.warning, message, file: file, function: function, line: line)
    }
    
    func error(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        fileLogger.log(.error, message, file: file, function: function, line: line)
    }
    
    func getRecentLogs(limit: Int = 1000) -> [String] {
        return fileLogger.getRecentLogs(limit: limit)
    }
    
    func getLogFilePath() -> String {
        return fileLogger.getLogFilePath()
    }
}
