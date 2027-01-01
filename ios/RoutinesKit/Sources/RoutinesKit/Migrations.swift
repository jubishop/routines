// Copyright Justin Bishop, 2027

import GRDB

extension AppDatabase {
  // The schema's history. Once a build that ran a migration ships, that migration never changes, so
  // a new one goes at the end.
  static var migrator: DatabaseMigrator {
    var migrator = DatabaseMigrator()

    #if DEBUG
    migrator.eraseDatabaseOnSchemaChange = true
    #endif

    migrator.registerMigration("v1") { db in
      try db.create(table: "routine") { t in
        t.primaryKey("id", .blob)
        t.column("name", .text).notNull()
      }
      try db.create(table: "routineStep") { t in
        t.primaryKey("id", .blob)
        t.belongsTo("routine", onDelete: .cascade).notNull()
        t.column("position", .integer).notNull()
        // Null for a step that is a single task, which is then the only one it has.
        t.column("groupName", .text)
      }
      try db.create(table: "routineTask") { t in
        t.primaryKey("id", .blob)
        t.belongsTo("routineStep", onDelete: .cascade).notNull()
        t.column("position", .integer).notNull()
        t.column("name", .text).notNull()
        t.column("note", .text).notNull()
      }

      // A run has its own copy of all that the routine holds, its name included.
      try db.create(table: "run") { t in
        t.primaryKey("id", .blob)
        t.belongsTo("routine", onDelete: .cascade).notNull()
        t.column("name", .text).notNull()
        t.column("startedAt", .datetime).notNull()
        // Null while a task is open.
        t.column("finishedAt", .datetime)
        // Null until the run becomes history.
        t.column("clearedAt", .datetime)
      }
      try db.create(
        index: "runInProgress",
        on: "run",
        columns: ["routineId"],
        unique: true,
        condition: Column("clearedAt") == nil
      )
      try db.create(table: "runStep") { t in
        t.primaryKey("id", .blob)
        t.belongsTo("run", onDelete: .cascade).notNull()
        t.column("position", .integer).notNull()
        t.column("groupName", .text)
        // The step of the routine that it matches, or null for one added for this run only. It isn't
        // a foreign key, since the run keeps it when the routine loses that step.
        t.column("routineStepId", .blob)
      }
      try db.create(table: "runTask") { t in
        t.primaryKey("id", .blob)
        t.belongsTo("runStep", onDelete: .cascade).notNull()
        t.column("position", .integer).notNull()
        t.column("name", .text).notNull()
        t.column("note", .text).notNull()
        t.column("state", .text).notNull().check(sql: "state IN ('open', 'done', 'skipped')")
        // What it was added for during the run, or null for one the run started with.
        t.column("addedFor", .text).check(sql: "addedFor IN ('run', 'routine')")
      }
    }

    return migrator
  }
}
