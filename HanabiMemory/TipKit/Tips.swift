//
//  Tips.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 04.06.25.
//

import Foundation
import TipKit

/// Manually maintained list of all tips, used to e.g reset all tips displayed.
/// (We can't use the global ``resetDatastore`` because it
/// is meant for testing and must be used at start of app).
func getAllTips() -> [any Tip] {
    [
        IntroTip(),
        PlayACardTip(),
        ReceiveHintTip(),
        QuickHintTip(),
        GiveHintTip(),
        ExpandHandTip(),
        ChopTip(),
        MarkCardsTip(),
        NegativeHintsTip(),
        HistoryNavigationTip(),
        CardFocusTip(),
        ExitCardFocusTip()
    ]
}

struct IntroTip: Tip {
    var title: Text {
        Text("Welcome to H-Brain!")
    }

    var message: Text? {
        Text(
             """
H-Brain is a fan app to help with note taking while playing Hanabi with real cards.
• Tap on a rank or suit in the bottom bar to begin noting a hint.
• Tap on a card for note taking.
The app also supports certain variants and notates H-Group meta conventions per default - this can be adjusted in the settings.
The app is not affiliated with anyone at all. Just me :)
"""
        )
    }
    var options: [any TipOption] {
        MaxDisplayCount(1)
    }
}

struct PlayACardTip: Tip {
    var title: Text {
        Text("Tap Play Card, then choose a card. You can also swipe a card up to play it.")
    }
    var options: [any TipOption] {
        MaxDisplayCount(1)
    }
}

struct ChopTip: Tip {
    var title: Text {
        Text("The app marks your chop automatically. Tap the label to record a Chop Move. You can disable or hide chop on tilt in settings.")
    }
    var options: [any TipOption] {
        MaxDisplayCount(1)
    }
}

struct CardFocusTip: Tip {
    var title: Text {
        Text("Tap on any available option to note it for this card.")
    }

    var message: Text? {
        Text("If you don't see anything - tilt your phone! This keeps implied information hidden from other players. This too can be adjusted in the settings.")
    }
    var options: [any TipOption] {
        MaxDisplayCount(1)
    }
}

struct ExitCardFocusTip: Tip {
    var title: Text {
        Text("Tap the card or background to close the editor. You can also swipe the card away.")
    }
    var options: [any TipOption] {
        MaxDisplayCount(1)
    }
}

struct ReceiveHintTip: Tip {
    var title: Text { Text("Record a hint you received") }
    var message: Text? {
        Text("Tap a suit or rank, then tap each matching card. Press the checkmark to confirm, or tap the same hint again to cancel.")
    }
    var options: [any TipOption] { MaxDisplayCount(1) }
}

struct GiveHintTip: Tip {
    var title: Text { Text("Keep History in sync") }
    var message: Text? {
        Text("When you give another player a hint, don't forget to tap Give hint to end your turn. This will help keep your history accurate.")
    }
    var options: [any TipOption] { MaxDisplayCount(1) }
}

struct QuickHintTip: Tip {
    var title: Text { Text("Drag a hint onto a card") }
    var message: Text? {
        Text("Drag a rank or suit to apply it immediately. Required matches are included. If no cards match, drop on “No cards” in the bottom bar.")
    }
    var options: [any TipOption] { MaxDisplayCount(1) }
}

struct ExpandHandTip: Tip {
    var title: Text { Text("Get a closer look") }
    var message: Text? {
        Text("Expand your hand to hide the controls. Tap anywhere to bring them back. Cards are view-only while expanded.")
    }
    var options: [any TipOption] { MaxDisplayCount(1) }
}

struct NegativeHintsTip: Tip {
    var title: Text { Text("What happens to the other cards?") }
    var message: Text? {
        Text("When you mark a card as 3, the others get “not 3” automatically. Turn this off to leave them unchanged.")
    }
    var options: [any TipOption] { MaxDisplayCount(1) }
}

struct MarkCardsTip: Tip {
    var title: Text { Text("Record a hint without marking cards") }
    var message: Text? {
        Text("Turn this off to keep the hint in your notes without marking matching cards as touched.")
    }
    var options: [any TipOption] { MaxDisplayCount(1) }
}

struct HistoryNavigationTip: Tip {
    var title: Text { Text("Swipe through your hand’s history") }
    var message: Text? {
        Text("Swipe left or right across the cards to step through moves. Swipe down to return to the game.")
    }
    var options: [any TipOption] { MaxDisplayCount(1) }
}
