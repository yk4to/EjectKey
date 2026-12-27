//
//  ExperimentalView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2023/01/02.
//

import SwiftUI

struct ExperimentalView: View {
    @Bindable private var settings = AppSettings.shared
    
    var body: some View {
        SettingsForm {
            Section {
                Label(String(localized: .experimentalNote), systemImage: "exclamationmark.circle")
                    .foregroundStyle(.secondary)
            }
            Section {
                Toggle(String(localized: .showQuitDialogWhenEjectionFails), isOn: $settings.showQuitDialogWhenEjectionFails)
            }
            Section {
                Toggle(String(localized: .showMoveToTrashDialog), isOn: $settings.showMoveToTrashDialog)
            }
        }
    }
}

#Preview {
    ExperimentalView()
}
