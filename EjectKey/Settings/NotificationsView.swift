//
//  NotificationsView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import SwiftUI
import UserNotifications

struct NotificationsView: View {
    @Bindable private var settings = AppSettings.shared
    
    @State private var isAuthed = true
    
    var body: some View {
        SettingsForm {
            if ( settings.sendWhenVolumeIsConnected || settings.sendWhenVolumeIsEjected ) && !isAuthed {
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
                Toggle(String(localized: .whenVolumeIsConnected), isOn: $settings.sendWhenVolumeIsConnected)
                Toggle(String(localized: .whenVolumeIsEjected), isOn: $settings.sendWhenVolumeIsEjected)
            }
            Section {
                Toggle(String(localized: .doNotSendNotificationsAboutVirtualVolumes), isOn: $settings.doNotSendNotificationsAboutVirtualVolumes)
                Toggle(String(localized: .soundWhenSendingNotifications), isOn: $settings.soundWhenSendingNotifications)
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
