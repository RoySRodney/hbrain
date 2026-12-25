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
    @State private var gameModel = GameModel(saveURL: URL.applicationSupportDirectory.appending(path: "game-v1.json"))
    @State private var settingsModel = SettingsModel.shared

    var body: some Scene {
        WindowGroup {
            GameView(
                gameModel: gameModel
            )
            .onAppear {
                UIApplication.shared.isIdleTimerDisabled = true
                TiltObserver.shared.startDeviceMotion()
            }
            .environment(settingsModel)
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
