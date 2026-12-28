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
    
    func sendNotification(title: String, body: String, icon: NSImage?, sound: UNNotificationSound, identifier: String) async {
        guard await userNotificationCenter.notificationSettings().authorizationStatus == .authorized else {
            return
        }
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        if AppSettings.shared.soundWhenSendingNotifications {
            content.sound = sound
        }
        if let attachment = icon.flatMap(makeAttachment) {
            content.attachments = [attachment]
        }
        
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        do {
            try await userNotificationCenter.add(request)
        } catch {
            Logger.notifications.error("Failed to send a notification: \(error.logCode, privacy: .public)")
        }
    }
    
    private func makeAttachment(of icon: NSImage) -> UNNotificationAttachment? {
        var rect = NSRect(x: 0, y: 0, width: 256, height: 256)
        guard let image = icon.cgImage(forProposedRect: &rect, context: nil, hints: nil),
            let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
        else {
            return nil
        }
        // The system moves the file away when the notification is sent
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
        do {
            try data.write(to: url)
            return try UNNotificationAttachment(identifier: "", url: url)
        } catch {
            Logger.notifications.error("Failed to attach an icon: \(error.logCode, privacy: .public)")
            return nil
        }
    }
    
    func confirm(alertStyle: NSAlert.Style, messageText: String, informativeText: String, buttonTitle: String) async -> Bool {
        let alert = NSAlert()
        alert.alertStyle = alertStyle
        alert.messageText = messageText
        alert.informativeText = informativeText
        alert.addButton(withTitle: buttonTitle).hasDestructiveAction = true
        alert.addButton(withTitle: String(localized: .cancel))
        return await run(alert) == .alertFirstButtonReturn
    }
    
    // Called from a task, runModal() would hold up all other tasks on the main actor
    @discardableResult
    func run(_ alert: NSAlert) async -> NSApplication.ModalResponse {
        await withCheckedContinuation { continuation in
            RunLoop.main.perform {
                MainActor.assumeIsolated {
                    continuation.resume(returning: alert.runModal())
                }
            }
        }
    }
}
