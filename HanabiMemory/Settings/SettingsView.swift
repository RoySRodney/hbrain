//
//  SettingsView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        Form {
            Text("Hello, World!")
            // mark game starting cards
            // select tilt behaviour
            // toggle chop
            // select variants (toggle multi for now)
        }
    }
}

#Preview(traits: .landscapeLeft) {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            SettingsView()
        }
}
