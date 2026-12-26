import SwiftUI

struct PossibilityView: View {
    @Environment(SettingsModel.self) private var settings
    let card: Card
    let position: Int

    var body: some View {
        let knowledge = CardKnowledge(notes: card.notes)
        let suits = Note.Suit.allCases.filter(settings.gameRules.includes)
        let possible = knowledge.possibleSuits(using: settings.gameRules)
        let count = possible.count * knowledge.ranks.count
        VStack(spacing: 5) {
            Text("Card \(position)")
                .font(.caption.bold())
                .foregroundStyle(Color(.Theme.secondaryText))
            Text(count == 1 ? "1 possible identity" : "\(count) possible identities")
                .font(.subheadline.bold())
            Grid(horizontalSpacing: 12, verticalSpacing: 2) {
                GridRow {
                    Color.clear.frame(width: 19, height: 1)
                    ForEach(Note.Rank.allCases, id: \.self) { rank in
                        Text(rank.description).font(.caption.bold())
                    }
                }
                ForEach(suits, id: \.self) { suit in
                    GridRow {
                        SuitIcon(suit: suit).frame(width: 19, height: 19)
                        ForEach(Note.Rank.allCases, id: \.self) { rank in
                            let match = possible.contains(suit) && knowledge.ranks.contains(rank)
                            Image(systemName: match ? "checkmark.circle.fill" : "circle.fill")
                                .font(.system(size: match ? 15 : 4))
                                .foregroundStyle(Color(.Theme.primaryText).opacity(match ? 1 : 0.25))
                                .frame(width: 18)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.Theme.cardBackground), in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
    }
}
