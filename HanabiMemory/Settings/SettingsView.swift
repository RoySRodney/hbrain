//
//  SettingsView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import SwiftUI

struct SettingsView: View {
    @Environment(SettingsModel.self) var settingsModel: SettingsModel

    var body: some View {
        @Bindable var settingsModel = settingsModel

        Form {
            Section("UI") {
                cardOrderPicker
                tiltPicker
            }

            Section("Convention aides") {
                chopToggle
                markStartingHandToggle
            }

            Section("Game variants") {
                multiToggle
                blackToggle
            }
        }
    }

    @ViewBuilder private var cardOrderPicker: some View {
        @Bindable var settingsModel = settingsModel

        Picker(selection: $settingsModel.cardOrderSetting) {
            ForEach(SettingsModel.CardOrderSetting.allCases, id: \.self) {
                Label($0.title, systemImage: $0.systemImageName)
            }
        } label: {
            Label(
                settingsModel.cardOrderSetting.title,
                systemImage: settingsModel.cardOrderSetting.systemImageName
            )
        }
    }

    @ViewBuilder private var tiltPicker: some View {
        @Bindable var settingsModel = settingsModel

        Picker(selection: $settingsModel.tiltSetting) {
            ForEach(SettingsModel.TiltSetting.allCases, id: \.self) {
                Label($0.title, systemImage: $0.systemImageName)
            }
        } label: {
            Label(
                settingsModel.tiltSetting.title,
                systemImage: settingsModel.tiltSetting.systemImageName
            )
        }
    }

    @ViewBuilder private var multiToggle: some View {
        @Bindable var settingsModel = settingsModel

        Toggle("Multi variant", isOn: $settingsModel.multiSetting)
    }

    @ViewBuilder private var blackToggle: some View {
        @Bindable var settingsModel = settingsModel

        Toggle("Black variant", isOn: $settingsModel.blackSetting)
    }

    @ViewBuilder private var chopToggle: some View {
        @Bindable var settingsModel = settingsModel

        Toggle("Mark chop?", isOn: $settingsModel.chopSetting)
    }

    @ViewBuilder private var markStartingHandToggle: some View {
        @Bindable var settingsModel = settingsModel

        Toggle("Mark starting hand?", isOn: $settingsModel.markStartingHandSetting)
    }
}

#Preview(traits: .landscapeLeft) {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            SettingsView()
                .environment(SettingsModel.shared)
        }
}
