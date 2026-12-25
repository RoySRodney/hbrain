//
//  Card.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

struct Card: Identifiable, Codable, Hashable {
    /// Historical drawing time
    let id: Int
    var notes: [Note] = []

    var isChopMoved = false
    
    /// A card is active if a hint has matched it
    var isActive: Bool {
        notes.contains {
            $0.touchesCard
        }
    }
}
