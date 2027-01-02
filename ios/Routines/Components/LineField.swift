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
  // The text before its last change.
  @State private var last: String
  @Environment(\.dynamicTypeSize) private var typeSize

  init(
    _ title: String,
    prompt: String? = nil,
    text: Binding<String>,
    enter: @escaping ([String]) -> String
  ) {
    self.title = title
    self.prompt = prompt ?? title
    _text = text
    self.enter = enter
    _last = State(initialValue: text.wrappedValue)
  }

  var body: some View {
    TextField(title, text: $text, prompt: Text(prompt).foregroundStyle(.muted), axis: .vertical)
      // Once it has text, VoiceOver would read only that.
      .accessibilityLabel(title)
      // This comes with the key itself. `onChange` comes later, when changing the text would mix up the
      // letters typed since. Every field hears of every other, and knows its own changes by the text.
      .onReceive(
        NotificationCenter.default.publisher(for: UITextView.textDidChangeNotification)
      ) { change in
        guard let field = change.object as? UITextView, field.text == text else { return }
        takeLines(from: field)
      }
      // A field that was typed in can stay as tall as it was at a larger text size, unless it is a new
      // one.
      .id(typeSize)
  }

  private func takeLines(from field: UITextView) {
    let lines = field.text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    guard lines.count > 1 else {
      last = field.text
      return
    }
    // Return can come in the middle of the text, such as after a correction there.
    let isReturn = lines.joined() == last
    let kept = enter(isReturn ? [last] : lines.map(String.init))
    guard let all = field.textRange(from: field.beginningOfDocument, to: field.endOfDocument)
    else { return }
    // This changes the text as typing does, which SwiftUI's field follows at once. Undoing it would
    // enter the lines again.
    field.replace(all, withText: kept)
    field.undoManager?.removeAllActions()
  }
}
