//
//  GeneralView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import SwiftUI
import Defaults
import ServiceManagement

struct GeneralView: View {
    @EnvironmentObject var updaterViewModel: UpdaterViewModel
    
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled
    
    @Default(.showNumberOfConnectedVolumes) var showNumberOfConnectedVolumes

    var body: some View {
        SettingsForm {
            Section {
                Toggle(String(localized: .launchAtLogin), isOn: Binding(get: { launchesAtLogin }, set: setLaunchAtLogin))
            }
            Section {
                Toggle(String(localized: .checkForUpdatesAutomatically), isOn: $updaterViewModel.automaticallyChecksForUpdates)
            }
            Section {
                Defaults.Toggle(String(localized: .showNumberOfConnectedVolumes), key: .showNumberOfConnectedVolumes)
                Defaults.Toggle(String(localized: .doNotDisplayNumbersWhenNothingIsConnected), key: .doNotDisplayNumbersWhenNothingIsConnected)
                    .disabled(!showNumberOfConnectedVolumes)
                    .foregroundColor(showNumberOfConnectedVolumes ? .primary : .secondary)
            }
            Section {
                Defaults.Toggle(String(localized: .showEjectAllVolumesButton), key: .showEjectAllVolumesButton)
                Defaults.Toggle(String(localized: .showEjectAllVolumesInDiskButtons), key: .showEjectAllVolumesInDiskButtons)
                Defaults.Toggle(String(localized: .showActionMenu), key: .showActionMenu)
                Defaults.Toggle(String(localized: .showDetailedInformation), key: .showDetailedInformation)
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
