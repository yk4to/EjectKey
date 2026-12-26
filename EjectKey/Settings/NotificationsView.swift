//
//  NotificationsView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import SwiftUI
import Defaults
import UserNotifications

struct NotificationsView: View {
    @Default(.sendWhenVolumeIsConnected) var sendWhenVolumeIsConnected
    @Default(.sendWhenVolumeIsEjected) var sendWhenVolumeIsEjected
    @Default(.doNotSendNotificationsAboutVirtualVolumes) var doNotSendNotificationsAboutVirtualVolumes
    @Default(.soundWhenSendingNotifications) var soundWhenSendingNotifications
    
    @State private var isAuthed = true
    
    var body: some View {
        SettingsForm {
            if ( sendWhenVolumeIsConnected || sendWhenVolumeIsEjected ) && !isAuthed {
                Section {
                    HStack {
                        Label(String(localized: .notificationsAreNotAllowed), systemImage: "exclamationmark.triangle")
                        Button(String(localized: .openSettings)) {
                            NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Library/PreferencePanes/Notifications.prefPane"))
                        }
                    }
                }
            }
            Section {
                Toggle(String(localized: .whenVolumeIsConnected), isOn: $sendWhenVolumeIsConnected)
                Toggle(String(localized: .whenVolumeIsEjected), isOn: $sendWhenVolumeIsEjected)
            }
            Section {
                Toggle(String(localized: .doNotSendNotificationsAboutVirtualVolumes), isOn: $doNotSendNotificationsAboutVirtualVolumes)
                Toggle(String(localized: .soundWhenSendingNotifications), isOn: $soundWhenSendingNotifications)
            }
        }
        .onAppear {
            checkAuthStatus()
        }
    }
    
    private func checkAuthStatus() {
        let userNotificationCenter = UNUserNotificationCenter.current()
        userNotificationCenter.getNotificationSettings { settings in
            isAuthed = settings.authorizationStatus == .authorized
        }
    }
}

struct NotificationsView_Previews: PreviewProvider {
    static var previews: some View {
        NotificationsView()
    }
}
