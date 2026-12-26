//
//  Commands.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import AppKit
import AudioToolbox

extension AppModel {
    func eject(_ volume: Volume) {
        DispatchQueue.global().async {
            guard let unit = self.units.filter({ $0.devicePath == volume.devicePath }).first else {
                return
            }
            let isLastVolume = unit.volumes.count == 1
            volume.unmount(unmountAndEject: isLastVolume, withoutUI: false) { error in
                if error == nil {
                    // Succeeded
                    if AppSettings.shared.sendWhenVolumeIsEjected {
                        self.sendNotification(
                            title: String(localized: .volWasSuccessfullyEjected(volumeName: volume.name)),
                            body: volume.isVirtual ? String(localized: .thisVolumeIsAVirtualInterface) : String(localized: .safelyRemoved),
                            sound: .default,
                            identifier: UUID().uuidString
                        )
                    }
                } else {
                    // Failed
                    if AppSettings.shared.sendWhenVolumeIsEjected {
                        self.sendNotification(
                            title: String(localized: .failedToEjectVol(volumeName: volume.name)),
                            body: error!.localizedDescription,
                            sound: .defaultCritical,
                            identifier: UUID().uuidString
                        )
                    }
                    
                    if AppSettings.shared.showQuitDialogWhenEjectionFails {
                        DispatchQueue.global().async {
                            let culpritApps = volume.getCulpritApps()
                            
                            if culpritApps.isEmpty {
                                return
                            }
                            
                            let infoText = culpritApps.map({ app in
                                if let name = app.localizedName {
                                    return name
                                } else if let bundleId = app.bundleIdentifier {
                                    return bundleId
                                } else {
                                    let pid = app.processIdentifier
                                    return String(pid)
                                }
                            }).joined(separator: "\n")
                            
                            DispatchQueue.main.async {
                                self.alert(
                                    alertStyle: .warning,
                                    messageText: String(localized: .theFollowingApplicationsAreUsingVol(volumeName: volume.name)),
                                    informativeText: infoText,
                                    buttonTitle: String(localized: .quit),
                                    showCancelButton: true,
                                    hasDestructiveAction: true
                                ) {
                                    culpritApps.forEach({ $0.terminate() })
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    func ejectAll() {
        for volume in allVolumes {
            eject(volume)
        }
    }
    
    func ejectAllVolumeInDisk(_ unit: Unit) {
        for volume in unit.volumes {
            eject(volume)
        }
    }
    
    func setUnitsAndVolumes() {
        let mountedVolumeURLs = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: .skipHiddenVolumes)
        allVolumes = mountedVolumeURLs?.compactMap(Volume.init) ?? []
        
        let devicePaths = allVolumes.map(\.devicePath).unique
        units = devicePaths.map({ Unit(devicePath: $0, allVolumes: allVolumes) })
    }
    
    func checkMountedVolumes(old: [Volume], new: [Volume]) {
        if !AppSettings.shared.sendWhenVolumeIsConnected {
            return
        }
        
        DispatchQueue.global().async {
            let oldIds = old.map(\.id)
            let mountedVolumes = new.filter({ !oldIds.contains($0.id) })
            
            for volume in mountedVolumes {
                if AppSettings.shared.doNotSendNotificationsAboutVirtualVolumes && volume.isVirtual {
                    return
                }
                
                DispatchQueue.main.async {
                    self.sendNotification(
                        title: String(localized: .volumeConnected),
                        body: volume.isVirtual
                            ? String(localized: .volIsAVirtualInterface(volumeName: volume.name))
                            : String(localized: .volIsAPhysicalDevice(volumeName: volume.name)),
                        sound: .default,
                        identifier: UUID().uuidString
                    )
                }
            }
        }
    }
    
    func checkEjectedVolumes(old: [Volume], new: [Volume]) {
        if !AppSettings.shared.showMoveToTrashDialog {
            return
        }
        
        DispatchQueue.global().async {
            let newIds = new.map(\.id)
            let ejectedVolumes = old.filter({ !newIds.contains($0.id) })
            
            if ejectedVolumes.isEmpty {
                return
            }
            
            let fileManager = FileManager.default
            guard let downloadsDir = fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first else {
                return
            }
            guard let files = try? fileManager.contentsOfDirectory(atPath: downloadsDir.path()) else {
                return
            }
            
            for volume in ejectedVolumes {
                if !volume.isDiskImage {
                    return
                }
                
                let fixedVolumeName = volume.name.lowercased().replacingOccurrences(of: " ", with: "[ -_]*")
                guard let regex = try? Regex("\(fixedVolumeName).*\\.dmg$") else {
                    return
                }
                let dmgFileNames = files.filter({ $0.lowercased().firstMatch(of: regex)?.0 != nil })
                if dmgFileNames.isEmpty {
                    return
                }
                DispatchQueue.main.async {
                    self.alert(
                        alertStyle: .informational,
                        messageText: String(localized: .foundTheFollowingDmgFiles),
                        informativeText: dmgFileNames.joined(separator: "\n"),
                        buttonTitle: String(localized: .moveToTrash),
                        showCancelButton: true,
                        hasDestructiveAction: true
                    ) {
                        for dmgFileName in dmgFileNames {
                            let dmgFileUrl = downloadsDir.appending(path: dmgFileName)
                            try? fileManager.trashItem(at: dmgFileUrl, resultingItemURL: nil)
                        }
                        // Play the "Move to Trash" Sound
                        AudioServicesPlaySystemSound(0x10)
                    }
                }
            }
        }
    }
}
