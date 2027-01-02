// Copyright Justin Bishop, 2027

import Foundation
import Testing

@testable import RoutinesKit

@MainActor
struct RoutinesModelTests {
  private let shelf: Shelf
  private let lines = Lines()
  private let model: RoutinesModel

  init() throws {
    shelf = try Shelf()
    model = RoutinesModel(services: Services(database: shelf.database, reporter: lines.log))
  }

  private var shown: [String] {
    guard case .routines(let routines) = model.contents else { return [] }
    return routines.map(\.name)
  }

  // Waits for the list to show what `condition` looks for. The database tells the model of a change
  // soon after it.
  private func until(_ condition: () -> Bool) async throws {
    while !condition() {
      try Task.checkCancellation()
      await Task.yield()
    }
  }

  @Test(.timeLimit(.minutes(5)))
  func followsWhatTheEditorSaves() async throws {
    #expect(model.contents == .loading)
    model.start()
    #expect(model.contents == .noRoutines)

    model.add()
    let new = try #require(model.editor)
    new.name = "Camping Trip"
    new.save()
    try await until { shown == ["Camping Trip"] }

    let id = try #require(try shelf.summaries.first?.id)
    model.edit(id)
    let editor = try #require(model.editor)
    #expect(editor.purpose == .edit && editor.name == "Camping Trip")
    editor.name = "Winter Trip"
    editor.save()
    try await until { shown == ["Winter Trip"] }

    model.delete(id)
    try await until { model.contents == .noRoutines }
    #expect(model.problem == nil && lines.written.isEmpty)
  }

  @Test func saysWhenARoutineCannotBeDeleted() throws {
    let piano = Routine(name: "Piano", steps: [])
    try shelf.database.save(piano)
    try shelf.breakDatabase()

    model.delete(piano.id)

    #expect(model.problem?.contains("couldn't save") == true)
    #expect(lines.written == ["DeleteRoutineFailure: GRDB.DatabaseError 8"])
    #expect(try shelf.summaries.count == 1)
  }
}

struct RoutineSummaryTests {
  @Test func putsThoseInProgressFirstWithWhatIsDone() throws {
    let shelf = try Shelf()
    func add(_ name: String, started: Bool = true) throws -> (Routine.ID, Run.ID?) {
      let routine = Routine(name: name, steps: [.task("One"), .group("More", "Two", "Three")])
      try shelf.database.save(routine)
      return (routine.id, started ? try shelf.database.startRun(of: routine.id) : nil)
    }
    func finish(_ run: Run.ID, at now: Date) throws {
      for task in ["One", "Two", "Three"] { try shelf.mark(task, .done, in: run, at: now) }
    }
    _ = try add("Attic", started: false)
    // One with a run that was given up, which isn't one that was done.
    try shelf.database.clear(try #require(try add("Bike").1))
    let (car, carRun) = try add("Car")
    for time in [minute(1), minute(5)] {
      let run = try time == minute(1) ? #require(carRun) : shelf.database.startRun(of: car)
      try finish(run, at: time)
      try shelf.database.clear(run, at: minute(9))
    }
    try finish(try #require(try add("Dishes").1), at: minute(2))
    _ = try add("Yard")
    let trip = try #require(try add("Trip").1)
    try shelf.mark("One", .done, in: trip)
    try shelf.mark("Three", .skipped, in: trip)

    let summaries = try shelf.summaries

    #expect(summaries.map(\.name) == ["Trip", "Yard", "Attic", "Bike", "Car", "Dishes"])
    #expect(
      summaries.map(\.state) == [
        .inProgress(RunProgress(done: 1, skipped: 1, total: 3)),
        .inProgress(RunProgress(done: 0, skipped: 0, total: 3)),
        .neverDone, .neverDone, .lastDone(minute(5)), .finished,
      ]
    )
    #expect(summaries[0].stateText(on: minute(0)) == "In progress, 1 of 3 done, 1 skipped")
    #expect(summaries[1].stateText(on: minute(0)) == "In progress, 0 of 3 done")
    #expect(summaries[2].stateText(on: minute(0)) == "Never done")
    #expect(summaries[5].stateText(on: minute(0)) == "Finished")
  }

  @Test(arguments: [
    // The evening before, less than a day ago.
    ("2026-03-09", "yesterday"), ("2026-03-10", "today"), ("2026-03-11", "today"),
    ("2026-03-08", "2 days ago"), ("2026-02-25", "13 days ago"), ("2026-02-24", "2 weeks ago"),
    ("2026-02-03", "5 weeks ago"), ("2026-01-11", "8 weeks ago"), ("2026-01-10", "2 months ago"),
    ("2024-03-11", "23 months ago"), ("2024-03-10", "2 years ago"),
  ])
  func saysHowLongAgoItWasDone(day: String, age: String) throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let format = Date.ISO8601FormatStyle(timeZone: calendar.timeZone)
      .year().month().day().time(includingFractionalSeconds: false)
    let done = try format.parse("\(day)T21:00:00")
    let now = try format.parse("2026-03-10T08:00:00")
    let summary = RoutineSummary(id: UUID(), name: "Piano", state: .lastDone(done))

    #expect(summary.stateText(on: now, calendar: calendar) == "Last done \(age)")
  }
}
