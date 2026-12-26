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
    
    @StateObject var model = AppModel()
    @StateObject var updaterViewModel = UpdaterViewModel()
    
    var body: some Scene {
        
        MenuBarExtra {
            MenuView(model: model)
                .environmentObject(updaterViewModel)
        } label: {
            Image(systemName: "eject.fill")
            if !(settings.doNotDisplayNumbersWhenNothingIsConnected && model.allVolumes.isEmpty) {
                Text(String(model.allVolumes.count))
                    .hidden(!settings.showNumberOfConnectedVolumes)
            }
        }
        Settings {
            SettingsView()
                .environmentObject(updaterViewModel)
        }
    }
}
