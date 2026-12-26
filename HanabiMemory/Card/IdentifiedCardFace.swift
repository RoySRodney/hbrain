import SwiftUI

struct IdentifiedCardFace: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.colorScheme) private var colorScheme
    let identity: CardKnowledge.Identity
    let showChop: Bool

    private var original: Bool { settings.suitIconStyle == .original }
    private var dark: Bool { colorScheme == .dark }
    private var paper: Color {
        dark ? Color(red: 0.79, green: 0.76, blue: 0.70) : Color(red: 1, green: 0.97, blue: 0.88)
    }

    var body: some View {
        let artwork = FireworkPrint(suit: identity.suit, original: original, dark: dark)
        GeometryReader { proxy in
            let width = proxy.size.width
            let margin = width * (original ? 0.052 : 0.012)
            ZStack {
                paper
                Canvas { context, size in
                    artwork.draw(in: &context, size: size, rank: identity.rank)
                }
                .clipShape(RoundedRectangle(cornerRadius: original ? 4 : 7))
                .padding(margin)

                VStack {
                    indices(width: width, color: artwork.indexColor)
                    Spacer(minLength: 0)
                    indices(width: width, color: artwork.indexColor)
                        .rotationEffect(.degrees(180))
                }
                .padding(margin + width * 0.034)

                if showChop {
                    Text("C")
                        .font(.system(size: width * 0.09, weight: .bold, design: .rounded))
                        .foregroundStyle(.indigo)
                        .padding(width * 0.025)
                        .background(paper, in: Circle())
                        .frame(maxHeight: .infinity, alignment: .top)
                        .padding(.top, margin + 4)
                }
            }
        }
    }

    private func indices(width: CGFloat, color: Color) -> some View {
        let digitSize = width * (original ? 0.19 : 0.145)
        let symbolSize = width * (original ? 0.115 : 0.085)
        return HStack {
            cornerIndex(digitSize: digitSize, symbolSize: symbolSize, color: color)
            Spacer(minLength: 0)
            cornerIndex(digitSize: digitSize, symbolSize: symbolSize, color: color)
        }
        .shadow(color: .black.opacity(0.55), radius: 1, y: 1)
    }

    private func cornerIndex(digitSize: CGFloat, symbolSize: CGFloat, color: Color) -> some View {
        VStack(spacing: 1) {
            Text(identity.rank.description)
                .font(.system(size: digitSize, weight: original ? .heavy : .bold, design: .serif))
                .foregroundStyle(color)
                .rotationEffect(.degrees(original ? -7 : 0))
                .frame(height: digitSize * 0.85)
            color
                .frame(width: symbolSize, height: symbolSize)
                .mask { SuitIcon(suit: identity.suit) }
        }
    }
}
