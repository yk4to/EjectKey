//
//  UpdaterViewModel.swift
//  EjectKey
//
//  Created by Yuta Kato on 2023/01/02.
//

// ref: https://sparkle-project.org/documentation/programmatic-setup/
// ref: https://github.com/RobotsAndPencils/XcodesApp/blob/main/Xcodes/Frontend/Preferences/UpdatesPreferencePane.swift

import Combine
import Observation
import Sparkle

// This view model class publishes when new updates can be checked by the user
@MainActor
@Observable
final class UpdaterViewModel {
    private let updaterController: SPUStandardUpdaterController
    
    private(set) var canCheckForUpdates = false
    
    @ObservationIgnored private var cancellable: AnyCancellable?
    
    var automaticallyChecksForUpdates: Bool {
        get {
            access(keyPath: \.automaticallyChecksForUpdates)
            return updaterController.updater.automaticallyChecksForUpdates
        }
        set(newValue) {
            withMutation(keyPath: \.automaticallyChecksForUpdates) {
                updaterController.updater.automaticallyChecksForUpdates = newValue
            }
        }
    }
    
    init() {
        updaterController = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
        
        cancellable = updaterController.updater.publisher(for: \.canCheckForUpdates)
            .sink { [weak self] in self?.canCheckForUpdates = $0 }
        
        if automaticallyChecksForUpdates {
            updaterController.updater.checkForUpdatesInBackground()
        }
        
        updaterController.updater.clearFeedURLFromUserDefaults()
    }
    
    func checkForUpdates() {
        if canCheckForUpdates {
            updaterController.checkForUpdates(nil)
        }
    }
}
