// Copyright Justin Bishop, 2027

import XCTest

// The list of routines.
final class ListTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  // Animations are on, since a row that the list animates away takes its question with it.
  @MainActor
  func testShowsWhereEachRoutineStandsAndDeletesOne() throws {
    let app = XCUIApplication.routines(.sample, animates: true)
    let rows = app.collectionViews.buttons
    XCTAssertEqual(
      rows.allElementsBoundByIndex.map { "\($0.label): \($0.text)" },
      [
        "Camping Trip: In progress, 2 of 7 done, 1 skipped", "Dishwasher: Finished",
        "Piano Practice: Last done 5 weeks ago", "Spring Cleaning: Never done",
      ]
    )
    try app.performRoutinesAudit()

    // It asks first, since the routine's history goes too.
    rows["Piano Practice"].swipeLeft()
    app.buttons["Delete"].tap()
    XCTAssertTrue(app.staticTexts["Delete Piano Practice?"].waitForExistence(timeout: 10))
    XCTAssertTrue(rows["Piano Practice"].exists)
    app.buttons["Delete Routine"].tap()
    XCTAssertTrue(rows["Piano Practice"].waitForNonExistence(timeout: 10))
    XCTAssertEqual(rows.count, 3)
  }
}
