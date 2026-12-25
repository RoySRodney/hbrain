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
    @State private var settingsModel = SettingsModel.shared

    var body: some Scene {
        WindowGroup {
            GameView(gameModel: gameModel)
                .environment(settingsModel)
        }
        .onChange(of: scenePhase, initial: true) {
            UIApplication.shared.isIdleTimerDisabled = scenePhase == .active
            if scenePhase == .active {
                TiltObserver.shared.startDeviceMotion()
            } else {
                TiltObserver.shared.stopDeviceMotion()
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
