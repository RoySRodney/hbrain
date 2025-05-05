//
//  CGFloat+clamped.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 05.05.25.
//

import Foundation

extension CGFloat {
    func clamped(in range: Range<CGFloat>) -> CGFloat {
        if self < range.lowerBound {
            return range.lowerBound
        }

        if self > range.upperBound {
            return range.upperBound
        }

        return self
    }

    /// Diminishing return at range
    func softClamped(in range: Range<CGFloat>) -> CGFloat {
        if self < range.lowerBound {
            return range.lowerBound - (range.lowerBound - self) / 4
        }

        if self > range.upperBound {
            return range.upperBound + (self - range.upperBound) / 4
        }

        return self
    }
}
