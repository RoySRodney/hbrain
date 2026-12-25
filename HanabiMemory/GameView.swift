import SwiftUI
import TipKit

struct GameView: View {
    @Environment(SettingsModel.self) private var settings
    let gameModel: GameModel

    @Namespace private var cardNamespace
    @State private var interaction: GameInteraction = .idle
    @State private var tips = TipGroup {
        IntroTip()
        PlayACardTip()
        ChopTip()
    }

    var body: some View {
        HStack(alignment: .bottom) {
            ZStack {
                GameHandView(interaction: $interaction, gameViewNamespace: cardNamespace, tips: tips)

                if case .editing(let card) = interaction {
                    FocusedCardView(
                        gameViewNamespace: cardNamespace,
                        onDismiss: { edited in
                            guard case .editing(let current) = interaction, current.id == edited.id else { return }
                            withAnimation(GameStyle.transition) {
                                gameModel.updateCard(card: edited)
                                interaction = .idle
                            }
                        },
                        focusCard: card
                    )
                    // A new card needs its own draft even while the previous editor is animating out.
                    .id(card.id)
                    .padding(.vertical)
                }
            }
        }
        .padding(.horizontal)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .opacity(gameModel.handCardIDs.isEmpty ? 0 : 1)
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .background {
            Image(.Theme.festivalSky)
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .onTapGesture { withAnimation(GameStyle.transition) { interaction = .idle } }
        }
        .foregroundStyle(Color(.Theme.primaryText))
        .tint(Color(.Theme.primaryButtonBackground))
        .environment(gameModel)
        .overlay { TipView(tips.currentTip as? IntroTip) }
    }

    private var topBar: some View {
        HStack {
            if interaction.isIdle {
                GameToolbar(gameModel: gameModel)
            } else {
                if let selection = interaction.selection {
                    @Bindable var draft = selection
                    Toggle(
                        selection.marksCards ? "Marking touched cards" : "Not marking touched cards",
                        isOn: $draft.marksCards
                    )
                    .fixedSize()
                    .padding([.top, .leading])
                }
                Spacer()
            }
        }
        .gameToolbarStyle()
    }

    @ViewBuilder private var bottomBar: some View {
        if settings.isShowingHistory {
            HistoryView(history: gameModel.gameHistory)
                .frame(height: 100)
        } else if case .editing = interaction {
            EmptyView()
        } else {
            BottomActionBarView(interaction: $interaction, tips: tips)
        }
    }
}
