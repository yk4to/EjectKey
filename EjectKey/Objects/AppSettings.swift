//
//  AppSettings.swift
//  EjectKey
//
//  Created by Yuta Kato on 2022/08/07.
//

import Foundation
import Observation

// Reads through to UserDefaults because settings are also read off the main thread
@Observable
final class AppSettings {
    static let shared = AppSettings()
    
    private let userDefaults = UserDefaults.standard
    
    private init() {
        // Settings not listed here are off by default
        userDefaults.register(defaults: [
            "isFirstLaunch": true,
            "showEjectAllButton": true,
            "showEjectAllVolumesInDiskButtons": true,
            "sendWhenVolumeIsConnected": true,
            "sendWhenVolumeIsEjected": true,
            "doNotSendNotificationsAboutVirtualVolumes": true,
        ])
    }
    
    var isFirstLaunch: Bool {
        get { self["isFirstLaunch", \.isFirstLaunch] }
        set { self["isFirstLaunch", \.isFirstLaunch] = newValue }
    }
    var selectedSettingsPage: SettingsPage {
        get {
            access(keyPath: \.selectedSettingsPage)
            return userDefaults.string(forKey: "selectedSettingsPage").flatMap(SettingsPage.init) ?? .general
        }
        set {
            withMutation(keyPath: \.selectedSettingsPage) {
                userDefaults.set(newValue.rawValue, forKey: "selectedSettingsPage")
            }
        }
    }
    
    // Menu Bar
    var showNumberOfConnectedVolumes: Bool {
        get { self["showNumberOfConnectedVolumes", \.showNumberOfConnectedVolumes] }
        set { self["showNumberOfConnectedVolumes", \.showNumberOfConnectedVolumes] = newValue }
    }
    var doNotDisplayNumbersWhenNothingIsConnected: Bool {
        get { self["doNotDisplayNumbersWhenNothingIsConnected", \.doNotDisplayNumbersWhenNothingIsConnected] }
        set { self["doNotDisplayNumbersWhenNothingIsConnected", \.doNotDisplayNumbersWhenNothingIsConnected] = newValue }
    }
    var showEjectAllVolumesButton: Bool {
        get { self["showEjectAllButton", \.showEjectAllVolumesButton] }
        set { self["showEjectAllButton", \.showEjectAllVolumesButton] = newValue }
    }
    var showEjectAllVolumesInDiskButtons: Bool {
        get { self["showEjectAllVolumesInDiskButtons", \.showEjectAllVolumesInDiskButtons] }
        set { self["showEjectAllVolumesInDiskButtons", \.showEjectAllVolumesInDiskButtons] = newValue }
    }
    var showActionMenu: Bool {
        get { self["showActionMenu", \.showActionMenu] }
        set { self["showActionMenu", \.showActionMenu] = newValue }
    }
    var showDetailedInformation: Bool {
        get { self["showDetailedInformation", \.showDetailedInformation] }
        set { self["showDetailedInformation", \.showDetailedInformation] = newValue }
    }
    
    // Notifications
    var sendWhenVolumeIsConnected: Bool {
        get { self["sendWhenVolumeIsConnected", \.sendWhenVolumeIsConnected] }
        set { self["sendWhenVolumeIsConnected", \.sendWhenVolumeIsConnected] = newValue }
    }
    var sendWhenVolumeIsEjected: Bool {
        get { self["sendWhenVolumeIsEjected", \.sendWhenVolumeIsEjected] }
        set { self["sendWhenVolumeIsEjected", \.sendWhenVolumeIsEjected] = newValue }
    }
    var doNotSendNotificationsAboutVirtualVolumes: Bool {
        get { self["doNotSendNotificationsAboutVirtualVolumes", \.doNotSendNotificationsAboutVirtualVolumes] }
        set { self["doNotSendNotificationsAboutVirtualVolumes", \.doNotSendNotificationsAboutVirtualVolumes] = newValue }
    }
    var soundWhenSendingNotifications: Bool {
        get { self["soundWhenSendingNotifications", \.soundWhenSendingNotifications] }
        set { self["soundWhenSendingNotifications", \.soundWhenSendingNotifications] = newValue }
    }
    
    // Experimental
    var showQuitDialogWhenEjectionFails: Bool {
        get { self["showQuitDialogWhenEjectionFails", \.showQuitDialogWhenEjectionFails] }
        set { self["showQuitDialogWhenEjectionFails", \.showQuitDialogWhenEjectionFails] = newValue }
    }
    var showMoveToTrashDialog: Bool {
        get { self["showMoveToTrashDialog", \.showMoveToTrashDialog] }
        set { self["showMoveToTrashDialog", \.showMoveToTrashDialog] = newValue }
    }
    
    private subscript(key: String, keyPath: KeyPath<AppSettings, Bool>) -> Bool {
        get {
            access(keyPath: keyPath)
            return userDefaults.bool(forKey: key)
        }
        set {
            withMutation(keyPath: keyPath) {
                userDefaults.set(newValue, forKey: key)
            }
        }
    }
}
