// Copyright Justin Bishop, 2027

import Foundation
import Observation

// The editor of a new routine or one that exists: its name and its steps. Nothing is kept until it
// saves.
@MainActor
@Observable
public final class RoutineEditorModel: Identifiable {
  public enum Purpose: Equatable, Sendable {
    case add
    case edit
  }

  // The fields that add to the routine, a line at a time.
  public enum Entry: Hashable, Sendable {
    // A task as the last step.
    case step
    // A task at the end of this group.
    case task(in: RoutineStep.ID)
    // A group as the last step.
    case group
  }

  public enum Direction: Sendable {
    case up
    case down
  }

  // What the screen of one task changes.
  public struct TaskDraft: Identifiable, Hashable, Sendable {
    public let id: RoutineTask.ID
    public var name: String
    public var note: String
    // Nil for a task that is a step of its own.
    public var group: RoutineStep.ID?
  }

  // What the screen of one group changes.
  public struct GroupDraft: Identifiable, Hashable, Sendable {
    public let id: RoutineStep.ID
    public var name: String
  }

  public let purpose: Purpose
  public var name: String
  public private(set) var steps: [RoutineStep]
  private var entries: [Entry: String] = [:]
  // The task or group whose screen shows, as it was when that opened.
  public var openTask: TaskDraft?
  public var openGroup: GroupDraft?
  // What went wrong with saving, for an alert.
  public var problem: String?
  // Turns true once the editor has saved, to close it.
  public private(set) var isSaved = false
  private let original: Routine
  private let services: Services

  convenience init(services: Services) {
    self.init(Routine(name: "", steps: []), purpose: .add, services: services)
  }

  convenience init(editing routine: Routine, services: Services) {
    self.init(routine, purpose: .edit, services: services)
  }

  private init(_ routine: Routine, purpose: Purpose, services: Services) {
    self.purpose = purpose
    original = routine
    name = routine.name
    steps = routine.steps
    self.services = services
  }

  public var rows: [StepRow] { steps.rows }

  public var groups: [GroupDraft] {
    steps.compactMap { step in
      guard let name = step.content.groupName else { return nil }
      return GroupDraft(id: step.id, name: name)
    }
  }

  // MARK: Adding

  // What the field holds so far.
  public subscript(entry: Entry) -> String {
    get { entries[entry, default: ""] }
    set { entries[entry] = newValue }
  }

  // Adds a task or a group for each line that isn't blank. Returns the field to type in next, which
  // for a new group is its own, or nil when nothing was added.
  @discardableResult
  public func add(_ lines: [String], at entry: Entry) -> Entry? {
    let names = lines.map(\.trimmed).filter { !$0.isEmpty }
    guard !names.isEmpty else { return nil }
    let tasks = names.map { RoutineTask(name: $0) }
    switch entry {
    case .step: steps += tasks.map { RoutineStep(.task($0)) }
    case .task(let group): changeGroup(group) { $1 += tasks }
    case .group:
      let groups = names.map { RoutineStep(.group(name: $0, tasks: [])) }
      steps += groups
      return groups.last.map { .task(in: $0.id) }
    }
    return entry
  }

  // MARK: Moving

  public func move(_ rows: IndexSet, to destination: Int) {
    guard let row = rows.first else { return }
    steps.moveRow(at: row, to: destination)
  }

  public func canMove(_ row: StepRow.ID, _ direction: Direction) -> Bool {
    destination(of: row, direction) != nil
  }

  // Moves a task past the row above or below it, which can take it into a group or out of one, or a
  // group past a whole step. Returns what VoiceOver says of it.
  public func move(_ row: StepRow.ID, _ direction: Direction) -> String? {
    let rows = rows
    guard let source = rows.firstIndex(where: { $0.id == row }),
      let destination = destination(of: row, direction)
    else { return nil }
    let isUp = direction == .up
    let passed = rows[isUp ? source - 1 : destination - 1]
    let side = isUp ? "above" : "below"
    let result =
      switch (rows[source], passed) {
      case (.group, _), (_, .task): "\(side) \(passed.name)"
      case (_, .group): "\(isUp ? "out of" : "into") \(passed.name)"
      case (_, .groupEnd): "\(isUp ? "into" : "out of") \(passed.name)"
      }
    steps.moveRow(at: source, to: destination)
    return "Moved \(result)"
  }

  // The row that one goes before when it moves, or nil when it is already first or last.
  private func destination(of row: StepRow.ID, _ direction: Direction) -> Int? {
    let rows = rows
    guard let source = rows.firstIndex(where: { $0.id == row }) else { return nil }
    guard case .group(let id) = row else {
      switch direction {
      case .up: return source > 0 ? source - 1 : nil
      case .down: return source < rows.count - 1 ? source + 2 : nil
      }
    }
    guard let end = rows.firstIndex(where: { $0.id == .groupEnd(id) }) else { return nil }
    switch direction {
    case .up: return source > 0 ? source - 1 : nil
    case .down: return end < rows.count - 1 ? end + 2 : nil
    }
  }

