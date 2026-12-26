//
//  SettingsForm.swift
//  EjectKey
//
//  Created by Yuta Kato on 2023/05/21.
//

import SwiftUI

struct SettingsForm<Content: View>: View {
    @ViewBuilder var content: Content
    
    var body: some View {
        Form {
            content
        }
        .formStyle(.grouped)
    }
}
