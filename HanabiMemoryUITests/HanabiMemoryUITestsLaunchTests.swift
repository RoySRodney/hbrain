//
//  HanabiMemoryUITestsLaunchTests.swift
//  HanabiMemoryUITests
//
//  Created by Rodney, Roy on 28.04.25.
//

import XCTest

final class HanabiMemoryUITestsLaunchTests: XCTestCase {

    override class var runsForEachTargetApplicationUIConfiguration: Bool {
        true
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunch() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HANABI_UI_TEST"] = UUID().uuidString
        app.launch()

        // Insert steps here to perform after app launch but before taking a screenshot,
        // such as logging into a test account or navigating somewhere in the app

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Launch Screen"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

final class LaunchPerformanceTests: XCTestCase {
    @MainActor func testLaunchPerformance() {
        let app = XCUIApplication()
        app.launchEnvironment["HANABI_UI_TEST"] = UUID().uuidString
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            app.launch()
        }
    }
}
