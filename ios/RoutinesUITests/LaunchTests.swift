// Copyright Justin Bishop, 2027

import XCTest

// What the app opens to.
final class LaunchTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testOpensToNoRoutines() throws {
    let app = launch(data: "fresh")
    XCTAssertTrue(app.navigationBars["Routines"].waitForExistence(timeout: 30))
    XCTAssertTrue(app.staticTexts["No Routines Yet"].exists)
    try app.performRoutinesAudit()
  }

  @MainActor
  func testSaysWhenRoutinesCannotBeOpened() throws {
    let app = launch(data: "broken")
    let title = app.staticTexts["Your Routines Couldn't Be Opened"]
    XCTAssertTrue(title.waitForExistence(timeout: 30))
    try app.performRoutinesAudit()
    app.buttons["Try Again"].tap()
    XCTAssertTrue(title.waitForExistence(timeout: 10))
  }

  @MainActor
  private func launch(data: String) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchEnvironment["ROUTINES_DATA"] = data
    app.launch()
    return app
  }
}
