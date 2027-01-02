// Copyright Justin Bishop, 2027

import XCTest

// What the app opens to.
final class LaunchTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testOpensToNoRoutines() throws {
    let app = XCUIApplication.routines(.fresh)
    XCTAssertTrue(app.staticTexts["No Routines Yet"].exists)
    try app.performRoutinesAudit()
    app.scrollViews.buttons["New Routine"].tap()
    XCTAssertTrue(app.navigationBars["New Routine"].waitForExistence(timeout: 10))
  }

  @MainActor
  func testSaysWhenRoutinesCannotBeOpened() throws {
    let app = XCUIApplication.routines(.broken)
    let title = app.staticTexts["Your Routines Couldn't Be Opened"]
    XCTAssertTrue(title.waitForExistence(timeout: 30))
    try app.performRoutinesAudit()
    app.buttons["Try Again"].tap()
    XCTAssertTrue(title.waitForExistence(timeout: 10))
  }
}
