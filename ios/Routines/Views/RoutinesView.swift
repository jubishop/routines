// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// The list of routines, those in progress first.
struct RoutinesView: View {
  @State private var model: RoutinesModel
  // The routine whose deletion the person is asked about.
  @State private var deleting: Routine.ID?

  init(services: Services) {
    _model = State(initialValue: RoutinesModel(services: services))
  }

  var body: some View {
    NavigationStack {
      content
        .background(Color(uiColor: .systemGroupedBackground), ignoresSafeAreaEdges: .all)
        .navigationTitle("Routines")
        .toolbar { RoutinesToolbar(model: model) }
    }
    .onAppear { model.start() }
    .sheet(item: $model.editor) { RoutineEditorView(model: $0) }
    .problemAlert($model.problem)
  }

  @ViewBuilder private var content: some View {
    switch model.contents {
    case .loading:
      Color.clear
    case .noRoutines:
      MessageView(
        title: "No Routines Yet",
        systemImage: "checklist",
        text:
          "A routine is a list of tasks that you do again and again, such as packing for a trip "
          + "or cleaning a hot tub. Make one, then check off its tasks each time."
      ) {
        Button("New Routine", systemImage: "plus") { model.add() }
          .buttonStyle(.bordered)
          .controlSize(.large)
      }
    case .routines(let routines):
      List(routines) { row($0) }
        .listStyle(.insetGrouped)
    }
  }

  private func row(_ routine: RoutineSummary) -> some View {
    Button {
      model.edit(routine.id)
    } label: {
      RoutineRow(routine: routine)
    }
    .swipeActions(edge: .trailing) {
      // The list takes a row away as soon as someone taps a destructive swipe button, and the question
      // the row asks goes with it.
      deleteButton(routine, role: nil).tint(.red)
      editButton(routine)
    }
    .contextMenu {
      editButton(routine)
      deleteButton(routine, role: .destructive)
    }
    // It asks from the row it is about.
    .confirmationDialog(
      "Delete \(routine.name)?",
      isPresented: Binding(
        get: { deleting == routine.id },
        set: { shown in if !shown { deleting = nil } }
      ),
      titleVisibility: .visible
    ) {
      Button("Delete Routine", role: .destructive) { model.delete(routine.id) }
    } message: {
      Text("Its history goes too.")
    }
  }

  private func editButton(_ routine: RoutineSummary) -> some View {
    Button("Edit", systemImage: "pencil") { model.edit(routine.id) }
  }

  private func deleteButton(_ routine: RoutineSummary, role: ButtonRole?) -> some View {
    Button("Delete", systemImage: "trash", role: role) { deleting = routine.id }
  }
}
