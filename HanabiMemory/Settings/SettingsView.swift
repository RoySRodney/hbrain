//
//  SettingsView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import SwiftUI

struct SettingsView: View {
    @Environment(SettingsModel.self) var settingsModel: SettingsModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settingsModel = settingsModel

        Form {
            Section("UI") {
                cardOrderPicker
                tiltPicker
                chopPicker
                Picker("Suit icons", selection: $settingsModel.suitIconStyle) {
                    Text("Original").tag(SettingsModel.SuitIconStyle.original)
                    Text("Fireworks").tag(SettingsModel.SuitIconStyle.fireworks)
                }
                Toggle(isOn: $settingsModel.revealKnownCards) {
                    Text("Reveal known cards")
                    Text("Flip to the illustrated face when only one rank and suit are possible.")
                }
                resetTipsButton
            }
            .listRowBackground(Color(.Theme.cardBackground))

            Section("Convention aides") {
                markStartingHandToggle
            }
            .listRowBackground(Color(.Theme.cardBackground))

            Section("Game variants") {
                multiToggle
                blackToggle
            }
            .listRowBackground(Color(.Theme.cardBackground))
        }
        .scrollContentBackground(.hidden)
        .background(Color(.Theme.background))
        .tint(Color(.Theme.primaryButtonBackground))
        .safeAreaInset(edge: .top, alignment: .trailing) {
            Button("Dismiss settings", systemImage: "x.circle", role: .close) {
                dismiss()
            }
            .padding()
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
        .accessibilityIdentifier("cardOrder")
    }

    @ViewBuilder private var chopPicker: some View {
        @Bindable var settingsModel = settingsModel

        Picker(selection: $settingsModel.chopSetting) {
            ForEach(SettingsModel.ChopSetting.allCases, id: \.self) {
                Label($0.title, systemImage: $0.systemImageName)
            }
        } label: {
            Label(
                settingsModel.chopSetting.title,
                systemImage: settingsModel.chopSetting.systemImageName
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

    @State private var isPresentingResetTipsDialog = false

    @ViewBuilder private var resetTipsButton: some View {
        Button("Restart app tutorial", systemImage: "questionmark.circle") {
            isPresentingResetTipsDialog = true
        }
        .confirmationDialog(
            "Restart app tutorial?",
            isPresented: $isPresentingResetTipsDialog,
            titleVisibility: .visible,
        ) {
            Button("OK", role: .confirm) {
                Task { @MainActor in
                    let tips = getAllTips()
                    for tip in tips {
                        await tip.resetEligibility()
                    }
                    dismiss()
                }
            }
            Button("Umm no actually", role: .cancel) {}
        }
    }

    @ViewBuilder private var multiToggle: some View {
        @Bindable var settingsModel = settingsModel

        Toggle("Multi variant", isOn: $settingsModel.gameRules.isMulticolorEnabled)
    }

    @ViewBuilder private var blackToggle: some View {
        @Bindable var settingsModel = settingsModel

        Toggle("Black variant", isOn: $settingsModel.gameRules.isBlackSuitEnabled)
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
                .environment(SettingsModel(defaults: nil))
        }
}
