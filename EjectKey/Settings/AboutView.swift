//
//  AboutView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/11/03.
//

import SwiftUI

struct AboutView: View {
    @Environment(UpdaterViewModel.self) private var updaterViewModel
    
    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    
    var body: some View {
        SettingsForm {
            HStack(alignment: .top) {
                Image(nsImage: NSImage(named: "AppIcon")!)
                    .resizable()
                    .frame(width: 110, height: 110)
                VStack(alignment: .leading) {
                    Text(verbatim: "EjectKey")
                        .font(.largeTitle)
                    Spacer()
                        .frame(height: 0.4)
                    Text(verbatim: "\(String(localized: .version)) \(version ?? "unknown") (\(build ?? "unknown"))")
                        .foregroundColor(Color.secondary)
                        .textSelection(.enabled)
                    Spacer()
                        .frame(height: 10)
                    Text(verbatim: "© 2022 Yuta Kato. All rights reserved.")
                        .foregroundColor(Color.secondary)
                        .font(.callout)
                    Spacer()
                        .frame(height: 4)
                    Text(.acknowledgments)
                        .foregroundColor(Color.secondary)
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button {
                            if let url = URL(string: "https://github.com/yk4to/EjectKey") {
                                NSWorkspace.shared.open(url)
                            }
                        } label: {
                            Text(verbatim: "GitHub")
                        }
                        Button(String(localized: .license)) {
                            if let url = Bundle.main.url(forResource: "Acknowledgements", withExtension: "txt") {
                                NSWorkspace.shared.open(url)
                            }
                        }
                        Button(String(localized: .checkForUpdates), action: updaterViewModel.checkForUpdates)
                            .disabled(!updaterViewModel.canCheckForUpdates)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct AboutView_Previews: PreviewProvider {
    static var previews: some View {
        AboutView()
    }
}
