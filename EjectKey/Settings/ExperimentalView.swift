//
//  ExperimentalView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2023/01/02.
//

import SwiftUI
import Defaults

struct ExperimentalView: View {
    @Default(.showQuitDialogWhenEjectionFails) var showQuitDialogWhenEjectionFails
    @Default(.showMoveToTrashDialog) var showMoveToTrashDialog

    var body: some View {
        SettingsForm {
            Section {
                Label(String(localized: .experimentalNote), systemImage: "exclamationmark.circle")
                    .foregroundColor(.secondary)
            }
            Section {
                Toggle(String(localized: .showQuitDialogWhenEjectionFails), isOn: $showQuitDialogWhenEjectionFails)
            }
            Section {
                Toggle(String(localized: .showMoveToTrashDialog), isOn: $showMoveToTrashDialog)
            }
        }
    }
}

struct ExperimentalView_Previews: PreviewProvider {
    static var previews: some View {
        ExperimentalView()
    }
}
