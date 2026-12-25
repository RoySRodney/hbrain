import Combine
import CoreMotion
import UIKit

final class TiltObserver {
    static let shared = TiltObserver()

    private let motion = CMMotionManager()
    let tiltOpacity = CurrentValueSubject<CGFloat, Never>(0)

    private init() {}

    func startDeviceMotion() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 20
        motion.showsDeviceMovementDisplay = true
        motion.startDeviceMotionUpdates(using: .xArbitraryCorrectedZVertical, to: .main) { [weak self] data, _ in
            guard let self, let data, self.motion.isDeviceMotionActive else { return }
            self.updateOpacity(roll: data.attitude.roll)
        }
    }

    func stopDeviceMotion() {
        motion.stopDeviceMotionUpdates()
    }

    private func updateOpacity(roll: Double) {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }

        let tilt: Double
        switch scene?.effectiveGeometry.interfaceOrientation {
        case .landscapeLeft: tilt = roll
        case .landscapeRight: tilt = -roll
        default: return
        }

        tiltOpacity.send(CGFloat((tilt - 0.1) * 1.5).clamped(in: 0..<1))
    }
}
