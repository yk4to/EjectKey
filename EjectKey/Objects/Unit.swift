//
//  Unit.swift
//  EjectKey
//
//  Created by Yuta Kato on 2023/01/02.
//

import Foundation

nonisolated struct Unit: Sendable {
    let deviceModel: String
    let deviceVendor: String
    let deviceProtocol: String
    let devicePath: String
    let isDiskImage: Bool
    let size: Int?
    let volumes: [Volume]
    let numbers: [Int]
    let minNumber: Int
    
    init(devicePath: String, allVolumes: [Volume]) {
        self.devicePath = devicePath
        
        self.volumes = allVolumes.filter { $0.devicePath == devicePath }
        
        let firstVolume = self.volumes.first!
        self.deviceModel = firstVolume.deviceModel
        self.deviceVendor = firstVolume.deviceVendor
        self.deviceProtocol = firstVolume.deviceProtocol
        self.isDiskImage = firstVolume.isDiskImage
        self.size = firstVolume.diskSize
        
        self.numbers = Set(volumes.map(\.unitNumber)).sorted()
        self.minNumber = numbers.min() ?? 0
    }
}
