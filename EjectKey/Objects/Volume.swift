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
    let diskImageURL: URL?
    let isDiskImageReadOnly: Bool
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
        self.diskImageURL = self.isDiskImage ? Self.getDiskImageURL(of: disk) : nil
        self.isDiskImageReadOnly = Self.diskImageProperty("image-format-read-only", of: disk) as? Bool ?? false
        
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
    
    // Off the main thread because every process has to be checked
    @concurrent
    func getCulpritApps() async -> [NSRunningApplication] {
        let volumePath = url.path(percentEncoded: false)
        // Files opened only for events do not prevent the volume from being unmounted
        let flags = UInt32(PROC_LISTPIDSPATH_PATH_IS_VOLUME | PROC_LISTPIDSPATH_EXCLUDE_EVTONLY)
        
        let maxSize = proc_listpidspath(UInt32(PROC_ALL_PIDS), 0, volumePath, flags, nil, 0)
        if maxSize <= 0 {
            return []
        }
        
        var pids = [pid_t](repeating: 0, count: Int(maxSize) / MemoryLayout<pid_t>.stride)
        let size = proc_listpidspath(UInt32(PROC_ALL_PIDS), 0, volumePath, flags, &pids, maxSize)
        if size <= 0 {
            return []
        }
        
        return pids.prefix(Int(size) / MemoryLayout<pid_t>.stride).compactMap({ NSRunningApplication(processIdentifier: $0) })
    }
    
    private static func diskImageProperty(_ key: String, of disk: DADisk) -> Any? {
        let media = DADiskCopyIOMedia(disk)
        defer {
            IOObjectRelease(media)
        }
        let options = IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)
        return IORegistryEntrySearchCFProperty(media, kIOServicePlane, key as CFString, kCFAllocatorDefault, options)
    }
    
    private static func getDiskImageURL(of disk: DADisk) -> URL? {
        // macOS has two disk image drivers, which publish the file in different ways
        if let url = diskImageProperty("DiskImageURL", of: disk) as? String {
            return URL(string: url)
        } else if let path = diskImageProperty("image-path", of: disk) as? Data {
            return URL(filePath: String(decoding: path, as: UTF8.self))
        } else {
            return nil
        }
    }
}
