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
        guard let unit = units.first(where: { $0.devicePath == volume.devicePath }) else {
            return
        }
        let isLastVolume = unit.volumes.count == 1
        
        eject([volume], ejectsDisk: isLastVolume)
    }
    
    func ejectAll() {
        for unit in units {
            ejectAllVolumeInDisk(unit)
        }
    }
    
    func ejectAllVolumeInDisk(_ unit: Unit) {
        eject(unit.volumes, ejectsDisk: true)
    }
    
    // Ejecting the disk through one of its volumes also unmounts the others
    private func eject(_ volumes: [Volume], ejectsDisk: Bool) {
        let ids = volumes.map(\.id)
        // Once a volume is gone, its path belongs to the startup disk
        guard let volume = volumes.first, ejectingVolumeIds.isDisjoint(with: ids) else {
            return
        }
        ejectingVolumeIds.formUnion(ids)
        failedVolumeIds.subtract(ids)
        
        Task {
            defer {
                ejectingVolumeIds.subtract(ids)
            }
            do {
                try await volume.unmount(unmountAndEject: ejectsDisk, withoutUI: false)
                await notifyEjected(volumes, diskWasEjected: ejectsDisk)
            } catch {
                failedVolumeIds.formUnion(ids)
                await notifyEjectionFailed(volumes, error: error)
                await showQuitDialog(for: volumes, error: error)
            }
        }
    }
    
    private func notifyEjected(_ volumes: [Volume], diskWasEjected: Bool) async {
        if !AppSettings.shared.sendWhenVolumeIsEjected {
            return
        }
        
        let body: String
        if volumes.contains(where: \.isVirtual) {
            body = String(localized: .thisVolumeIsAVirtualInterface)
        } else if diskWasEjected {
            body = String(localized: .safelyRemoved)
        } else {
            body = String(localized: .otherVolumesAreStillConnected)
        }
        
        await sendNotification(
            title: String(localized: .volWasSuccessfullyEjected(volumeName: names(of: volumes))),
            body: body,
            sound: .default,
            identifier: UUID().uuidString
        )
    }
    
    private func notifyEjectionFailed(_ volumes: [Volume], error: Error) async {
        if !AppSettings.shared.sendWhenVolumeIsEjected {
            return
        }
        
        await sendNotification(
            title: String(localized: .failedToEjectVol(volumeName: names(of: volumes))),
            body: error.localizedDescription,
            sound: .defaultCritical,
            identifier: UUID().uuidString
        )
    }
    
    private func showQuitDialog(for volumes: [Volume], error: Error) async {
        if !AppSettings.shared.showQuitDialogWhenEjectionFails {
            return
        }
        
        var culpritApps: Set<NSRunningApplication> = []
        for volume in volumes {
            culpritApps.formUnion(await volume.getCulpritApps())
        }
        // An app can also refuse the ejection without having a file open
        if let pid = (error as NSError).userInfo[NSFileManagerUnmountDissentingProcessIdentifierErrorKey] as? pid_t,
            let app = NSRunningApplication(processIdentifier: pid)
        {
            culpritApps.insert(app)
        }
        
        if culpritApps.isEmpty {
            return
        }
        
        let infoText = culpritApps.map({ app in
            app.localizedName ?? app.bundleIdentifier ?? String(app.processIdentifier)
        }).sorted().joined(separator: "\n")
        
        alert(
            alertStyle: .warning,
            messageText: String(localized: .theFollowingApplicationsAreUsingVol(volumeName: names(of: volumes))),
            informativeText: infoText,
            buttonTitle: String(localized: .quit),
            showCancelButton: true,
            hasDestructiveAction: true
        ) {
            culpritApps.forEach({ $0.terminate() })
        }
    }
    
    private func names(of volumes: [Volume]) -> String {
        volumes.map(\.name).joined(separator: ", ")
    }
    
    func setUnitsAndVolumes() {
        let mountedVolumeURLs = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: .skipHiddenVolumes)
        allVolumes = mountedVolumeURLs?.compactMap(Volume.init) ?? []
        
        let devicePaths = Set(allVolumes.map(\.devicePath))
        units = devicePaths.map({ Unit(devicePath: $0, allVolumes: allVolumes) })
        
        failedVolumeIds.formIntersection(allVolumes.map(\.id))
    }
    
    func checkMountedVolumes(old: [Volume], new: [Volume]) {
        if !AppSettings.shared.sendWhenVolumeIsConnected {
            return
        }
        
        let oldIds = old.map(\.id)
        let mountedVolumes = new.filter({ !oldIds.contains($0.id) })
        
        Task {
            for volume in mountedVolumes {
                if AppSettings.shared.doNotSendNotificationsAboutVirtualVolumes && volume.isVirtual {
                    return
                }
                
                await sendNotification(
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
    
    func checkEjectedVolumes(old: [Volume], new: [Volume]) {
        if !AppSettings.shared.showMoveToTrashDialog {
            return
        }
        
        // Writable images are skipped because they can hold the user's own data
        let connectedImages = new.compactMap(\.diskImageURL)
        let dmgFiles = Set(old.filter(\.isDiskImageReadOnly).compactMap(\.diskImageURL)).filter({ url in
            !connectedImages.contains(url)
                && url.pathExtension.lowercased() == "dmg"
                && FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
        })
        if dmgFiles.isEmpty {
            return
        }
        
        Task {
            alert(
                alertStyle: .informational,
                messageText: String(localized: .foundTheFollowingDmgFiles),
                informativeText: dmgFiles.map({ ($0.path(percentEncoded: false) as NSString).abbreviatingWithTildeInPath }).sorted().joined(separator: "\n"),
                buttonTitle: String(localized: .moveToTrash),
                showCancelButton: true,
                hasDestructiveAction: true
            ) {
                for dmgFile in dmgFiles {
                    try? FileManager.default.trashItem(at: dmgFile, resultingItemURL: nil)
                }
                // Play the "Move to Trash" Sound
                AudioServicesPlaySystemSound(0x10)
            }
        }
    }
}
