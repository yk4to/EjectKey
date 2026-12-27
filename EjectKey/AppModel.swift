//
//  Appswift
//  EjectKey
//
//  Created by Yuta Kato on 2022/11/02.
//

import Observation
import UserNotifications

@MainActor
@Observable
final class AppModel {
    
    var allVolumes: [Volume] = []
    var units: [Unit] = []
    var ejectingVolumeIds: Set<String> = []
    var failedVolumeIds: Set<String> = []
    @ObservationIgnored var quitDialogVolumeIds: Set<String> = []
    @ObservationIgnored var lastUnmounts: [String: Task<Bool, Error>] = [:]
    
    let userNotificationCenter = UNUserNotificationCenter.current()
    
    init() {
        // For debug
        // AppSettings.shared.isFirstLaunch = true
        
        if AppSettings.shared.isFirstLaunch {
            // Request permissions
            requestNotificationAuth()
            
            AppSettings.shared.isFirstLaunch = false
        }
        
        setVolumeObservers()
        setShortcutObservers()
        setUnitsAndVolumes()
    }
}
