//
//  Appswift
//  EjectKey
//
//  Created by Yuta Kato on 2022/11/02.
//

import Defaults
import UserNotifications

final class AppModel: ObservableObject {
    
    @Published var allVolumes: [Volume] = []
    @Published var units: [Unit] = []
    
    let userNotificationCenter = UNUserNotificationCenter.current()
    
    init() {
        // For debug
        // Defaults[.isFirstLaunch] = true
        
        if Defaults[.isFirstLaunch] {
            // Request permissions
            requestNotificationAuth()
            
            Defaults[.isFirstLaunch] = false
        }
        
        setVolumeObservers()
        setShortcutObservers()
        setUnitsAndVolumes()
    }
}
