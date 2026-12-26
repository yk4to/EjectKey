//
//  MenuView.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/11/02.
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
    
    @Environment(\.openSettings) var openSettings
    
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
                        Text(verbatim: "\(unit.deviceVendor) \(unit.deviceModel) (\(unit.deviceProtocol))")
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
                                Text(verbatim: "\(String(localized: .size)): \(volume.size.formatted(.byteCount(style: .file)))")
                                Text(verbatim: "ID: \(volume.bsdName)")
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
            showSettings()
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
    
    private func showSettings() {
        openSettings()
        // A menu bar app is not activated by opening a window
        NSApp.activate(ignoringOtherApps: true)
    }
    
    private func showAbout() {
        Defaults[.selectedSettingsPage] = .about
        showSettings()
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
