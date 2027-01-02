// Copyright Justin Bishop, 2027

import Foundation
import GRDB

private struct RoutineRow: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "routine"

  let id: UUID
  let name: String
}

private struct RoutineStepRow: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "routineStep"

  let id: UUID
  let routineId: UUID
  let position: Int
  let groupName: String?
}

private struct RoutineTaskRow: Codable, FetchableRecord, PersistableRecord {
  static let databaseTableName = "routineTask"

  let id: UUID
  let routineStepId: UUID
  let position: Int
  let name: String
  let note: String
}

extension AppDatabase {
  static func routine(_ id: Routine.ID, in db: Database) throws -> Routine? {
    guard let routine = try RoutineRow.fetchOne(db, key: id) else { return nil }
    let steps = try SQLRequest<RoutineStepRow>(
      literal: "SELECT * FROM routineStep WHERE routineId = \(id) ORDER BY position"
    )
    .fetchAll(db)
    let tasks = try SQLRequest<RoutineTaskRow>(
      literal: """
        SELECT routineTask.* FROM routineTask
        JOIN routineStep ON routineStep.id = routineTask.routineStepId
        WHERE routineStep.routineId = \(id) ORDER BY routineTask.position
        """
    )
    .fetchAll(db)
    let tasksByStep = Dictionary(grouping: tasks, by: \.routineStepId)
    return Routine(
      id: id,
      name: routine.name,
      steps: try steps.map { step in
        let tasks = (tasksByStep[step.id] ?? [])
          .map { RoutineTask(id: $0.id, name: $0.name, note: $0.note) }
        return RoutineStep(
          id: step.id,
          try StepContent(groupName: step.groupName, tasks: tasks)
        )
      }
    )
  }

  func routine(_ id: Routine.ID) throws -> Routine? {
    try writer.read { db in try Self.routine(id, in: db) }
  }

  // Saves a routine, new or in place of what it was. Its runs stay as they are.
  func save(_ routine: Routine) throws {
    try writer.write { db in try Self.save(routine, in: db) }
  }

  static func save(_ routine: Routine, in db: Database) throws {
    try RoutineRow(id: routine.id, name: routine.name).upsert(db)
    try db.execute(literal: "DELETE FROM routineStep WHERE routineId = \(routine.id)")
    for (position, step) in routine.steps.enumerated() {
      try RoutineStepRow(
        id: step.id,
        routineId: routine.id,
        position: position,
        groupName: step.content.groupName
      )
      .insert(db)
      for (position, task) in step.content.tasks.enumerated() {
        try RoutineTaskRow(
          id: task.id,
          routineStepId: step.id,
          position: position,
          name: task.name,
          note: task.note
        )
        .insert(db)
      }
    }
  }

  // Deletes a routine with all its runs, the one in progress included.
  func delete(routine: Routine.ID) throws {
    try writer.write { db in
      try db.execute(literal: "DELETE FROM routine WHERE id = \(routine)")
    }
  }
}
