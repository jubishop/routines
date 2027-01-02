// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// A task, or a group's name, among the steps in the editor. A tap opens its screen, a long press picks
// it up to drag, and a swipe deletes it. VoiceOver reads it as one element, whose actions move and
// delete it.
struct StepRowView: View {
  // How far a group's tasks are indented.
  static let indent: CGFloat = 20

  let model: RoutineEditorModel
  let row: StepRow
  @State private var asksToDelete = false

  var body: some View {
    HStack(spacing: 12) {
      Button {
        endEditing()
        model.open(row)
      } label: {
        label
          .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
          .contentShape(.rect)
      }
      .buttonStyle(.borderless)
      .accessibilityIdentifier("step")
      .accessibilityLabel(row.name)
      .accessibilityValue(details)
      .accessibilityActions {
        moveAction("Move Up", .up)
        moveAction("Move Down", .down)
      }
      Image(systemName: "line.3.horizontal")
        .foregroundStyle(.muted)
        .accessibilityHidden(true)
    }
    // The button's height already sets the rows apart.
    .listRowInsets(.vertical, 4)
    .swipeActions(edge: .trailing) {
      // The list takes a row away as soon as someone taps a destructive swipe button, and the question
      // the row asks goes with it.
      Button("Delete", systemImage: "trash", role: taskCount > 0 ? nil : .destructive) {
        if taskCount > 0 { asksToDelete = true } else { model.delete(row.id) }
      }
      .tint(.red)
    }
    .confirmationDialog(
      "Delete \(row.name)?",
      isPresented: $asksToDelete,
      titleVisibility: .visible
    ) {
      Button("Delete Group and Tasks", role: .destructive) { model.delete(row.id) }
      Button("Delete Group Only") { model.ungroup(row.id) }
    }
  }

  @ViewBuilder private var label: some View {
    switch row {
    case .task(let task, let groupName):
      VStack(alignment: .leading, spacing: 2) {
        Text(task.name)
          .foregroundStyle(Color.primary)
        if !task.note.isEmpty {
          Text(task.note)
            .font(.subheadline)
            .foregroundStyle(.muted)
        }
      }
      .multilineTextAlignment(.leading)
      .padding(.leading, groupName == nil ? 0 : Self.indent)
    case .group(_, let name, _), .groupEnd(_, let name):
      Text(name)
        .font(.headline)
        .foregroundStyle(Color.primary)
        .multilineTextAlignment(.leading)
    }
  }

  // How many tasks would go with it.
  private var taskCount: Int {
    if case .group(_, _, let count) = row { count } else { 0 }
  }

  // What its place shows, and its note.
  private var details: String {
    switch row {
    case .task(let task, let groupName):
      [groupName.map { "In \($0)" } ?? "", task.note].filter { !$0.isEmpty }.joined(separator: ". ")
    case .group: "Group, \(taskCount == 1 ? "1 task" : "\(taskCount) tasks")"
    case .groupEnd: ""
    }
  }

  @ViewBuilder private func moveAction(
    _ title: String,
    _ direction: RoutineEditorModel.Direction
  ) -> some View {
    if model.canMove(row.id, direction) {
      Button(title) {
        guard let result = model.move(row.id, direction) else { return }
        AccessibilityNotification.Announcement(result).post()
      }
    }
  }
}
