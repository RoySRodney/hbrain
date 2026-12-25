//
//  HanabiMemoryApp.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI
import TipKit

@main
struct HanabiMemoryApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var gameModel = GameModel(saveURL: URL.applicationSupportDirectory.appending(path: "game-v1.json"))
    @State private var settingsModel = SettingsModel()
    @State private var tilt = TiltObserver()

    var body: some Scene {
        WindowGroup {
            GameView(gameModel: gameModel)
                .environment(settingsModel)
                .environment(tilt)
        }
        .onChange(of: scenePhase, initial: true) {
            if scenePhase == .background { gameModel.finishPendingSaves() }
            UIApplication.shared.isIdleTimerDisabled = scenePhase == .active
        }
        .onChange(of: scenePhase == .active && settingsModel.needsMotion, initial: true) { _, enabled in
            if enabled {
                tilt.startDeviceMotion()
            } else {
                tilt.stopDeviceMotion()
            }
        }
    }

    init() {
        do {
            // Configure and load all tips in the app.
            try Tips.configure()
        }
        catch {
            print("Error initializing tips: \(error)")
        }
    }
}
