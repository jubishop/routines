// Copyright Justin Bishop, 2027

import Foundation
import GRDB

// Made-up routines for UI tests, one in each state that the list shows.
enum SampleRoutines {
  static func write(to directory: URL, now: Date = Date()) throws {
    let database = try AppDatabase(directory: directory)
    func add(_ name: String, _ steps: [RoutineStep]) throws -> Routine {
      let routine = Routine(name: name, steps: steps)
      try database.save(routine)
      return routine
    }
    func task(_ name: String, note: String = "") -> RoutineStep {
      RoutineStep(.task(RoutineTask(name: name, note: note)))
    }
    func group(_ name: String, _ tasks: String...) -> RoutineStep {
      RoutineStep(.group(name: name, tasks: tasks.map { RoutineTask(name: $0) }))
    }
    // Runs a routine, with this many tasks done and the next one skipped or not.
    func run(_ routine: Routine, at time: Date, done: Int, skips: Bool = false) throws -> Run.ID {
      let id = try database.startRun(of: routine.id, at: time)
      let tasks = try database.writer.read { db in
        try AppDatabase.run(id, in: db)?.steps.flatMap(\.content.tasks) ?? []
      }
      for task in tasks.prefix(done) { try database.mark(task.id, .done, in: id, at: time) }
      if skips { try database.mark(tasks[done].id, .skipped, in: id, at: time) }
      return id
    }

    let trip = try add(
      "Camping Trip",
      [
        task("Check the weather", note: "For both nights"),
        group("Clothes", "Socks", "Jacket", "Swimsuit"),
        group("Food", "Rice", "Coffee"),
        task("Load the car"),
      ]
    )
    _ = try run(trip, at: now, done: 2, skips: true)
    let dishes = try add("Dishwasher", [task("Empty it"), task("Clean the filter")])
    _ = try run(dishes, at: now, done: 2)
    let piano = try add("Piano Practice", [group("Scales", "C major", "D minor"), task("A song")])
    // By the calendar, since the clocks can have changed in between.
    let fiveWeeksAgo = Calendar.current.date(byAdding: .day, value: -35, to: now) ?? now
    try database.clear(try run(piano, at: fiveWeeksAgo, done: 3), at: now)
    _ = try add("Spring Cleaning", [task("Dust", note: "Top to bottom"), task("Mop")])
  }
}
