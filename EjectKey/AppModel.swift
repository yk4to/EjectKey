//
//  Appswift
//  EjectKey
//
//  Created by Yuta Kato on 2022/11/02.
//

import Combine
import UserNotifications

final class AppModel: ObservableObject {
    
    @Published var allVolumes: [Volume] = []
    @Published var units: [Unit] = []
    
    let userNotificationCenter = UNUserNotificationCenter.current()
    
    @MainActor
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
