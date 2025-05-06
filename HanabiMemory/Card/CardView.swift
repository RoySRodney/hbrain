//
//  CardView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI
import Combine

class CardViewVisibilityViewModel: ObservableObject {
    init() {
        TiltObserver.shared.tiltOpacity
            .receive(on: DispatchQueue.main)
            .map { opacity in
                if TiltObserver.shared.isTiltDisabled {
                    1
                } else {
                    opacity
                }
            }
            .assign(to: &$opacity)
    }

    @Published var opacity: CGFloat = 0

    var cancleables = Set<AnyCancellable>()
}

struct CardView: View {
    @StateObject private var visibilityViewModel = CardViewVisibilityViewModel()
    var card: Card

    var body: some View {
        cardShape
            .overlay {
                ZStack {
                    VStack {
                        colorsOverlay
                        implicitsOverlay
                            .opacity(visibilityViewModel.opacity)
                        numbersOverlay
                    }
                    .padding(8)

                    activeBorder
                        .opacity(card.isActive ? 1 : 0)
                }
            }
    }

    @ViewBuilder private var cardShape: some View {
        RoundedRectangle(cornerRadius: 8)
            .aspectRatio(0.707, contentMode: .fit)
            .foregroundStyle(Color.gray)
    }

    @ViewBuilder private var activeBorder: some View {
        RoundedRectangle(cornerRadius: 8)
            .stroke(.yellow, lineWidth: 4)
    }

    @ViewBuilder private var numbersOverlay: some View {
        ViewThatFits {
            HStack(spacing: 4) {
                ForEach(card.numberTips, id: \.self) { numberTip in
                    if numberTip.isNegativeTip {
                        Image(systemName: "circle.slash")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.5)
                            .background {
                                Text(numberTip.number.description)
                                    .padding(.horizontal, 5)
                            }
                            .padding(.horizontal, -1)
                    } else {
                        VStack(spacing: 0) {
                            Text(numberTip.number.description)
                                .font(.title)
                            if numberTip.touchedWhileChop {
                                Text("C")
                            }
                        }
                    }
                }
            }

            HStack(spacing: 2) {
                ForEach(card.numberTips, id: \.self) { numberTip in
                    if numberTip.isNegativeTip {
                        Image(systemName: "circle.slash")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.5)
                            .background {
                                Text(numberTip.number.description)
                                    .font(.footnote)
                                    .padding(.horizontal, 1)
                            }
                            .padding(.horizontal, -1)
                    } else {
                        VStack(spacing: 0) {
                            Text(numberTip.number.description)
                                .font(.title)
                            if numberTip.touchedWhileChop {
                                Text("C")
                            }
                        }
                    }
                }
            }
        }
        .fontWeight(.semibold)
        .frame(maxHeight: 20, alignment: .bottom)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .bottomTrailing
        )
    }

    @ViewBuilder private var colorsOverlay: some View {
        ViewThatFits {
            HStack(alignment: .top, spacing: 0) {
                ForEach(card.suiteTips, id: \.self) {
                    colorView($0)
                }
            }
            HStack(alignment: .top, spacing: 0) {
                ForEach(card.suiteTips, id: \.self) {
                    miniColorView($0)
                }
            }
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(card.suiteTips.enumerated().filter {
                        $0.0 % 2 == 0
                    }, id: \.1.self) {
                        miniColorView($0.1)
                    }
                }
                HStack(alignment: .top, spacing: 0) {
                    ForEach(card.suiteTips.enumerated().filter {
                        $0.0 % 2 == 1
                    }, id: \.1.self) {
                        miniColorView($0.1)
                    }
                }
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
    }

    @ViewBuilder private func colorView(_ suiteTip: Card.SuiteHintViewModel) -> some View {
        VStack(spacing: 0) {
            suiteTip.suite.icon
                .resizable()
                .scaledToFit()
                .frame(height: 30)
                .fixedSize()
                .padding(4)
                .background(suiteTip.suite.color, in: Circle())
                .padding(2)
                .overlay {
                    if suiteTip.isNegativeTip {
                        Image(systemName: "circle.slash")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.5)
                    }
                }
            if suiteTip.touchedWhileChop {
                Text("C")
            }
        }
    }

    @ViewBuilder private func miniColorView(_ suiteTip: Card.SuiteHintViewModel) -> some View {
        VStack(spacing: 0) {
            suiteTip.suite.icon
                .resizable()
                .scaledToFit()
                .frame(height: 15)
                .fixedSize()
                .padding(2)
                .background(suiteTip.suite.color, in: Circle())
                .padding(2)
                .overlay {
                    if suiteTip.isNegativeTip {
                        Image(systemName: "circle.slash")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.7)
                    }
                }
            if suiteTip.touchedWhileChop {
                Text("C")
            }
        }
    }

    @ViewBuilder private var implicitsOverlay: some View {
        ForEach(card.implicitTips, id: \.self) {
            ImplicitNoteView(numbers: $0.numbers, suites: $0.suites)
        }
    }
}

#Preview(traits: .landscapeLeft) {
    HStack {
        CardView(
            card: Card(
                id: 0,
                notes: [
                    .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.number(.one))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.blue))),
                    .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.suite(.green))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.yellow))),
                ]
            )
        )
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.number(.four))),
                .init(round: 1, touchedWhileChop: false, hint: .implicit(.red, .four)),
                .init(round: 1, touchedWhileChop: false, hint: .implicit(.blue, .four)),
                .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.suite(.blue))),
                .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.suite(.green))),
                .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.suite(.yellow))),
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.number(.one))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.blue))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.green))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.yellow))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.white))),
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.number(.one))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.blue))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.green))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.yellow)))
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.four))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.one)))
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.four))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.one))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.three))),
                .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.two)))
            ]
        ))
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    VStack {
        HStack {
            CardView(
                card: Card(
                    id: 0,
                    notes: [
                        .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.number(.one))),
                        .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.blue))),
                        .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.suite(.green))),
                        .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.yellow))),
                    ]
                )
            )
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.number(.four))),
                    .init(round: 1, touchedWhileChop: false, hint: .implicit(.red, .four)),
                    .init(round: 1, touchedWhileChop: false, hint: .implicit(.blue, .four)),
                    .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.suite(.blue))),
                    .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.suite(.green))),
                    .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.suite(.yellow))),
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.number(.one))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.blue))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.green))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.yellow))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.white))),
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, touchedWhileChop: false, hint: .explicitHint(.number(.one))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.blue))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.green))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.suite(.yellow)))
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.four))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.one)))
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.four))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.one))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.three))),
                    .init(round: 1, touchedWhileChop: false, hint: .negativeHint(.number(.two)))
                ]
            ))
        }
    }
    .padding()
}
