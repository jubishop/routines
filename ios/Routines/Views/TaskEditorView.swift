// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// One task of the routine in the editor: its name, its note, and the group it is in. The editor takes
// each change at once.
struct TaskEditorView: View {
  let model: RoutineEditorModel
  @State var task: RoutineEditorModel.TaskDraft

  var body: some View {
    Form {
      Section {
        LineField("Name", text: $task.name) { lines in
          endEditing()
          return lines.joined(separator: " ")
        }
        TextField(
          "Note",
          text: $task.note,
          prompt: Text("Note").foregroundStyle(.muted),
          axis: .vertical
        )
        .accessibilityLabel("Note")
      }
      if !model.groups.isEmpty {
        Section {
          // A menu's button would cut a long name short.
          Picker("Group", selection: $task.group) {
            Text("None").tag(RoutineStep.ID?.none)
            ForEach(model.groups) { Text($0.name).tag($0.id as RoutineStep.ID?) }
          }
          .pickerStyle(.inline)
          .labelsHidden()
        } header: {
          SectionHeader("Group")
        }
      }
    }
    .navigationTitle("Edit Task")
    .navigationBarTitleDisplayMode(.inline)
    .onChange(of: task) { model.change(task) }
  }
}
