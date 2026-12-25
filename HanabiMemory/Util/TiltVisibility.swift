import SwiftUI

struct TiltVisibility: ViewModifier {
    enum Element {
        case notes, selection, chop
    }

    @Environment(SettingsModel.self) private var settings
    @Environment(TiltObserver.self) private var tilt
    private let element: Element

    init(_ element: Element) {
        self.element = element
    }

    func body(content: Content) -> some View {
        content.opacity(opacity)
    }

    // Only observe motion when the current setting depends on tilt.
    private var opacity: CGFloat {
        switch element {
        case .notes:
            settings.tiltSetting == .alwaysVisible ? 1 : tilt.tiltOpacity
        case .selection:
            settings.tiltSetting == .tiltHidesAll ? tilt.tiltOpacity : 1
        case .chop:
            switch settings.chopSetting {
            case .enabled: 1
            case .disabled: 0
            case .tiltHidden: tilt.tiltOpacity
            }
        }
    }
}
