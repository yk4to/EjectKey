//
//  SettingsView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import SwiftUI
import Defaults
import SFSafeSymbols

enum SettingsPage: String, CaseIterable, Defaults.Serializable {
    case general
    case shortcuts
    case notifications
    case experimental
    case about
    
    var title: String {
        switch self {
        case .general:
            return String(localized: .general)
        case .shortcuts:
            return String(localized: .shortcuts)
        case .notifications:
            return String(localized: .notifications)
        case .experimental:
            return String(localized: .experimental)
        case .about:
            return String(localized: .about)
        }
    }
    
    var icon: SFSymbol {
        switch self {
        case .general:
            return .gearshape
        case .shortcuts:
            return .command
        case .notifications:
            return .bell
        case .experimental:
            return .sparkles
        case .about:
            return .infoCircle
        }
    }
}

struct SettingsView: View {
    @Default(.selectedSettingsPage) var selectedSettingsPage
    
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationSplitView {
            List(SettingsPage.allCases, id: \.self, selection: $selectedSettingsPage) { page in
                Label(page.title, systemSymbol: page.icon)
            }
            .toolbar(removing: .sidebarToggle)
            .navigationSplitViewColumnWidth(190)
        } detail: {
            content(of: selectedSettingsPage)
                .navigationTitle(selectedSettingsPage.title)
                .toolbar {
                    // The toolbar gets its full height only when it has an item
                    if #available(macOS 26, *) {
                        ToolbarSpacer(.flexible)
                    } else {
                        ToolbarItem { Spacer() }
                    }
                }
        }
        .frame(width: 690, height: 390)
        .background(UnifiedToolbarStyle())
        .background {
            // The Settings scene does not close with Escape by default
            Button {
                dismiss()
            } label: {
                Text(verbatim: "")
            }
            .keyboardShortcut(.cancelAction)
            .opacity(0)
            .accessibilityHidden(true)
        }
    }
    
    @ViewBuilder
    private func content(of page: SettingsPage) -> some View {
        switch page {
        case .general:
            GeneralView()
        case .shortcuts:
            ShortcutsView()
        case .notifications:
            NotificationsView()
        case .experimental:
            ExperimentalView()
        case .about:
            AboutView()
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
