// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// The editor of a new routine or one that exists, as a sheet: its name, then its steps, with fields
// that add to them.
struct RoutineEditorView: View {
  private enum Field: Hashable {
    case name
    case entry(RoutineEditorModel.Entry)
  }

  @Bindable var model: RoutineEditorModel
  @Environment(\.dismiss) private var dismiss
  @FocusState private var focus: Field?
  // The other field that Return last sent the cursor to, or nil when it stayed.
  @State private var next: RoutineEditorModel.Entry?
  @State private var hasAppeared = false
  @State private var asksToDiscard = false

  var body: some View {
    NavigationStack {
      ScrollViewReader { scroll in
        List {
          nameSection(scroll)
          stepsSection(scroll)
        }
        .listStyle(.insetGrouped)
      }
      .navigationTitle(model.purpose == .add ? "New Routine" : "Edit Routine")
      .navigationBarTitleDisplayMode(.inline)
      .navigationDestination(item: $model.openTask) { TaskEditorView(model: model, task: $0) }
      .navigationDestination(item: $model.openGroup) { GroupEditorView(model: model, group: $0) }
      .toolbar { toolbar }
    }
    .interactiveDismissDisabled(model.hasChanges)
    .problemAlert($model.problem)
    .onChange(of: model.isSaved) { dismiss() }
    .onAppear {
      // Only as the editor opens: bringing the keyboard back as a task's screen closes can hang the
      // app.
      guard !hasAppeared else { return }
      hasAppeared = true
      if model.purpose == .add { focus = .name }
    }
  }

  private func nameSection(_ scroll: ScrollViewProxy) -> some View {
    Section {
      LineField("Name", text: $model.name, reveal: { revealNext(scroll) }) { lines in
        // Once there are steps, someone who changes the name is done, and the field that adds steps
        // can be far down.
        moveCursor(from: .name, to: model.steps.isEmpty ? .step : nil)
        return lines.joined(separator: " ")
      }
      .font(.title3)
      .focused($focus, equals: .name)
    }
  }

  private func stepsSection(_ scroll: ScrollViewProxy) -> some View {
    Section {
      ForEach(model.rows) { row in
        if case .groupEnd(let group, let name) = row {
          entryField("Add Task to \(name)", .task(in: group), scroll, indent: StepRowView.indent)
        } else {
          StepRowView(model: model, row: row)
        }
      }
      // `moveDisabled()` on the end of a group would also keep anything from being dropped there.
      .onMove { model.move($0, to: $1) }
      entryField("Add Task", .step, scroll)
      entryField("Add Group", .group, scroll)
    } header: {
      SectionHeader("Steps")
    } footer: {
      Text("Steps go in order. The tasks in a group can be done in any order.")
        .foregroundStyle(.muted)
    }
  }

  private func entryField(
    _ title: String,
    _ entry: RoutineEditorModel.Entry,
    _ scroll: ScrollViewProxy,
    indent: CGFloat = 0
  ) -> some View {
    EntryField(
      title: title,
      entry: entry,
      model: model,
      next: { moveCursor(from: .entry(entry), to: $0) },
      reveal: { revealNext(scroll) }
    )
    .focused($focus, equals: .entry(entry))
    .padding(.leading, indent)
    // Text that wraps would grow beneath the keyboard.
    .onGeometryChange(for: CGFloat.self, of: \.size.height) { _ in
      keepAboveKeyboard(entry, scroll)
    }
    // So would a field that Return moves down, once the list has the step it left above.
    .onChange(of: model.rows.count) { keepAboveKeyboard(entry, scroll) }
    // iOS itself scrolls no further than the field.
    .onReceive(
      NotificationCenter.default.publisher(for: UIResponder.keyboardDidShowNotification)
    ) { _ in
      withAnimation { keepAboveKeyboard(entry, scroll) }
    }
    // The list ignores these unless they come last. The steps are as far apart.
    .listRowInsets(.vertical, 4)
    .id(entry)
  }

  // Moves the cursor from one field to another, or ends typing. Without a focus, SwiftUI would end it
  // only after the letters that are already waiting. Just after a tap, `focus` can still be the field
  // before `field`.
  private func moveCursor(from field: Field, to entry: RoutineEditorModel.Entry?) {
    guard let entry else { return endEditing() }
    next = field == .entry(entry) ? nil : entry
    focus = .entry(entry)
  }

  private func revealNext(_ scroll: ScrollViewProxy) -> Bool {
    guard let next else { return false }
    scroll.scrollTo(next)
    return true
  }

  // Scrolls to the field being typed in, and for the last one for tasks to Add Group beneath it.
  private func keepAboveKeyboard(_ entry: RoutineEditorModel.Entry, _ scroll: ScrollViewProxy) {
    guard focus == .entry(entry) else { return }
    scroll.scrollTo(entry == .step && model[entry].isEmpty ? .group : entry)
  }

  @ToolbarContentBuilder private var toolbar: some ToolbarContent {
    ToolbarItem(placement: .cancellationAction) {
      Button("Cancel", systemImage: "xmark", role: .cancel) {
        endEditing()
        if model.hasChanges { asksToDiscard = true } else { dismiss() }
      }
      .confirmationDialog(
        "Discard your changes?",
        isPresented: $asksToDiscard,
        titleVisibility: .visible
      ) {
        Button("Discard Changes", role: .destructive) { dismiss() }
      }
    }
    ToolbarItem(placement: .confirmationAction) {
      Button("Save", systemImage: "checkmark", role: .confirm) {
        endEditing()
        model.save()
      }
      .disabled(!model.canSave)
    }
  }
}
