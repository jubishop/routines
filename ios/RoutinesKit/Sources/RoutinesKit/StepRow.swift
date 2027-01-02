// Copyright Justin Bishop, 2027

import Foundation

// A line of a routine's steps as the editor lists them. A group is several: its name, its tasks, and
// its end. So each place between two lines is in one group or in none, and a task that is dropped
// there goes where the line above it says.
public enum StepRow: Identifiable, Hashable, Sendable {
  public enum ID: Hashable, Sendable {
    case task(RoutineTask.ID)
    case group(RoutineStep.ID)
    case groupEnd(RoutineStep.ID)
  }

  case task(RoutineTask, groupName: String?)
  case group(RoutineStep.ID, name: String, taskCount: Int)
  case groupEnd(RoutineStep.ID, groupName: String)

  public var id: ID {
    switch self {
    case .task(let task, _): .task(task.id)
    case .group(let id, _, _): .group(id)
    case .groupEnd(let id, _): .groupEnd(id)
    }
  }

  // The task's name, or the group's.
  public var name: String {
    switch self {
    case .task(let task, _): task.name
    case .group(_, let name, _), .groupEnd(_, let name): name
    }
  }
}

extension [RoutineStep] {
  var rows: [StepRow] { flatMap(\.rows) }

  // Moves the row at `source` to before the row at `destination`. A group brings its tasks, and goes
  // past the whole of another group rather than into it. The end of a group stays where it is.
  mutating func moveRow(at source: Int, to destination: Int) {
    var rows = rows
    switch rows[source] {
    case .task:
      let row = rows.remove(at: source)
      rows.insert(row, at: destination > source ? destination - 1 : destination)
      self = steps(from: rows)
    case .group(let id, _, _): moveGroup(id, from: source, to: destination)
    case .groupEnd: break
    }
  }

  private mutating func moveGroup(_ id: RoutineStep.ID, from source: Int, to destination: Int) {
    guard let from = firstIndex(where: { $0.id == id }) else { return }
    // Where each step starts, and the end.
    let starts = reduce(into: [0]) { starts, step in
      starts.append((starts.last ?? 0) + step.rows.count)
    }
    let to =
      destination > source
      ? starts.firstIndex { $0 >= destination } : starts.lastIndex { $0 <= destination }
    guard let to else { return }
    let step = remove(at: from)
    insert(step, at: to > from ? to - 1 : to)
  }

  // The steps that rows in a new order make. A single task keeps its step, which a run may match.
  private func steps(from rows: [StepRow]) -> [RoutineStep] {
    var steps: [RoutineStep] = []
    // The tasks of the group that the rows are in.
    var grouped: [RoutineTask]?
    for row in rows {
      switch row {
      case .group: grouped = []
      case .groupEnd(let id, let name):
        steps.append(RoutineStep(id: id, .group(name: name, tasks: grouped ?? [])))
        grouped = nil
      case .task(let task, _):
        if grouped != nil {
          grouped?.append(task)
        } else {
          steps.append(first { $0.content == .task(task) } ?? RoutineStep(.task(task)))
        }
      }
    }
    return steps
  }
}

extension RoutineStep {
  fileprivate var rows: [StepRow] {
    switch content {
    case .task(let task): [.task(task, groupName: nil)]
    case .group(let name, let tasks):
      [.group(id, name: name, taskCount: tasks.count)]
        + tasks.map { .task($0, groupName: name) }
        + [.groupEnd(id, groupName: name)]
    }
  }
}
