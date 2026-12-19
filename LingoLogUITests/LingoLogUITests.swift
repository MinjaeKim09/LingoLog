//
//  LingoLogUITests.swift
//  LingoLogUITests
//
//  Created by Minjae Kim on 6/18/25.
//

import XCTest

final class LingoLogUITests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.

        // In UI tests it is usually best to stop immediately when a failure occurs.
        continueAfterFailure = false

        // In UI tests it’s important to set the initial state - such as interface orientation - required for your tests before they run. The setUp method is a good place to do this.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    @MainActor
    func testExample() throws {
        // UI tests must launch the application that they test.
        let app = XCUIApplication()
        app.launch()

        // Use XCTAssert and related functions to verify your tests produce the correct results.
    }

    @MainActor
    func testSaveWordWithoutOnlineTranslationConsent() {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-cloudTranslationConsent.v1", "NO"]
        app.launch()

        let chooseLanguage = app.buttons["Choose language"]
        if chooseLanguage.waitForExistence(timeout: 4) {
            chooseLanguage.tap()
            let german = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "German")).firstMatch
            XCTAssertTrue(german.waitForExistence(timeout: 5))
            german.tap()
            app.buttons["Start learning"].tap()
        }

        let words = app.tabBars.buttons["Words"]
        XCTAssertTrue(words.waitForExistence(timeout: 5))
        words.tap()
        app.buttons["Add a word"].tap()

        let word = app.descendants(matching: .any)["Type or paste in German"]
        let translation = app.descendants(matching: .any)["Translation in English"]
        XCTAssertTrue(word.waitForExistence(timeout: 5))
        word.tap()
        word.typeText("Haus")
        translation.tap()
        translation.typeText("house")

        let save = app.buttons["Save to Words"]
        XCTAssertTrue(save.isEnabled)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Manual vocabulary entry"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        save.tap()
        XCTAssertTrue(app.staticTexts["Haus"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testLaunchPerformance() throws {
        // This measures how long it takes to launch your application.
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
