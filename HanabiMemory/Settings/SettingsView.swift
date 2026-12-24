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
        .overlay(alignment: .top) {
            Group {
                if isToastingResetButtonSuccess {
                    Text("Tips reset!")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .foregroundStyle(Color(.Theme.buttonText))
                        .background(Color(.Theme.primaryButtonBackground))
                        .clipShape(Capsule())
                        .padding()
                        .transition(.move(edge: .top))
                }
            }
            .animation(.easeInOut, value: isToastingResetButtonSuccess)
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

    @State private var isResetTipsButtonInProgress = false
    @State private var isToastingResetButtonSuccess = false

    @ViewBuilder private var resetTipsButton: some View {
        Button("Reset tips", systemImage: "questionmark.circle") {
            isResetTipsButtonInProgress = true
            Task { @MainActor in
                defer {
                    isResetTipsButtonInProgress = false
                }

                let tips = getAllTips()
                for tip in tips {
                    await tip.resetEligibility()
                }
            }
        }
        .overlay {
            if isResetTipsButtonInProgress {
                ProgressView()
            }
        }
        .onChange(of: isResetTipsButtonInProgress) { _, newValue in
            if newValue {
                isToastingResetButtonSuccess = true
                Task {
                    try? await Task.sleep(for: .seconds(2))
                    isToastingResetButtonSuccess = false
                }
            }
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
