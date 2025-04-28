//
//  CardView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI

struct CardView: View {
    @State private var isHighlightingRound: Round? = nil

    var card: Card

    var body: some View {
        cardShape
            .overlay {
                ZStack {
                    VStack {
                        colorsOverlay
                        implicitsOverlay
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
                        Text(numberTip.number.description)
                            .font(.title)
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
                        Text(numberTip.number.description)
                            .font(.title)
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
            HStack(spacing: 0) {
                ForEach(card.suiteTips, id: \.self) {
                    colorView($0)
                }
            }
            HStack(spacing: 0) {
                ForEach(card.suiteTips, id: \.self) {
                    miniColorView($0)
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
    }

    @ViewBuilder private func miniColorView(_ suiteTip: Card.SuiteHintViewModel) -> some View {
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
    }

    @ViewBuilder private var implicitsOverlay: some View {
        ForEach(card.implicitTips, id: \.self) {
            ImplicitNoteView(number: $0.number, suite: $0.suite)
        }
    }
}

#Preview(traits: .landscapeLeft) {
    HStack {
        CardView(
            card: Card(
                id: 0,
                notes: [
                    .init(
                        round: 1,
                        hint: .explicitHint(.number(.one))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.blue))
                    ),
                    .init(
                        round: 1,
                        hint: .explicitHint(.suite(.green))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.yellow))
                    ),
                ]
            )
        )
        CardView(card: Card(
            id: 0,
            notes: [
                .init(
                    round: 1,
                    hint: .explicitHint(.number(.four))
                ),
                .init(
                    round: 1,
                    hint: .implicit(.red, .four)
                ),
                .init(
                    round: 1,
                    hint: .implicit(.blue, .four)
                ),
                .init(
                    round: 1,
                    hint: .explicitHint(.suite(.blue))
                ),
                .init(
                    round: 1,
                    hint: .explicitHint(.suite(.green))
                ),
                .init(
                    round: 1,
                    hint: .explicitHint(.suite(.yellow))
                ),
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(
                    round: 1,
                    hint: .explicitHint(.number(.one))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.suite(.blue))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.suite(.green))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.suite(.yellow))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.suite(.white))
                ),
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(
                    round: 1,
                    hint: .explicitHint(.number(.one))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.suite(.blue))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.suite(.green))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.suite(.yellow))
                )
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(
                    round: 1,
                    hint: .negativeHint(.number(.four))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.number(.one))
                )
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(
                    round: 1,
                    hint: .negativeHint(.number(.four))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.number(.one))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.number(.three))
                ),
                .init(
                    round: 1,
                    hint: .negativeHint(.number(.two))
                )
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
                        .init(
                            round: 1,
                            hint: .explicitHint(.number(.one))
                        ),
                        .init(
                            round: 1,
                            hint: .negativeHint(.suite(.blue))
                        ),
                        .init(
                            round: 1,
                            hint: .explicitHint(.suite(.green))
                        ),
                        .init(
                            round: 1,
                            hint: .negativeHint(.suite(.yellow))
                        ),
                    ]
                )
            )
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(
                        round: 1,
                        hint: .explicitHint(.number(.four))
                    ),
                    .init(
                        round: 1,
                        hint: .implicit(.red, .four)
                    ),
                    .init(
                        round: 1,
                        hint: .implicit(.blue, .four)
                    ),
                    .init(
                        round: 1,
                        hint: .explicitHint(.suite(.blue))
                    ),
                    .init(
                        round: 1,
                        hint: .explicitHint(.suite(.green))
                    ),
                    .init(
                        round: 1,
                        hint: .explicitHint(.suite(.yellow))
                    ),
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(
                        round: 1,
                        hint: .explicitHint(.number(.one))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.blue))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.green))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.yellow))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.white))
                    ),
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(
                        round: 1,
                        hint: .explicitHint(.number(.one))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.blue))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.green))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.suite(.yellow))
                    )
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(
                        round: 1,
                        hint: .negativeHint(.number(.four))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.number(.one))
                    )
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(
                        round: 1,
                        hint: .negativeHint(.number(.four))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.number(.one))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.number(.three))
                    ),
                    .init(
                        round: 1,
                        hint: .negativeHint(.number(.two))
                    )
                ]
            ))
        }
    }
    .padding()
}
