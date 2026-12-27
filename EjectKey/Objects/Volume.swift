//
//  Volume.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

// ref: https://github.com/bradleybernard/EjectBar/blob/master/EjectBar/Classes/Volume.swift
// ref: https://github.com/nielsmouthaan/ejectify-macos/blob/main/ejectify/Model/ExternalVolume.swift
// ref: https://github.com/phu54321/Semulov/blob/master/SLListCulprits.m

import Cocoa
import IOKit.storage
import OSLog

nonisolated struct Volume: Sendable {
    
    let bsdName: String
    let name: String
    let url: URL
    let size: Int
    let diskSize: Int?
    let deviceProtocol: String
    let deviceModel: String
    let deviceVendor: String
    let devicePath: String
    let type: String
    let unitNumber: Int
    let isVirtual: Bool
    let isDiskImage: Bool
    let diskImageURL: URL?
    let isDiskImageReadOnly: Bool
    let isReadOnly: Bool
    
    init?(url: URL) {
        guard let resourceValues = try? url.resourceValues(forKeys: [.volumeIsInternalKey, .volumeIsReadOnlyKey, .volumeLocalizedFormatDescriptionKey]) else {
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
            let devicePath = diskInfo[kDADiskDescriptionDevicePathKey] as? String,
            let unitNumber = diskInfo[kDADiskDescriptionMediaBSDUnitKey] as? Int
        else {
            Logger.volumes.info("Skipped a volume because its disk could not be identified: \(url.path(percentEncoded: false))")
            return nil
        }
        
        // The volume can be ejected without these
        let deviceProtocol = diskInfo[kDADiskDescriptionDeviceProtocolKey] as? String ?? ""
        let deviceModel = diskInfo[kDADiskDescriptionDeviceModelKey] as? String ?? ""
        let deviceVendor = diskInfo[kDADiskDescriptionDeviceVendorKey] as? String ?? ""
        let type = resourceValues.volumeLocalizedFormatDescription ?? ""
        
        self.bsdName = bsdName
        self.name = name
        self.url = url
        self.size = size
        self.diskSize = Self.getDiskSize(of: disk)
        self.deviceProtocol = deviceProtocol
        self.deviceModel = deviceModel
        self.deviceVendor = deviceVendor
        self.devicePath = devicePath
        self.type = type
        self.unitNumber = unitNumber
        self.isReadOnly = resourceValues.volumeIsReadOnly ?? false
        self.isVirtual = deviceProtocol == "Virtual Interface"
        self.isDiskImage = self.isVirtual && deviceVendor == "Apple" && deviceModel == "Disk Image"
        self.diskImageURL = self.isDiskImage ? Self.getDiskImageURL(of: disk) : nil
        self.isDiskImageReadOnly = Self.diskImageProperty("image-format-read-only", of: disk) as? Bool ?? false
    }
    
    // Not the UUID, which some file systems lack and copies of a disk image share
    var id: String {
        bsdName
    }
    
    var icon: NSImage {
        NSWorkspace.shared.icon(forFile: url.path(percentEncoded: false))
    }
    
    var details: String {
        [type, size.formattedAsSize, isVirtual ? "" : deviceProtocol, bsdName].filter({ !$0.isEmpty }).joined(separator: "・")
    }
    
    @concurrent
    func getCapacity() async -> (available: Int, total: Int)? {
        // A new URL, because URLs cache their resource values
        let url = URL(filePath: url.path(percentEncoded: false))
        guard let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityKey, .volumeTotalCapacityKey]),
            let available = values.volumeAvailableCapacity,
            let total = values.volumeTotalCapacity,
            total > 0
        else {
            return nil
        }
        return (available, total)
    }
    
    @concurrent
    func unmount(unmountAndEject: Bool, withoutUI: Bool) async throws {
        let options: FileManager.UnmountOptions = [
            unmountAndEject ? .allPartitionsAndEjectDisk : [],
            withoutUI ? .withoutUI : [],
        ]

        do {
            try await FileManager.default.unmountVolume(at: url, options: options)
            Logger.volumes.notice("Unmounted \(bsdName, privacy: .public), ejecting the disk: \(unmountAndEject)")
        } catch {
            let pid = (error as NSError).userInfo[NSFileManagerUnmountDissentingProcessIdentifierErrorKey] as? pid_t
            Logger.volumes.error("Failed to unmount \(bsdName, privacy: .public): \(error.logCode, privacy: .public), refused by process \(pid ?? 0)")
            throw error
        }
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
    
    private static func getDiskSize(of disk: DADisk) -> Int? {
        let media = DADiskCopyIOMedia(disk)
        defer {
            IOObjectRelease(media)
        }
        var iterator = io_iterator_t()
        let options = IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)
        guard IORegistryEntryCreateIterator(media, kIOServicePlane, options, &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer {
            IOObjectRelease(iterator)
        }
        
        // A disk without partitions has no other media above it
        var size = property(kIOMediaSizeKey, of: media) as? Int
        // An APFS container is also a whole disk, but the physical one is above it
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer {
                IOObjectRelease(entry)
            }
            if IOObjectConformsTo(entry, kIOMediaClass) != 0,
                property(kIOMediaWholeKey, of: entry) as? Bool == true
            {
                size = property(kIOMediaSizeKey, of: entry) as? Int
            }
        }
        return size
    }
    
    private static func property(_ key: String, of entry: io_registry_entry_t) -> Any? {
        IORegistryEntryCreateCFProperty(entry, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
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
