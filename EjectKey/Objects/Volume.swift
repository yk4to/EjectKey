//
//  Volume.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

// ref: https://github.com/bradleybernard/EjectBar/blob/master/EjectBar/Classes/Volume.swift
// ref: https://github.com/nielsmouthaan/ejectify-macos/blob/main/ejectify/Model/ExternalVolume.swift
// ref: https://github.com/phu54321/Semulov/blob/master/SLListCulprits.m
// ref: https://github.com/CloverHackyColor/CloverBootloader/blob/master/CloverApp/Clover/Disks.swift

import Cocoa
import IOKit.kext

nonisolated struct Volume: Sendable {
    
    let bsdName: String
    let name: String
    let url: URL
    let size: Int
    let deviceProtocol: String
    let deviceModel: String
    let deviceVendor: String
    let devicePath: String
    let type: String
    let unitNumber: Int
    let id: String
    let isVirtual: Bool
    let isDiskImage: Bool
    private let iconBundleIdentifier: String?
    private let iconFileName: String?
    
    init?(url: URL) {
        guard let resourceValues = try? url.resourceValues(forKeys: [.volumeIsInternalKey, .volumeLocalizedFormatDescriptionKey]) else {
            return nil
        }
        
        let isInternalVolume = resourceValues.volumeIsInternal ?? false
        
        if isInternalVolume {
            return nil
        }
        
        guard let session = DASessionCreate(kCFAllocatorDefault),
            let disk = DADiskCreateFromVolumePath(kCFAllocatorDefault, session, url as CFURL),
            let diskInfo = DADiskCopyDescription(disk) as? [NSString: Any],
            let name = diskInfo[kDADiskDescriptionVolumeNameKey] as? String,
            let bsdName = diskInfo[kDADiskDescriptionMediaBSDNameKey] as? String,
            let size = diskInfo[kDADiskDescriptionMediaSizeKey] as? Int,
            let deviceProtocol = diskInfo[kDADiskDescriptionDeviceProtocolKey] as? String,
            let deviceModel = diskInfo[kDADiskDescriptionDeviceModelKey] as? String,
            let deviceVendor = diskInfo[kDADiskDescriptionDeviceVendorKey] as? String,
            let devicePath = diskInfo[kDADiskDescriptionDevicePathKey] as? String,
            let unitNumber = diskInfo[kDADiskDescriptionMediaBSDUnitKey] as? Int,
            let idVal = diskInfo[kDADiskDescriptionVolumeUUIDKey]
        else {
            return nil
        }
        
        let uuid = idVal as! CFUUID
        guard let cfID = CFUUIDCreateString(kCFAllocatorDefault, uuid) else {
            return nil
        }
        let id = cfID as String
        
        let type = resourceValues.volumeLocalizedFormatDescription ?? ""
        
        self.bsdName = bsdName
        self.name = name
        self.url = url
        self.size = size
        self.deviceProtocol = deviceProtocol
        self.deviceModel = deviceModel
        self.deviceVendor = deviceVendor
        self.devicePath = devicePath
        self.type = type
        self.unitNumber = unitNumber
        self.id = id
        self.isVirtual = deviceProtocol == "Virtual Interface"
        self.isDiskImage = self.isVirtual && deviceVendor == "Apple" && deviceModel == "Disk Image"
        
        let iconDict = diskInfo[kDADiskDescriptionMediaIconKey] as? NSDictionary
        self.iconBundleIdentifier = iconDict?[kCFBundleIdentifierKey as String] as? String
        self.iconFileName = iconDict?[kIOBundleResourceFileKey] as? String
    }
    
    var icon: NSImage? {
        if let iconPath = getIconPath() {
            return NSImage(byReferencingFile: iconPath)
        } else {
            return nil
        }
    }
    
    @concurrent
    func unmount(unmountAndEject: Bool, withoutUI: Bool) async throws {
        let options: FileManager.UnmountOptions = [
            unmountAndEject ? .allPartitionsAndEjectDisk : [],
            withoutUI ? .withoutUI : [],
        ]

        try await FileManager.default.unmountVolume(at: url, options: options)
    }
    
    private func getIconPath() -> String? {
        let iconPath = url.appending(path: "/.VolumeIcon.icns").path()
        
        if FileManager.default.fileExists(atPath: iconPath) {
            return iconPath
        }
        
        if let iconBundleIdentifier, let iconFileName {
            let fileName = iconFileName as NSString
            
            let bundleUrl =
                Unmanaged.takeRetainedValue(KextManagerCreateURLForBundleIdentifier(kCFAllocatorDefault, iconBundleIdentifier as CFString))() as URL
            if let bundle = Bundle(url: bundleUrl),
                let iconPath = bundle.path(forResource: fileName.deletingPathExtension, ofType: fileName.pathExtension)
            {
                return iconPath
            }
        }
        return nil
    }
    
    // Off the main thread because lsof can take a long time
    @concurrent
    func getCulpritApps() async -> [NSRunningApplication] {
        let volumePath = url.path(percentEncoded: false)
        let command = Command("/usr/sbin/lsof", ["-Fn", "+D", volumePath])
        
        guard let result = command.run() else {
            return []
        }
        
        let lines = result.components(separatedBy: .newlines)
        
        let pids = lines.compactMap({ line in
            if line.starts(with: "p") {
                return Int32(line.dropFirst(1))
            } else {
                return nil
            }
        }).unique
        
        let apps = pids.compactMap({ NSRunningApplication(processIdentifier: $0) })
        
        return apps
    }
    
    @concurrent
    func findDmgFiles() async -> [URL] {
        let fileManager = FileManager.default
        guard let downloadsDir = fileManager.urls(for: .downloadsDirectory, in: .userDomainMask).first,
            let files = try? fileManager.contentsOfDirectory(atPath: downloadsDir.path())
        else {
            return []
        }
        
        let fixedVolumeName = name.lowercased().replacingOccurrences(of: " ", with: "[ -_]*")
        guard let regex = try? Regex("\(fixedVolumeName).*\\.dmg$") else {
            return []
        }
        
        return files.filter({ $0.lowercased().firstMatch(of: regex) != nil }).map({ downloadsDir.appending(path: $0) })
    }
}
