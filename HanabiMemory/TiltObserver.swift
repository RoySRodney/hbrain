//
//  TiltObserver.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 06.05.25.
//


import SwiftUI
import CoreMotion
import UIKit
import Combine

class TiltObserver: ObservableObject {
    private init() {}

    public static var shared: TiltObserver = .init()

    let motion = CMMotionManager()
    var timer: Timer?

    var tiltOpacity: CurrentValueSubject<CGFloat, Never> = .init(0)
    @Published var isTiltDisabled = false

    func startDeviceMotion() {
        let interval: Double = 1.0 / 20 // (1 / times per second)
        if motion.isDeviceMotionAvailable {
            self.motion.deviceMotionUpdateInterval = interval
            self.motion.showsDeviceMovementDisplay = true
            self.motion.startDeviceMotionUpdates(using: .xArbitraryCorrectedZVertical)

            // Configure a timer to fetch the motion data.
            self.timer = Timer(fire: Date(), interval: interval, repeats: true,
                               block: { (timer) in
                if let data = self.motion.deviceMotion {
                    // Get the attitude relative to the magnetic north reference frame.
                    let y = data.attitude.roll

                    switch UIApplication.shared.windows.first?.windowScene?.interfaceOrientation {
                    case .landscapeLeft:
                        self.setOpacity(forUserTilt: y)
                    case .landscapeRight:
                        self.setOpacity(forUserTilt: -y)
                    default:
                        break
                    }
                }
            })

            // Add the timer to the current run loop.
            RunLoop.current.add(self.timer!, forMode: RunLoop.Mode.default)
        }
    }

    private func setOpacity(forUserTilt userTilt: Double) {
        let nudgedTilt = userTilt - 0.1
        let adjustedOpacity = nudgedTilt * 1.5

        self.tiltOpacity.send(
            CGFloat(adjustedOpacity).clamped(in: 0..<1)
        )
    }
}
