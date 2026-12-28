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
        eject([volume], ejectsDisk: false)
    }
    
    func ejectAll() {
        for unit in units {
            ejectAllVolumeInDisk(unit)
        }
    }
    
    func ejectAllVolumeInDisk(_ unit: Unit) {
        if ejectingVolumeIds.isDisjoint(with: unit.volumes.map(\.id)) {
            eject(unit.volumes, ejectsDisk: true)
        } else {
            unit.volumes.forEach(eject)
        }
    }
    
    private func eject(_ volumes: [Volume], ejectsDisk: Bool) {
        let ids = volumes.map(\.id)
        guard ejectingVolumeIds.isDisjoint(with: ids) else {
            return
        }
        ejectingVolumeIds.formUnion(ids)
        failedVolumeIds.subtract(ids)
        // Can no longer be read once the volume is gone
        let icon = volumes.first?.icon
        
        Task {
            do {
                let diskWasEjected = try await unmount(volumes, ejectsDisk: ejectsDisk)
                await notifyEjected(volumes, icon: icon, diskWasEjected: diskWasEjected)
            } catch {
                failedVolumeIds.formUnion(ids)
                await notifyEjectionFailed(volumes, icon: icon, error: error)
                await showQuitDialog(for: volumes, error: error)
            }
        }
    }
    
    // One at a time per disk, because only the last volume ejects the disk
    private func unmount(_ volumes: [Volume], ejectsDisk: Bool) async throws -> Bool {
        let ids = volumes.map(\.id)
        let devicePath = volumes[0].devicePath
        let previous = lastUnmounts[devicePath]
        
        let task = Task {
            _ = await previous?.result
            
            let mountedVolumes = mountedVolumes().filter({ $0.devicePath == devicePath })
            // Once a volume is gone, its path belongs to the startup disk
            guard let volume = mountedVolumes.first(where: { ids.contains($0.id) }) else {
                return mountedVolumes.isEmpty
            }
            let ejectsDisk = ejectsDisk || mountedVolumes.count == 1
            // Ejecting the disk through one of its volumes also unmounts the others
            try await volume.unmount(unmountAndEject: ejectsDisk, withoutUI: false)
            return ejectsDisk
        }
        lastUnmounts[devicePath] = task
        defer {
            ejectingVolumeIds.subtract(ids)
            if lastUnmounts[devicePath] == task {
                lastUnmounts[devicePath] = nil
            }
        }
        return try await task.value
    }
    
    private func sendsEjectionNotifications(about volumes: [Volume]) -> Bool {
        let settings = AppSettings.shared
        return settings.sendWhenVolumeIsEjected
            && !(settings.doNotSendNotificationsAboutVirtualVolumes && volumes.contains(where: \.isVirtual))
    }
    
    private func notifyEjected(_ volumes: [Volume], icon: NSImage?, diskWasEjected: Bool) async {
        if !sendsEjectionNotifications(about: volumes) {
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
            icon: icon,
            sound: .default,
            identifier: UUID().uuidString
        )
    }
    
    private func notifyEjectionFailed(_ volumes: [Volume], icon: NSImage?, error: Error) async {
        if !sendsEjectionNotifications(about: volumes) {
            return
        }
        
        await sendNotification(
            title: String(localized: .failedToEjectVol(volumeName: names(of: volumes))),
            body: error.localizedDescription,
            icon: icon,
            sound: .defaultCritical,
            identifier: UUID().uuidString
        )
    }
    
    private func showQuitDialog(for volumes: [Volume], error: Error) async {
        let ids = volumes.map(\.id)
        guard AppSettings.shared.showQuitDialogWhenEjectionFails, quitDialogVolumeIds.isDisjoint(with: ids) else {
            return
        }
        quitDialogVolumeIds.formUnion(ids)
        defer {
            quitDialogVolumeIds.subtract(ids)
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
        
        let isConfirmed = await confirm(
            alertStyle: .warning,
            messageText: String(localized: .theFollowingApplicationsAreUsingVol(volumeName: names(of: volumes))),
            informativeText: infoText,
            buttonTitle: String(localized: .quit)
        )
        if isConfirmed {
            culpritApps.forEach({ $0.terminate() })
        }
    }
    
    private func names(of volumes: [Volume]) -> String {
        volumes.map(\.name).joined(separator: ", ")
    }
    
    private func mountedVolumes() -> [Volume] {
        let mountedVolumeURLs = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: .skipHiddenVolumes)
        return mountedVolumeURLs?.compactMap(Volume.init) ?? []
    }
    
    func setUnitsAndVolumes() {
        allVolumes = mountedVolumes()
        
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
                    continue
                }
                
                await sendNotification(
                    title: String(localized: .volumeConnected),
                    body: volume.isVirtual
                        ? String(localized: .volIsAVirtualInterface(volumeName: volume.name))
                        : String(localized: .volIsAPhysicalDevice(volumeName: volume.name)),
                    icon: volume.icon,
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
            let isConfirmed = await confirm(
                alertStyle: .informational,
                messageText: String(localized: .foundTheFollowingDmgFiles),
                informativeText: dmgFiles.map({ ($0.path(percentEncoded: false) as NSString).abbreviatingWithTildeInPath }).sorted().joined(separator: "\n"),
                buttonTitle: String(localized: .moveToTrash)
            )
            if isConfirmed {
                await moveToTrash(dmgFiles)
            }
        }
    }
    
    private func moveToTrash(_ dmgFiles: Set<URL>) async {
        // An image can be opened again or removed while the dialog is shown
        let connectedImages = mountedVolumes().compactMap(\.diskImageURL)
        let remainingFiles = dmgFiles.filter({ url in
            !connectedImages.contains(url) && FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
        })
        
        var hasMovedFile = false
        for dmgFile in remainingFiles {
            do {
                try FileManager.default.trashItem(at: dmgFile, resultingItemURL: nil)
                hasMovedFile = true
            } catch {
                await run(NSAlert(error: error))
            }
        }
        if hasMovedFile {
            // Play the "Move to Trash" Sound
            AudioServicesPlaySystemSound(0x10)
        }
    }
}
