// Copyright Justin Bishop, 2027

import SwiftUI
import Testing
import UIKit

@testable import Routines

// Typing in the field that UIKit shows, whose keys a test can send faster than SwiftUI updates.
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

  // Runs `body` with the field on screen.
  private func type(
    from text: String = "",
    keepsText: Bool = false,
    _ body: (UITextView) -> Void
  ) async throws -> Typed {
    let typed = Typed()
    typed.text = text
    let scenes = UIApplication.shared.connectedScenes
    let window = UIWindow(
      windowScene: try #require(scenes.compactMap { $0 as? UIWindowScene }.first)
    )
    let controller = Controller(rootView: Screen(typed: typed, keepsText: keepsText))
    window.rootViewController = controller
    window.isHidden = false
    defer { window.isHidden = true }
    for await _ in controller.appeared.stream {}
    let field = try #require(textView(in: window))
    #expect(field.becomeFirstResponder())
    body(field)
    #expect(field.text == typed.text)
    return typed
  }

  private func textView(in view: UIView) -> UITextView? {
    (view as? UITextView) ?? view.subviews.lazy.compactMap(textView).first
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

  @Test func takesEachLineOfAPastedList() async throws {
    let typed = try await type { field in field.insertText("Socks\nHat\n\nTent") }
    #expect(typed.lines == [["Socks", "Hat", "", "Tent"]])
    #expect(typed.text.isEmpty)
  }
}

// Says when it has finished appearing, since UIKit logs a fault when a window hides before then.
private final class Controller<Content: View>: UIHostingController<Content> {
  let appeared = AsyncStream.makeStream(of: Void.self)

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    appeared.continuation.finish()
  }
}
