// Copyright Justin Bishop, 2027

import Foundation

// Something the person does again and again, as steps to do in order.
public struct Routine: Identifiable, Hashable, Sendable {
  public let id: UUID
  public var name: String
  public var steps: [RoutineStep]

  init(id: UUID = UUID(), name: String, steps: [RoutineStep]) {
    self.id = id
    self.name = name
    self.steps = steps
  }
}

public struct RoutineStep: Identifiable, Hashable, Sendable {
  public let id: UUID
  public var content: StepContent<RoutineTask>

  init(id: UUID = UUID(), _ content: StepContent<RoutineTask>) {
    self.id = id
    self.content = content
  }
}

public struct RoutineTask: Identifiable, Hashable, Sendable {
  public let id: UUID
  public var name: String
  // Empty for none.
  public var note: String

  init(id: UUID = UUID(), name: String, note: String = "") {
    self.id = id
    self.name = name
    self.note = note
  }
}

// What a step of a routine or a run holds: one task, or a named group of tasks, which can be done in
// any order.
public enum StepContent<Item: Hashable & Sendable>: Hashable, Sendable {
  case task(Item)
  case group(name: String, tasks: [Item])

  // As the database keeps it, with no group name for a single task.
  init(groupName: String?, tasks: [Item]) throws {
    if let groupName {
      self = .group(name: groupName, tasks: tasks)
    } else if let task = tasks.first, tasks.count == 1 {
      self = .task(task)
    } else {
      throw AppDatabase.Failure.malformedStep
    }
  }

  public var tasks: [Item] {
    switch self {
    case .task(let task): [task]
    case .group(_, let tasks): tasks
    }
  }

  // Nil for a single task.
  public var groupName: String? {
    switch self {
    case .task: nil
    case .group(let name, _): name
    }
  }
}
