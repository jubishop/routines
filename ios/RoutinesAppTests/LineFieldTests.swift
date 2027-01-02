// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI
import Testing
import UIKit

@testable import Routines

// Typing in the fields that UIKit shows. A test sends each key before the app can do anything else, as
// keys come that were pressed while it was busy.
@MainActor @Suite(.serialized, .timeLimit(.minutes(5)))
struct LineFieldTests {
  @Observable final class Typed {
    var text = ""
    var lines: [[String]] = []
  }

  private struct Screen: View {
    @Bindable var typed: Typed
    let keepsText: Bool

    var body: some View {
      LineField("Name", text: $typed.text) { lines in
        typed.lines.append(lines)
        return keepsText ? lines.joined(separator: " ") : ""
      }
    }
  }

  // Runs `body` with a view on screen.
  private func show(
    _ view: some View,
    size: CGSize? = nil,
    _ body: (UIWindow) throws -> Void
  ) async throws {
    let scenes = UIApplication.shared.connectedScenes
    let window = UIWindow(
      windowScene: try #require(scenes.compactMap { $0 as? UIWindowScene }.first)
    )
    if let size { window.frame.size = size }
    let controller = Controller(rootView: view)
    window.rootViewController = controller
    window.makeKeyAndVisible()
    defer { window.isHidden = true }
    for await _ in controller.appeared.stream {}
    try body(window)
  }

  // The fields in a view, from the top.
  private func fields(in view: UIView) -> [UITextView] {
    func all(in view: UIView) -> [UITextView] {
      (view as? UITextView).map { [$0] } ?? view.subviews.flatMap(all)
    }
    return all(in: view)
      .sorted { one, two in
        one.convert(one.bounds, to: nil).minY < two.convert(two.bounds, to: nil).minY
      }
  }

  // Types in `field`, then in whichever field has the cursor as each key comes.
  private func type(_ keys: String, from field: UITextView?, in window: UIWindow) throws {
    let field = try #require(field)
    #expect(field.becomeFirstResponder())
    for key in keys { press(String(key), in: window) }
  }

  private func press(_ key: String, in window: UIWindow) {
    fields(in: window).first { $0.isFirstResponder }?.insertText(key)
  }

  private func isTyping(in window: UIWindow) -> Bool {
    fields(in: window).contains { $0.isFirstResponder }
  }

  // Runs `body` with the field on screen.
  private func type(
    from text: String = "",
    keepsText: Bool = false,
    _ body: (UITextView) -> Void
  ) async throws -> Typed {
    let typed = Typed()
    typed.text = text
    try await show(Screen(typed: typed, keepsText: keepsText)) { window in
      let field = try #require(fields(in: window).first)
      #expect(field.becomeFirstResponder())
      body(field)
      #expect(field.text == typed.text)
    }
    return typed
  }

