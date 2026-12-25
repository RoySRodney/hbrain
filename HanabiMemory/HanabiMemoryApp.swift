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
    @State private var gameModel: GameModel
    @State private var settingsModel: SettingsModel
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
        #if DEBUG
        if let token = ProcessInfo.processInfo.environment["HANABI_UI_TEST"],
           let session = UUID(uuidString: token) {
            let url = URL.temporaryDirectory.appending(path: session.uuidString + ".json")
            let game = GameModel(saveURL: url)
            if game.handCardIDs.isEmpty { game.startGame(handSize: 4) }
            let settings = SettingsModel(defaults: nil)
            settings.tiltSetting = .alwaysVisible
            _gameModel = State(initialValue: game)
            _settingsModel = State(initialValue: settings)
            Tips.hideAllTipsForTesting()
            try? Tips.configure()
            return
        }
        #endif

        _gameModel = State(initialValue: GameModel(saveURL: URL.applicationSupportDirectory.appending(path: "game.json")))
        _settingsModel = State(initialValue: SettingsModel())
        do {
            // Configure and load all tips in the app.
            try Tips.configure()
        }
        catch {
            print("Error initializing tips: \(error)")
        }
    }
}
