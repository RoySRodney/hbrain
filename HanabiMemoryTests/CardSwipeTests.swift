import CoreGraphics
import Testing
@testable import H_Brain

struct CardSwipeTests {
    @Test func onlyDeliberateUpwardSwipesPlay() {
        func plays(_ y: CGFloat, x: CGFloat = 0, projected: CGFloat = 0) -> Bool {
            CardSwipe.shouldPlay(translation: CGSize(width: x, height: y), predictedHeight: projected)
        }
        #expect(plays(-201))
        #expect(plays(-60, projected: -410))
        #expect(!plays(-50, projected: -500))
        #expect(!plays(-100))
        #expect(!plays(-230, x: 250))
        #expect(!plays(250))
    }
}
