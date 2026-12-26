//
//  ShortcutsView.swift
//  EjectKey
//
//  Created by fus1ondev on 2022/08/08.
//

import SwiftUI
import KeyboardShortcuts

struct ShortcutsView: View {
    var body: some View {
        SettingsForm {
            KeyboardShortcuts.Recorder(String(localized: .ejectAllVolumes), name: .ejectAllVolumes)
        }
    }
}

struct ShortcutsView_Previews: PreviewProvider {
    static var previews: some View {
        ShortcutsView()
    }
}
