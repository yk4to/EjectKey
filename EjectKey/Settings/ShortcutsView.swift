//
//  ShortcutsView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/08.
//

import SwiftUI
import KeyboardShortcuts

struct ShortcutsView: View {
    var body: some View {
        SettingsForm {
            HStack {
                Text(.ejectAllVolumes)
                Spacer()
                KeyboardShortcuts.Recorder(for: .ejectAllVolumes)
            }
        }
    }
}

struct ShortcutsView_Previews: PreviewProvider {
    static var previews: some View {
        ShortcutsView()
    }
}
