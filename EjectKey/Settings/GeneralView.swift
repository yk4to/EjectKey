//
//  GeneralView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import SwiftUI
import LaunchAtLogin
import Defaults

struct GeneralView: View {
    @EnvironmentObject var updaterViewModel: UpdaterViewModel
    @State private var automaticallyChecksForUpdates = true
    
    @Default(.showNumberOfConnectedVolumes) var showNumberOfConnectedVolumes

    var body: some View {
        SettingsForm {
            Section {
                LaunchAtLogin.Toggle {
                    Text(.launchAtLogin)
                }
            }
            Section {
                Toggle(String(localized: .checkForUpdatesAutomatically), isOn: $automaticallyChecksForUpdates)
                    .onChange(of: automaticallyChecksForUpdates) { _, newValue in
                        updaterViewModel.automaticallyChecksForUpdates = newValue
                    }
                    .onAppear {
                        automaticallyChecksForUpdates = updaterViewModel.automaticallyChecksForUpdates
                    }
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
}

struct GeneralView_Previews: PreviewProvider {
    static var previews: some View {
        GeneralView()
    }
}
