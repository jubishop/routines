// Copyright Justin Bishop, 2027

import XCTest

// Steps the UI tests share, on Routines Dev's own database in the Simulator.
extension XCUIApplication {
  // What Routines Dev starts with: nothing, the last launch's routines, made-up ones in each state,
  // or a file that it can't open.
  enum StartingData: String {
    case fresh
    case kept
    case sample
    case broken
  }

  // Launches Routines Dev. A test of something that animations can break sets `animates`, and the
  // others can tap each button as soon as it shows.
  @MainActor
  static func routines(_ data: StartingData, animates: Bool = false) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchEnvironment["ROUTINES_DATA"] = data.rawValue
    if !animates { app.launchEnvironment["ROUTINES_ANIMATIONS"] = "0" }
    app.launch()
    if data != .broken {
      XCTAssertTrue(app.navigationBars["Routines"].waitForExistence(timeout: 30))
    }
    return app
  }

  // A text field by its title, which XCTest takes for a text view when it can wrap.
  @MainActor
  func field(_ title: String) -> XCUIElement {
    descendants(matching: .any).matching(NSPredicate(format: "label == %@", title))
      .matching(NSPredicate(format: "elementType IN {49, 52}")).firstMatch
  }

  // Types at the end of what a field holds. A plain tap goes to its start.
  @MainActor
  func type(_ text: String, in title: String) {
    field(title).coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
    XCTAssertTrue(keyboards.firstMatch.waitForExistence(timeout: 10))
    typeText(text)
  }

  // Waits for Return to move the cursor to a field, which takes a moment. XCTest types faster than
  // anyone, and its next letter could still go to the field before.
  @MainActor
  func waitForCursor(in title: String) {
    let field = descendants(matching: .any)
      .matching(NSPredicate(format: "label == %@ AND hasKeyboardFocus == YES", title)).firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 10))
  }

  // MARK: The editor

  // What the editor shows of each step and each task in a group, in order, such as
  // "Socks: In Clothes".
  @MainActor
  var steps: [String] {
    buttons.matching(identifier: "step").allElementsBoundByIndex
      .map { step in
        step.text.isEmpty ? step.label : "\(step.label): \(step.text)"
      }
  }

  @MainActor
  func step(_ name: String) -> XCUIElement {
    buttons.matching(identifier: "step").matching(NSPredicate(format: "label == %@", name))
      .firstMatch
  }

  // Picks a step up and drops it where another row is, which makes room for it. The list can take most
  // of a second to begin the drag, and drops a row where it was if the finger has stopped by then, so
  // it moves far slower than `.slow`.
  @MainActor
  func drag(_ step: String, to row: XCUIElement) {
    self.step(step)
      .press(
        forDuration: 1,
        thenDragTo: row,
        withVelocity: XCUIGestureVelocity(60),
        thenHoldForDuration: 0.5
      )
  }

  // Saves the editor, whose title this is, and comes back to the list.
  @MainActor
  func save(_ editor: String) {
    navigationBars[editor].buttons["Save"].tap()
    XCTAssertTrue(navigationBars[editor].waitForNonExistence(timeout: 10))
  }
}

extension XCUIElement {
  var text: String { (value as? String) ?? "" }
}
