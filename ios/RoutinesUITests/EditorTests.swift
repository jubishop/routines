// Copyright Justin Bishop, 2027

import XCTest

// The editor of a routine, and the screens of a task and a group that it opens.
final class EditorTests: XCTestCase {
  private static let footer =
    "Steps go in order. The tasks in a group can be done in any order."

  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testKeepsARoutineItBuildsAndReorders() throws {
    let app = XCUIApplication.routines(.fresh)
    app.navigationBars["Routines"].buttons["New Routine"].tap()
    let editor = app.navigationBars["New Routine"]
    XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
    XCTAssertFalse(editor.buttons["Save"].isEnabled)
    // Return goes on to the next field or task, and the keyboard stays. A new group's own field comes
    // after its name.
    app.typeText("Camping Trip\n")
    app.waitForCursor(in: "Add Task")
    app.typeText("Load the car\nCheck the weather\nHat\n")
    app.type("Clothes\n", in: "Add Group")
    app.waitForCursor(in: "Add Task to Clothes")
    app.typeText("Socks\nJacket\n")
    XCTAssertTrue(app.step("Jacket").waitForExistence(timeout: 10))
    XCTAssertEqual(
      app.steps,
      [
        "Load the car", "Check the weather", "Hat", "Clothes: Group, 2 tasks", "Socks: In Clothes",
        "Jacket: In Clothes",
      ]
    )
    // Return in an empty field ends the typing.
    app.typeText("\n")
    XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 10))
    try app.performRoutinesAudit(pushedOff: [Self.footer])

    // Past the end of the group, into the group, within it, and the whole group.
    app.drag("Load the car", to: app.field("Add Task to Clothes"))
    app.drag("Hat", to: app.step("Clothes"))
    app.drag("Jacket", to: app.step("Hat"))
    app.drag("Clothes", to: app.step("Check the weather"))
    let steps = [
      "Clothes: Group, 3 tasks", "Jacket: In Clothes", "Hat: In Clothes", "Socks: In Clothes",
      "Check the weather", "Load the car",
    ]
    XCTAssertEqual(app.steps, steps)
    app.save("New Routine")
    XCTAssertTrue(app.buttons["Camping Trip"].waitForExistence(timeout: 10))

    app.terminate()
    let again = XCUIApplication.routines(.kept)
    again.buttons["Camping Trip"].tap()
    XCTAssertTrue(again.step("Load the car").waitForExistence(timeout: 10))
    XCTAssertEqual(again.steps, steps)
  }

  // Adding a group stays in reach too.
  @MainActor
  func testKeepsTheFieldAboveTheKeyboard() {
    let app = XCUIApplication.routines(.fresh)
    app.navigationBars["Routines"].buttons["New Routine"].tap()
    XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
    app.typeText("Camping Trip\n")
    app.waitForCursor(in: "Add Task")
    let keyboard = app.keyboards.firstMatch.frame.minY
    for index in 1...12 { app.typeText("Task \(index)\n") }
    XCTAssertTrue(app.step("Task 12").waitForExistence(timeout: 10))
    XCTAssertLessThanOrEqual(app.field("Add Group").frame.maxY, keyboard)

    app.type("Clothes\n", in: "Add Group")
    app.waitForCursor(in: "Add Task to Clothes")
    for index in 1...12 { app.typeText("Shirt \(index)\n") }
    XCTAssertTrue(app.step("Shirt 12").waitForExistence(timeout: 10))
    let field = app.field("Add Task to Clothes")
    XCTAssertLessThanOrEqual(field.frame.maxY, keyboard)
    // It grows as its text wraps.
    let height = field.frame.height
    app.typeText("The warm jacket that is at the back of the closet under the stairs")
    XCTAssertGreaterThan(field.frame.height, height)
    XCTAssertLessThanOrEqual(field.frame.maxY, keyboard)
  }

  @MainActor
  func testChangesATaskAndAGroup() throws {
    let app = XCUIApplication.routines(.sample)
    app.buttons["Camping Trip"].tap()
    XCTAssertTrue(app.step("Socks").waitForExistence(timeout: 10))
    app.step("Socks").tap()
    XCTAssertTrue(app.navigationBars["Edit Task"].waitForExistence(timeout: 10))
    app.type(" for hiking\n", in: "Name")
    app.type("Two pairs", in: "Note")
    try app.performRoutinesAudit()
    app.buttons["Food"].tap()
    app.navigationBars["Edit Task"].buttons.firstMatch.tap()
    XCTAssertTrue(app.step("Socks for hiking").waitForExistence(timeout: 10))
    XCTAssertEqual(app.step("Socks for hiking").text, "In Food. Two pairs")

    app.step("Clothes").tap()
    XCTAssertTrue(app.navigationBars["Edit Group"].waitForExistence(timeout: 10))
    try app.performRoutinesAudit()
    app.type(" to wear", in: "Name")
    app.navigationBars["Edit Group"].buttons.firstMatch.tap()
    let clothes = app.step("Clothes to wear")
    XCTAssertTrue(clothes.waitForExistence(timeout: 10))
    XCTAssertEqual(clothes.text, "Group, 2 tasks")

    // A group with tasks asks what to do with them.
    clothes.swipeLeft()
    app.buttons["Delete"].tap()
    app.buttons["Delete Group Only"].tap()
    XCTAssertTrue(clothes.waitForNonExistence(timeout: 10))
    app.step("Swimsuit").swipeLeft()
    app.buttons["Delete"].tap()
    XCTAssertTrue(app.step("Swimsuit").waitForNonExistence(timeout: 10))
    XCTAssertEqual(
      app.steps,
      [
        "Check the weather: For both nights", "Jacket", "Food: Group, 3 tasks", "Rice: In Food",
        "Coffee: In Food", "Socks for hiking: In Food. Two pairs", "Load the car",
      ]
    )
  }

  @MainActor
  func testAsksBeforeDiscardingChanges() throws {
    let app = XCUIApplication.routines(.sample)
    let editor = app.navigationBars["Edit Routine"]
    app.buttons["Spring Cleaning"].tap()
    XCTAssertTrue(editor.waitForExistence(timeout: 10))
    try app.performRoutinesAudit()
    editor.buttons["Cancel"].tap()
    XCTAssertTrue(editor.waitForNonExistence(timeout: 10))

    app.buttons["Spring Cleaning"].tap()
    app.type("Wash the windows", in: "Add Task")
    editor.buttons["Cancel"].tap()
    app.buttons["Discard Changes"].tap()
    XCTAssertTrue(editor.waitForNonExistence(timeout: 10))
    app.buttons["Spring Cleaning"].tap()
    XCTAssertTrue(app.step("Mop").waitForExistence(timeout: 10))
    XCTAssertEqual(app.steps, ["Dust: Top to bottom", "Mop"])
  }
}
