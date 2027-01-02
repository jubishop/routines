// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// The name of one group of the routine in the editor, which takes each change at once.
struct GroupEditorView: View {
  let model: RoutineEditorModel
  @State var group: RoutineEditorModel.GroupDraft

  var body: some View {
    Form {
      LineField("Name", text: $group.name) { lines in
        endEditing()
        return lines.joined(separator: " ")
      }
    }
    .navigationTitle("Edit Group")
    .navigationBarTitleDisplayMode(.inline)
    .onChange(of: group) { model.change(group) }
  }
}
