//
//  GeneralView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import ServiceManagement
import SwiftUI

struct GeneralView: View {
    @Environment(UpdaterViewModel.self) private var updaterViewModel
    
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled
    
    @Bindable private var settings = AppSettings.shared
    
    var body: some View {
        @Bindable var updaterViewModel = updaterViewModel
        
        SettingsForm {
            Section {
                Toggle(String(localized: .launchAtLogin), isOn: Binding(get: { launchesAtLogin }, set: setLaunchAtLogin))
            }
            Section {
                Toggle(String(localized: .checkForUpdatesAutomatically), isOn: $updaterViewModel.automaticallyChecksForUpdates)
            }
            Section {
                Toggle(String(localized: .showNumberOfConnectedVolumes), isOn: $settings.showNumberOfConnectedVolumes)
                Toggle(String(localized: .doNotDisplayNumbersWhenNothingIsConnected), isOn: $settings.doNotDisplayNumbersWhenNothingIsConnected)
                    .disabled(!settings.showNumberOfConnectedVolumes)
                    .foregroundColor(settings.showNumberOfConnectedVolumes ? .primary : .secondary)
            }
            Section {
                Toggle(String(localized: .showEjectAllVolumesButton), isOn: $settings.showEjectAllVolumesButton)
                Toggle(String(localized: .showEjectAllVolumesInDiskButtons), isOn: $settings.showEjectAllVolumesInDiskButtons)
                Toggle(String(localized: .showActionMenu), isOn: $settings.showActionMenu)
                Toggle(String(localized: .showDetailedInformation), isOn: $settings.showDetailedInformation)
            }
        }
    }
    
    private func setLaunchAtLogin(_ isEnabled: Bool) {
        do {
            if isEnabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Failed to change launch at login: \(error.localizedDescription)")
        }
        // Registration can fail or wait for approval in System Settings
        launchesAtLogin = SMAppService.mainApp.status == .enabled
    }
}

struct GeneralView_Previews: PreviewProvider {
    static var previews: some View {
        GeneralView()
    }
}