  // Runs `body` with the editor of a new routine.
  private func edit(_ body: (RoutineEditorModel) async throws -> Void) async throws {
    let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
    let routines = RoutinesModel(
      services: Services(database: try AppDatabase(directory: directory), reporter: NoReports())
    )
    routines.add()
    try await body(try #require(routines.editor))
    try FileManager.default.removeItem(at: directory)
  }

  @Test func keepsLettersTypedRightAfterReturn() async throws {
    let typed = try await type { field in
      for key in "Socks\nHat\nTe" { field.insertText(String(key)) }
    }
    #expect(typed.lines == [["Socks"], ["Hat"]])
    #expect(typed.text == "Te")
  }

  @Test func returnInTheMiddleTakesTheWholeText() async throws {
    let typed = try await type(from: "Soks", keepsText: true) { field in
      field.selectedRange = NSRange(location: 2, length: 0)
      field.insertText("c")
      field.insertText("\n")
    }
    #expect(typed.lines == [["Socks"]])
    #expect(typed.text == "Socks")
  }

  @Test func returnKeepsTextThatIsSelected() async throws {
    let typed = try await type(from: "Wool socks", keepsText: true) { field in
      field.selectedRange = NSRange(location: 0, length: 4)
      field.insertText("\n")
      field.selectAll(nil)
      field.insertText("\n")
    }
    #expect(typed.lines == [["Wool socks"], ["Wool socks"]])
    #expect(typed.text == "Wool socks")
  }

  @Test func takesEachLineOfAPastedList() async throws {
    let typed = try await type { field in field.insertText("Socks\nHat\n\nTent") }
    #expect(typed.lines == [["Socks", "Hat", "", "Tent"]])
    #expect(typed.text.isEmpty)
  }

  // As a save that fails does, once it has added what the fields held.
  @Test func returnEntersNothingInAFieldTheAppEmptied() async throws {
    let typed = Typed()
    try await show(Screen(typed: typed, keepsText: false)) { window in
      try type("Socks", from: fields(in: window).first, in: window)
      window.layoutIfNeeded()
      typed.text = ""
      window.layoutIfNeeded()
      #expect(fields(in: window).first?.text.isEmpty == true)
      press("\n", in: window)
    }
    #expect(typed.lines == [[""]])
  }

  // MARK: The editor

  // At the largest text size on its side, little of the list fits on the screen.
  @Test(arguments: [
    (DynamicTypeSize.large, nil), (.accessibility5, CGSize(width: 874, height: 402)),
  ])
  func nextLetterFollowsTheCursor(typeSize: DynamicTypeSize, size: CGSize?) async throws {
    let name = "A week of camping by the lake with everyone"
    let group = "Warm clothes for the evenings by the fire"
    try await edit { editor in
      try await show(RoutineEditorView(model: editor).dynamicTypeSize(typeSize), size: size) {
        window in
        try type("\(name)\nMap\nTe", from: fields(in: window).first, in: window)
        #expect(editor.name == name)
        #expect(editor.rows.map(\.name) == ["Map"])
        #expect(editor[.step] == "Te")

        // Return in an empty field ends the typing.
        try type("\(group)\nSocks\n\nHat", from: fields(in: window).last, in: window)
        #expect(editor[.group].isEmpty)
        #expect(editor.rows.map(\.name) == ["Map", group, "Socks", group])
        let clothes = try #require(editor.groups.first)
        #expect(editor[.task(in: clothes.id)].isEmpty)
        #expect(!isTyping(in: window))
      }
    }
  }

  // SwiftUI learns that a tap moved the cursor only after the letters that are already waiting.
  @Test func nextLetterStaysInAFieldJustTapped() async throws {
    try await edit { editor in
      try await show(RoutineEditorView(model: editor)) { window in
        try type("Clothes\nSocks", from: fields(in: window).last, in: window)
        let clothes = try #require(editor.groups.first)
        #expect(editor[.task(in: clothes.id)] == "Socks")

        try type("Map\nT", from: fields(in: window).dropLast().last, in: window)
        #expect(editor.rows.map(\.name) == ["Clothes", "Clothes", "Map"])
        #expect(editor[.step] == "T")
      }
    }
  }

  // The list makes only the fields near the screen, so it has to scroll to one further down. Past a
  // name that fills the screen, the typing can end instead, but never goes on in the name.
  @Test func nextLetterFollowsTheCursorOffTheScreen() async throws {
    try await edit { editor in
      try await show(RoutineEditorView(model: editor)) { window in
        #expect(try #require(fields(in: window).last).becomeFirstResponder())
        press((1...20).map { "Group \($0)" }.joined(separator: "\n"), in: window)
        press("T", in: window)
        #expect(editor.groups.count == 20)
        let last = try #require(editor.groups.last)
        #expect(editor[.task(in: last.id)] == "T")
      }
    }
    try await edit { editor in
      let view = RoutineEditorView(model: editor).dynamicTypeSize(.accessibility5)
      try await show(view, size: CGSize(width: 874, height: 402)) { window in
        let name = Array(repeating: "A week by the lake", count: 8).joined(separator: " ")
        try type("\(name)\nT", from: fields(in: window).first, in: window)
        #expect(editor.name == name)
      }
    }
  }

  // Someone who changes the name of a routine with steps is done with that.
  @Test func returnInTheNameEndsTypingOnceThereAreSteps() async throws {
    try await edit { editor in
      editor.add((1...40).map { "Task \($0)" }, at: .step)
      try await show(RoutineEditorView(model: editor)) { window in
        try type("Trip\nHat", from: fields(in: window).first, in: window)
        #expect(editor.name == "Trip")
        #expect(!isTyping(in: window))
      }
    }
  }
}

private struct NoReports: FailureReporter {
  func report(_ failure: AppFailure, _ error: any Error) {}
}

// Says when it has finished appearing, since UIKit logs a fault when a window hides before then.
private final class Controller<Content: View>: UIHostingController<Content> {
  let appeared = AsyncStream.makeStream(of: Void.self)

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    appeared.continuation.finish()
  }
}
