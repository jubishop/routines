// Copyright Justin Bishop, 2027

import Foundation
import GRDB

// One time through a routine, with its own copy of the routine as it was at the start. Here are the
// rules for what can change in it, until it is cleared and nothing can.
public struct Run: Identifiable, Hashable, Sendable {
  // Where a task can be added during the run.
  public enum Place: Hashable, Sendable {
    // At the end of this group.
    case group(RunStep.ID)
    // As a step of its own, which takes this index among the run's steps.
    case step(Int)
  }

  public let id: UUID
  public let routineID: Routine.ID
  public let name: String
  public let steps: [RunStep]
  public let startedAt: Date
  // When its last open task was done or skipped, or nil while one is open.
  public let finishedAt: Date?
  public let clearedAt: Date?

  // The first step with an open task, and the only one whose tasks can be done or skipped. Nil once
  // no task is open.
  public var currentStep: RunStep? { steps.first { !$0.isFinished } }

  // Whether a task can be marked as `state`. A task that was done or skipped can be reopened in any
  // step, and the steps after it keep their marks.
  public func allows(_ state: RunTask.State, for task: RunTask.ID) -> Bool {
    let steps = state == .open ? steps : steps.filter { $0.id == currentStep?.id }
    return steps.contains { step in step.content.tasks.contains { $0.id == task } }
  }

  // Whether a task can be added at `place`: in any unfinished group, or as a step at or after the
  // current one, which is the end when no task is open.
  public func allows(_ place: Place) -> Bool {
    switch place {
    case .group(let id):
      return steps.contains { $0.id == id && $0.content.groupName != nil && !$0.isFinished }
    case .step(let index):
      let current = steps.firstIndex { !$0.isFinished } ?? steps.endIndex
      return (current...steps.endIndex).contains(index)
    }
  }
}

public struct RunStep: Identifiable, Hashable, Sendable {
  public let id: UUID
  public let content: StepContent<RunTask>
  // The routine's step that it matches, which the routine may have lost since, or nil for one added
  // for this run only.
  let routineStepID: RoutineStep.ID?

  // Whether no task is open. A group without tasks has none, so it never blocks the run.
  public var isFinished: Bool { content.tasks.allSatisfy { $0.state != .open } }
}

public struct RunTask: Identifiable, Hashable, Sendable {
  public enum State: String, Codable, Sendable, DatabaseValueConvertible {
    case open
    case done
    case skipped
  }

  // What a task added during a run is for.
  public enum Purpose: String, Codable, Sendable, DatabaseValueConvertible {
    // This run only.
    case run
    // The routine too, from now on.
    case routine
  }

  public let id: UUID
  public let name: String
  // Empty for none.
  public let note: String
  public let state: State
  // Nil for a task the run started with.
  public let addedFor: Purpose?
}

extension Routine {
  // Adds a task that a run is getting at `place`, in the matching place here. Once the steps here
  // aren't those the run has from the routine, in the same order, no place matches, and the task
  // goes at the end. Returns the step it made, or nil when the task joined a group.
  mutating func add(_ task: RoutineTask, at place: Run.Place, of run: Run) -> RoutineStep.ID? {
    let step = RoutineStep(.task(task))
    let shared = run.steps.filter { $0.routineStepID != nil }
    let matches = steps.elementsEqual(shared) { mine, theirs in
      mine.id == theirs.routineStepID
        && (mine.content.groupName == nil) == (theirs.content.groupName == nil)
    }
    guard matches else {
      steps.append(step)
      return step.id
    }
    switch place {
    case .group(let id):
      guard let index = shared.firstIndex(where: { $0.id == id }),
        case .group(let name, let tasks) = steps[index].content
      else { fatalError("A run's group matches no group of its routine") }
      steps[index].content = .group(name: name, tasks: tasks + [task])
      return nil
    case .step(let index):
      steps.insert(step, at: run.steps[..<index].count { $0.routineStepID != nil })
      return step.id
    }
  }
}
