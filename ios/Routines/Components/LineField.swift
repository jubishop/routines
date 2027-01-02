// Copyright Justin Bishop, 2027

import SwiftUI
import UIKit

// A field for one line of text, such as a name. It wraps text that is too long for it, which a plain
// TextField cuts off. Return reaches such a field as a line break, which this takes out again, and the
// keyboard stays open.
struct LineField: View {
  let title: String
  // What shows while it is empty.
  let prompt: String
  @Binding var text: String
  // Takes the whole text at Return, or each line of text with line breaks that is pasted, and returns
  // what the field keeps.
  let enter: ([String]) -> String
  // Scrolls to the other field that `enter` sent the cursor to, or returns false if there is none.
  let reveal: () -> Bool
  @State private var typing: Typing
  @Environment(\.dynamicTypeSize) private var typeSize

  init(
    _ title: String,
    prompt: String? = nil,
    text: Binding<String>,
    reveal: @escaping () -> Bool = { false },
    enter: @escaping ([String]) -> String
  ) {
    self.title = title
    self.prompt = prompt ?? title
    _text = text
    self.reveal = reveal
    self.enter = enter
    _typing = State(initialValue: Typing(text: text, enter: enter))
  }

  var body: some View {
    typing.text = $text
    typing.enter = enter
    typing.reveal = reveal
    // The app can change the text too, as a save that fails does.
    typing.last = text
    return TextField(
      title,
      text: $text,
      prompt: Text(prompt).foregroundStyle(.muted),
      axis: .vertical
    )
    // Once it has text, VoiceOver would read only that.
    .accessibilityLabel(title)
    // A field that was typed in can stay as tall as it was at a larger text size, unless it is a new
    // one.
    .id(typeSize)
  }
}

// Takes the lines out of a field as the keys are pressed. `onChange` comes later, when changing the
// text would mix up the letters typed since. `onReceive` comes in time, but until it ends, SwiftUI
// can't add a field and move the cursor to it.
private final class Typing {
  var text: Binding<String>
  var enter: ([String]) -> String
  var reveal: () -> Bool = { false }
  // The text before its last change.
  var last: String

  init(text: Binding<String>, enter: @escaping ([String]) -> String) {
    self.text = text
    self.enter = enter
    last = text.wrappedValue
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(textDidChange),
      name: UITextView.textDidChangeNotification,
      object: nil
    )
  }

  // Every field hears of every other, and knows its own changes by the text.
  @objc private func textDidChange(_ change: Notification) {
    guard let field = change.object as? UITextView, field.text == text.wrappedValue else { return }
    let lines = field.text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    guard lines.count > 1 else {
      last = field.text
      return
    }
    // Return can come in the middle of the text, such as after a correction there, or in place of a
    // part that is selected, which stays.
    let isReturn =
      lines.count == 2 && last.hasPrefix(lines[0])
      && last.dropFirst(lines[0].count).hasSuffix(lines[1])
    let kept = enter(isReturn ? [last] : lines.map(String.init))
    guard let all = field.textRange(from: field.beginningOfDocument, to: field.endOfDocument)
    else { return }
    // This changes the text as typing does, which SwiftUI's field follows at once. Undoing it would
    // enter the lines again.
    field.replace(all, withText: kept)
    field.undoManager?.removeAllActions()
    // Moves the cursor now if `enter` sends it to another field. SwiftUI would do that soon after, and
    // a letter that is already waiting would still go to this one.
    let window = field.window
    window?.layoutIfNeeded()
    // A list makes only the fields near the screen, and the cursor can't go to one it hasn't made.
    guard field.isFirstResponder, reveal() else { return }
    window?.layoutIfNeeded()
    // If it still can't, such as past a name that fills the screen, the next letter is better off
    // nowhere than here.
    if field.isFirstResponder { field.resignFirstResponder() }
  }
}
