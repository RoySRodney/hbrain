//
//  CardChopContentView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 24.12.26.
//

import SwiftUI
import TipKit

protocol ChopInteractor {
    func isChop(card: Card) -> Bool
    func setChopMove(for: Card, value: Bool)
}

extension GameModel: ChopInteractor {}

struct CardChopContentView: View {
    let interactor: any ChopInteractor
    let card: Card
    let isDisabled: Bool
    let tips: TipGroup?
    let previewChop: Bool?


    var body: some View {
        Group {
            if previewChop ?? interactor.isChop(card: card) {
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
        .popoverTip(tips?.currentTip as? ChopTip)
        .modifier(TiltVisibility(.chop))
    }
}
