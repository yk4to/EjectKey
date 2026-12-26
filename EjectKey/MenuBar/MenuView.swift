//
//  MenuView.swift
//  EjectKey
//
//  Created by fus1ondev on 2022/11/02.
//

import SwiftUI
import Defaults

struct MenuView: View {
    @ObservedObject var model: AppModel
    
    @Default(.showEjectAllVolumesButton) var showEjectAllVolumesButton
    @Default(.showEjectAllVolumesInDiskButtons) var showEjectAllVolumesInDiskButtons
    @Default(.showActionMenu) var showActionMenu
    @Default(.showDetailedInformation) var showDetailedInformation
    
    @EnvironmentObject var updaterViewModel: UpdaterViewModel
    
    @Environment(\.openWindow) var openWindow
    
    var body: some View {
        if model.units.isEmpty {
            Text(.noExternalVolumeConnected)
        } else {
            Button(String(localized: .ejectAllVolumes)) {
                model.ejectAll()
            }
            .hidden(!showEjectAllVolumesButton || model.units.count <= 1)
            Divider()
                .hidden(!showEjectAllVolumesButton || model.units.count <= 1)
            
            ForEach(model.units.sorted(by: { $0.minNumber < $1.minNumber }), id: \.devicePath) { unit in
                if showDetailedInformation {
                    if unit.isDiskImage {
                        Text(.diskImage)
                    } else {
                        Text("\(unit.deviceVendor) \(unit.deviceModel) (\(unit.deviceProtocol))")
                    }
                } else {
                    let numbersStr = unit.numbers.map(String.init).joined(separator: ", ")
                    if unit.isDiskImage {
                        Text(.diskImageNum(numbers: numbersStr))
                    } else {
                        Text(.diskNum(numbers: numbersStr))
                    }
                }
                
                Button(String(localized: .ejectNumVolumes(count: unit.volumes.count))) {
                    model.ejectAllVolumeInDisk(unit)
                }
                .hidden(!showEjectAllVolumesInDiskButtons || unit.volumes.count <= 1)
                
                ForEach(unit.volumes.sorted(by: {$0.bsdName < $1.bsdName}), id: \.id) { volume in
                    if showActionMenu {
                        Menu {
                            Button(String(localized: .eject)) {
                                model.eject(volume)
                            }
                            Button(String(localized: .showInFinder)) {
                                NSWorkspace.shared.activateFileViewerSelecting([volume.url])
                            }
                            if showDetailedInformation {
                                Divider()
                                Text(volume.type)
                                Text("\(String(localized: .size)): \(volume.size.formatted(.byteCount(style: .file)))")
                                Text("ID: \(volume.bsdName)")
                            }
                        } label: {
                            if let icon = volume.icon {
                                Image(nsImage: icon)
                            } else {
                                Image(systemSymbol: .externaldrive)
                            }
                            Text(volume.name)
                        }
                    } else {
                        Button {
                            model.eject(volume)
                        } label: {
                            if let icon = volume.icon {
                                Image(nsImage: icon)
                            } else {
                                Image(systemSymbol: .externaldrive)
                            }
                            Text(volume.name)
                        }
                    }
                }
            }
        }
        Divider()
        Button(String(localized: .settings)) {
            showSettingsWindow()
        }
        .keyboardShortcut(",")
        Button(String(localized: .aboutEjectkey)) {
            showAbout()
        }
        Button(String(localized: .checkForUpdates), action: updaterViewModel.checkForUpdates)
        Button(String(localized: .quitEjectkey)) {
            quitApp()
        }
        .keyboardShortcut("Q")
    }
    
    private func showSettingsWindow() {
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue == "com_apple_SwiftUI_Settings_window" }) {
            window.toolbarStyle = .unified
            window.titlebarAppearsTransparent = true
            if window.canBecomeMain {
                window.orderFrontRegardless()
            }
        }
    }
    
    private func showAbout() {
        model.settingsTabSelection = .about
        showSettingsWindow()
    }
    
    private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}

struct MenuView_Previews: PreviewProvider {
    static var previews: some View {
        MenuView(model: AppModel())
    }
}
