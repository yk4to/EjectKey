//
//  Notifications.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import Cocoa
import OSLog
import UserNotifications

extension AppModel {
    func requestNotificationAuth() {
        Task {
            _ = try? await userNotificationCenter.requestAuthorization(options: [.alert, .sound])
        }
    }
    
    func sendNotification(title: String, body: String, sound: UNNotificationSound, identifier: String) async {
        guard await userNotificationCenter.notificationSettings().authorizationStatus == .authorized else {
            return
        }
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        if AppSettings.shared.soundWhenSendingNotifications {
            content.sound = sound
        }
        
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        do {
            try await userNotificationCenter.add(request)
        } catch {
            Logger.notifications.error("Failed to send a notification: \(error.logCode, privacy: .public)")
        }
    }
    
    func alert(
        alertStyle: NSAlert.Style, messageText: String, informativeText: String, buttonTitle: String, showCancelButton: Bool, hasDestructiveAction: Bool,
        completionHandler: (() -> Void)?
    ) {
        let alert = NSAlert()
        alert.alertStyle = alertStyle
        alert.messageText = messageText
        alert.informativeText = informativeText
        alert.addButton(withTitle: buttonTitle)
        if showCancelButton {
            alert.addButton(withTitle: String(localized: .cancel))
        }
        alert.buttons.first?.hasDestructiveAction = hasDestructiveAction
        let response = alert.runModal()
        switch response {
        case .alertFirstButtonReturn:
            completionHandler?()
        default:
            break
        }
    }
}
