//
//  TouchBarView.swift
//  EjectKey
//
//  Created by fus1ondev on 2022/08/07.
//

import SwiftUI
import Defaults

struct TouchBarView: View {
    @Default(.controlStripButtonAction) var controlStripButtonAction
    
    var body: some View {
        SettingsForm {
            Defaults.Toggle(String(localized: .showControlStripButton), key: .showControlStripButton)
            Defaults.Toggle(String(localized: .displayOnlyWhenExternalVolumeIsConnected), key: .displayOnlyWhenExternalVolumeIsConnected)
            Picker(String(localized: .actionWhenButtonIsPressed), selection: $controlStripButtonAction) {
                ForEach(ControlStripButtonAction.allCases, id: \.self) { action in
                    Text(action.localized).tag(action)
                }
            }
        }
    }
}

struct TouchBarView_Previews: PreviewProvider {
    static var previews: some View {
        TouchBarView()
    }
}
