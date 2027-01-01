// Copyright Justin Bishop, 2027

import Foundation
import GRDB

private struct RunRow: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "run"

  let id: UUID
  let routineId: UUID
  let name: String
  let startedAt: Date
  let finishedAt: Date?
  let clearedAt: Date?
}

private struct RunStepRow: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "runStep"

  let id: UUID
  let runId: UUID
  let position: Int
  let groupName: String?
  let routineStepId: UUID?
}

private struct RunTaskRow: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "runTask"

  let id: UUID
  let runStepId: UUID
  let position: Int
  let name: String
  let note: String
  let state: RunTask.State
  let addedFor: RunTask.Purpose?

  // A copy of a routine's task, with an ID of its own.
  init(_ task: RoutineTask, step: RunStep.ID, position: Int, addedFor: RunTask.Purpose? = nil) {
    id = UUID()
    runStepId = step
    self.position = position
    name = task.name
    note = task.note
    state = .open
    self.addedFor = addedFor
  }
}

// MARK: - Reading

extension AppDatabase {
  static func run(_ id: Run.ID, in db: Database) throws -> Run? {
    guard let run = try RunRow.fetchOne(db, key: id) else { return nil }
    let steps = try SQLRequest<RunStepRow>(
      literal: "SELECT * FROM runStep WHERE runId = \(id) ORDER BY position"
    )
    .fetchAll(db)
    let tasks = try SQLRequest<RunTaskRow>(
      literal: """
        SELECT runTask.* FROM runTask JOIN runStep ON runStep.id = runTask.runStepId
        WHERE runStep.runId = \(id) ORDER BY runTask.position
        """
    )
    .fetchAll(db)
    let tasksByStep = Dictionary(grouping: tasks, by: \.runStepId)
    return Run(
      id: id,
      routineID: run.routineId,
      name: run.name,
      steps: try steps.map { step in
        let tasks = (tasksByStep[step.id] ?? [])
          .map { task in
            RunTask(
              id: task.id,
              name: task.name,
              note: task.note,
              state: task.state,
              addedFor: task.addedFor
            )
          }
        return RunStep(
          id: step.id,
          content: try StepContent(groupName: step.groupName, tasks: tasks),
          routineStepID: step.routineStepId
        )
      },
      startedAt: run.startedAt,
      finishedAt: run.finishedAt,
      clearedAt: run.clearedAt
    )
  }

  // The routine's run that isn't cleared, finished or not.
  static func currentRun(of routine: Routine.ID, in db: Database) throws -> Run? {
    let id = try SQLRequest<UUID>(
      literal: "SELECT id FROM run WHERE routineId = \(routine) AND clearedAt IS NULL"
    )
    .fetchOne(db)
    guard let id else { return nil }
    return try run(id, in: db)
  }
}

// MARK: - Changes

extension AppDatabase {
  // Starts a run of a routine as it is now. One with no tasks is finished at once.
  @discardableResult
  func startRun(of routine: Routine.ID, at now: Date = Date()) throws -> Run.ID {
    try writer.write { db in
      guard let routine = try Self.routine(routine, in: db) else { throw Failure.routineGone }
      guard try Self.currentRun(of: routine.id, in: db) == nil else {
        throw Failure.runInProgress
      }
      let run = UUID()
      try RunRow(
        id: run,
        routineId: routine.id,
        name: routine.name,
        startedAt: now,
        finishedAt: nil,
        clearedAt: nil
      )
      .insert(db)
      for (position, step) in routine.steps.enumerated() {
        let copy = RunStepRow(
          id: UUID(),
          runId: run,
          position: position,
          groupName: step.content.groupName,
          routineStepId: step.id
        )
        try copy.insert(db)
        for (position, task) in step.content.tasks.enumerated() {
          try RunTaskRow(task, step: copy.id, position: position).insert(db)
        }
      }
      try Self.updateFinish(of: run, at: now, in: db)
      return run
    }
  }

  // Does, skips, or reopens a task.
  func mark(
    _ task: RunTask.ID,
    _ state: RunTask.State,
    in run: Run.ID,
    at now: Date = Date()
  ) throws {
    try change(run, at: now) { run, db in
      guard run.allows(state, for: task) else { throw Failure.taskLocked }
      try db.execute(literal: "UPDATE runTask SET state = \(state) WHERE id = \(task)")
    }
  }

  // Adds a task to a run, and to its routine too when it is for both.
  func add(
    _ task: RoutineTask,
    at place: Run.Place,
    of run: Run.ID,
    for purpose: RunTask.Purpose,
    at now: Date = Date()
  ) throws {
    try change(run, at: now) { run, db in
      guard run.allows(place) else { throw Failure.placeLocked }
      var routineStep: RoutineStep.ID?
      if purpose == .routine {
        guard var routine = try Self.routine(run.routineID, in: db) else {
          throw Failure.routineGone
        }
        routineStep = routine.add(task, at: place, of: run)
        try Self.save(routine, in: db)
      }
      switch place {
      case .group(let step):
        let position = run.steps.first { $0.id == step }?.content.tasks.count ?? 0
        try RunTaskRow(task, step: step, position: position, addedFor: purpose).insert(db)
      case .step(let index):
        try db.execute(
          literal: """
            UPDATE runStep SET position = position + 1
            WHERE runId = \(run.id) AND position >= \(index)
            """
        )
        let step = RunStepRow(
          id: UUID(),
          runId: run.id,
          position: index,
          groupName: nil,
          routineStepId: routineStep
        )
        try step.insert(db)
        try RunTaskRow(task, step: step.id, position: 0, addedFor: purpose).insert(db)
      }
    }
  }

  // Keeps a run as history, finished or not, so that its routine can start another.
  func clear(_ run: Run.ID, at now: Date = Date()) throws {
    try change(run, at: now) { run, db in
      try db.execute(literal: "UPDATE run SET clearedAt = \(now) WHERE id = \(run.id)")
    }
  }

  // Makes a change to a run that isn't cleared, then records whether that finished it.
  private func change(
    _ run: Run.ID,
    at now: Date,
    _ body: (Run, Database) throws -> Void
  ) throws {
    try writer.write { db in
      guard let current = try Self.run(run, in: db) else { throw Failure.runGone }
      guard current.clearedAt == nil else { throw Failure.runCleared }
      try body(current, db)
      try Self.updateFinish(of: run, at: now, in: db)
    }
  }

  // Records when a run's last open task went, or that it has one again.
  private static func updateFinish(of id: Run.ID, at now: Date, in db: Database) throws {
    guard let run = try run(id, in: db) else { throw Failure.runGone }
    let finishedAt = run.currentStep == nil ? run.finishedAt ?? now : nil
    try db.execute(literal: "UPDATE run SET finishedAt = \(finishedAt) WHERE id = \(id)")
  }
}
