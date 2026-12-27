//
//  Logger.swift
//  EjectKey
//
//  Created by Yuta Kato on 2026/12/27.
//

import Foundation
import OSLog

nonisolated extension Logger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "EjectKey"
    
    static let volumes = Logger(subsystem: subsystem, category: "volumes")
    static let notifications = Logger(subsystem: subsystem, category: "notifications")
    static let settings = Logger(subsystem: subsystem, category: "settings")
}

nonisolated extension Error {
    // Descriptions can contain the names of volumes and files
    var logCode: String {
        let error = self as NSError
        return "\(error.domain) \(error.code)"
    }
}