  // MARK: Changing one

  public func open(_ row: StepRow) {
    switch row {
    case .task(let task, _):
      let step = steps.first { $0.content.tasks.contains(task) }
      openTask = TaskDraft(
        id: task.id,
        name: task.name,
        note: task.note,
        group: step?.content.groupName == nil ? nil : step?.id
      )
    case .group(let id, let name, _): openGroup = GroupDraft(id: id, name: name)
    case .groupEnd: break
    }
  }

  // Takes what the task's screen holds. With a blank name, it keeps the one it had.
  public func change(_ draft: TaskDraft) {
    let name = draft.name.trimmed.isEmpty ? openTask?.name : draft.name.trimmed
    for (index, step) in steps.enumerated() {
      let tasks = step.content.tasks.map { task in
        guard task.id == draft.id else { return task }
        return RoutineTask(id: task.id, name: name ?? task.name, note: draft.note.trimmed)
      }
      steps[index].content = step.content.with(tasks)
    }
    put(draft.id, in: draft.group)
  }

  public func change(_ draft: GroupDraft) {
    let name = draft.name.trimmed.isEmpty ? openGroup?.name : draft.name.trimmed
    changeGroup(draft.id) { current, _ in current = name ?? current }
  }

  // Moves a task to the end of a group, or out of the one it is in, to just after that.
  private func put(_ task: RoutineTask.ID, in group: RoutineStep.ID?) {
    guard let step = steps.first(where: { $0.content.tasks.contains { $0.id == task } }) else {
      return
    }
    let current = step.content.groupName == nil ? nil : step.id
    guard current != group, let end = group ?? current else { return }
    let rows = rows
    guard let source = rows.firstIndex(where: { $0.id == .task(task) }),
      let destination = rows.firstIndex(where: { $0.id == .groupEnd(end) })
    else { return }
    steps.moveRow(at: source, to: group == nil ? destination + 1 : destination)
  }

  // MARK: Deleting

  // Deletes a task, or a group with its tasks.
  public func delete(_ row: StepRow.ID) {
    switch row {
    case .task(let id):
      steps = steps.compactMap { step in
        guard step.content.tasks.contains(where: { $0.id == id }) else { return step }
        guard step.content.groupName != nil else { return nil }
        let tasks = step.content.tasks.filter { $0.id != id }
        return RoutineStep(id: step.id, step.content.with(tasks))
      }
    case .group(let id):
      steps.removeAll { $0.id == id }
      entries[.task(in: id)] = nil
    case .groupEnd: break
    }
  }

  // Deletes a group and leaves its tasks in its place, as steps of their own.
  public func ungroup(_ row: StepRow.ID) {
    guard case .group(let id) = row, let index = steps.firstIndex(where: { $0.id == id })
    else { return }
    let tasks = steps[index].content.tasks
    delete(row)
    steps.insert(contentsOf: tasks.map { RoutineStep(.task($0)) }, at: index)
  }

  // MARK: Saving

  public var canSave: Bool { !name.trimmed.isEmpty }

  // Whether closing the editor would lose something.
  public var hasChanges: Bool {
    name != original.name || steps != original.steps
      || entries.values.contains { !$0.trimmed.isEmpty }
  }

  // Saves once, with what the fields that add still hold. A second tap can reach the button while the
  // editor closes.
  public func save() {
    guard canSave, !isSaved else { return }
    for entry in groups.map({ Entry.task(in: $0.id) }) + [.step, .group] {
      if let line = entries.removeValue(forKey: entry) { add([line], at: entry) }
    }
    do {
      try services.database.save(Routine(id: original.id, name: name.trimmed, steps: steps))
      isSaved = true
    } catch {
      services.reporter.report(.saveRoutine, error)
      problem = AppFailure.saveRoutine.explanation
    }
  }

  private func changeGroup(
    _ id: RoutineStep.ID,
    _ change: (inout String, inout [RoutineTask]) -> Void
  ) {
    guard let index = steps.firstIndex(where: { $0.id == id }),
      case .group(var name, var tasks) = steps[index].content
    else { return }
    change(&name, &tasks)
    steps[index].content = .group(name: name, tasks: tasks)
  }
}

extension StepContent<RoutineTask> {
  // The same task or group, with other tasks in it.
  fileprivate func with(_ tasks: [RoutineTask]) -> StepContent {
    switch self {
    case .task(let task): .task(tasks.first ?? task)
    case .group(let name, _): .group(name: name, tasks: tasks)
    }
  }
}

extension String {
  // Without the spaces and line breaks around it.
  var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
