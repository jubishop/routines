// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// A field among the steps in the editor that adds to them, a line at a time.
struct EntryField: View {
  let title: String
  let entry: RoutineEditorModel.Entry
  @Bindable var model: RoutineEditorModel
  // Where to type next, or nil to stop.
  let next: (RoutineEditorModel.Entry?) -> Void
  // Scrolls there, or returns false if that is this field.
  let reveal: () -> Bool

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: entry == .group ? "folder.badge.plus" : "plus")
        .foregroundStyle(.tint)
        // The fields below each other start at the same place.
        .frame(minWidth: 28)
        .accessibilityHidden(true)
      // A group's name could be too long for the prompt, which doesn't wrap.
      LineField(
        title,
        prompt: entry == .group ? "Add Group" : "Add Task",
        text: $model[entry],
        reveal: reveal
      ) { lines in
        next(model.add(lines, at: entry))
        return ""
      }
    }
    .frame(minHeight: 44)
  }
}
