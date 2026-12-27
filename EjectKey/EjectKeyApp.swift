//
//  EjectKeyApp.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/06.
//

import SwiftUI

@main
struct EjectKeyApp: App {
    private let settings = AppSettings.shared
    
    @State private var model = AppModel()
    @State private var updaterViewModel = UpdaterViewModel()
    
    var body: some Scene {
        
        MenuBarExtra {
            MenuView(model: model)
                .environment(updaterViewModel)
        } label: {
            Image(systemName: "eject.fill")
            if !(settings.doNotDisplayNumbersWhenNothingIsConnected && model.allVolumes.isEmpty) {
                Text(String(model.allVolumes.count))
                    .hidden(!settings.showNumberOfConnectedVolumes)
            }
        }
        .menuBarExtraStyle(.window)
        Settings {
            SettingsView()
                .environment(updaterViewModel)
        }
    }
}
