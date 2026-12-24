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
        ChopTip(),
        CardFocusTip(),
        ExitCardFocusTip(),
        HistoryTip()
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
• Tap on a rank or suite in the bottom bar to begin noting a hint.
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
        Text("Play a card using the button or by swiping a card away.")
    }
    var options: [any TipOption] {
        MaxDisplayCount(1)
    }
}

struct ChopTip: Tip {
    var title: Text {
        Text("H-Group convention: The Chop marked automatically according to your hand state. You can tap on the text to perform a Chop Move.")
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
        Text("Close this view using this button or by simply tapping the background or card.")
    }
    var options: [any TipOption] {
        MaxDisplayCount(1)
    }
}

struct HistoryTip: Tip {
    var title: Text {
        Text("You can view the history of your hand.")
    }

    var message: Text? {
        Text(#"The numbers under the noted tips denote their age in rounds. Track rounds by playing cards, and pressing the "Give Hint" button."#)
    }

    var options: [any TipOption] {
        MaxDisplayCount(1)
    }
}
