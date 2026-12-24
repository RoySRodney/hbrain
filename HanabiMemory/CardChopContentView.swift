//
//  CardChopContentView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 24.12.26.
//

import SwiftUI
import TipKit

private class ChopVisibilityViewModel: ObservableObject {
    init() {
        TiltObserver.shared.tiltOpacity
            .receive(on: DispatchQueue.main)
            .map { opacity in
                switch SettingsModel.shared.chopSetting {
                case .enabled:
                    1
                case .tiltHidden:
                    opacity
                case .disabled:
                    0
                }
            }
            .assign(to: &$opacity)
    }

    @Published var opacity: CGFloat = 0
}

protocol ChopInteractor {
    func isChop(card: Card) -> Bool
    func setChopMove(for: Card, value: Bool)
}

extension GameModel: ChopInteractor {}

struct CardChopContentView: View {
    let interactor: any ChopInteractor
    let card: Card
    let isDisabled: Bool
    let tips: TipGroup

    @StateObject private var visibilityViewModel = ChopVisibilityViewModel()

    var body: some View {
        Group {
            if interactor.isChop(card: card) {
                Menu("Chop") {
                    Button("Chop Move") {
                        interactor.setChopMove(for: card, value: true)
                    }
                }
            }

            if card.isChopMoved {
                Menu("Chop Moved") {
                    Button("Undo chop move") {
                        interactor.setChopMove(for: card, value: false)
                    }
                }
            }
        }
        .font(.caption.bold())
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(Color(.Theme.background), in: Capsule())
        .disabled(isDisabled)
        .popoverTip(tips.currentTip as? ChopTip)
        .opacity(visibilityViewModel.opacity)
    }
}
