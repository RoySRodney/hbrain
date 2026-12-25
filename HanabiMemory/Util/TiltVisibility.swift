import SwiftUI

struct TiltVisibility: ViewModifier {
    enum Element {
        case notes, selection, chop
    }

    @Environment(SettingsModel.self) private var settings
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
            settings.tiltSetting == .alwaysVisible ? 1 : TiltObserver.shared.tiltOpacity
        case .selection:
            settings.tiltSetting == .tiltHidesAll ? TiltObserver.shared.tiltOpacity : 1
        case .chop:
            switch settings.chopSetting {
            case .enabled: 1
            case .disabled: 0
            case .tiltHidden: TiltObserver.shared.tiltOpacity
            }
        }
    }
}
