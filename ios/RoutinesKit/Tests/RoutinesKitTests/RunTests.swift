// Copyright Justin Bishop, 2027

import Foundation
import Testing

@testable import RoutinesKit

struct RunTests {
  private let shelf: Shelf
  private let trip: Routine
  private let run: Run.ID
  private var database: AppDatabase { shelf.database }

  // A trip, with a run that started at minute 0.
  init() throws {
    shelf = try Shelf()
    trip = Routine(
      name: "Camping Trip",
      steps: [
        .task("Weather", note: "For both nights"),
        .group("Clothes", "Socks", "Jacket"),
        .task("Car"),
      ]
    )
    try shelf.database.save(trip)
    run = try shelf.database.startRun(of: trip.id, at: minute(0))
  }

  // MARK: Starting and clearing

  @Test func startsWithACopyOfTheRoutine() throws {
    let started = try shelf.run(run)

    #expect(started.name == "Camping Trip" && started.routineID == trip.id)
    #expect(started.outline == ["Weather", "Clothes: Socks, Jacket", "Car"])
    #expect(started.steps.first?.content.tasks.first?.note == "For both nights")
    #expect(started.startedAt == minute(0))
    #expect(started.finishedAt == nil && started.clearedAt == nil)
  }

  @Test func aRoutineHasOneRunAtATime() throws {
    let piano = Routine(name: "Piano", steps: [.task("Scales")])
    try database.save(piano)

    #expect(throws: AppDatabase.Failure.runInProgress) { try database.startRun(of: trip.id) }
    let other = try database.startRun(of: piano.id)
    #expect(try shelf.currentRun(of: trip.id)?.id == run)
    #expect(try shelf.currentRun(of: piano.id)?.id == other)

    // A finished run still has to be cleared first.
    try shelf.mark("Scales", .done, in: other)
    #expect(throws: AppDatabase.Failure.runInProgress) { try database.startRun(of: piano.id) }
    try database.clear(other)
    #expect(try shelf.currentRun(of: piano.id) == nil)
    let next = try database.startRun(of: piano.id)
    #expect(try shelf.run(next).outline == ["Scales"])
  }

  @Test func clearingKeepsARunAsItWas() throws {
    try shelf.mark("Weather", .done, in: run)
    try database.clear(run, at: minute(5))
    let next = try database.startRun(of: trip.id)
    for task in ["Weather", "Socks", "Jacket", "Car"] {
      try shelf.mark(task, .done, in: next, at: minute(8))
    }
    try database.clear(next, at: minute(9))

    let unfinished = try shelf.run(run)
    #expect(unfinished.outline == ["Weather done", "Clothes: Socks, Jacket", "Car"])
    #expect(unfinished.finishedAt == nil && unfinished.clearedAt == minute(5))
    let finished = try shelf.run(next)
    #expect(finished.finishedAt == minute(8) && finished.clearedAt == minute(9))

    // History never changes.
    #expect(throws: AppDatabase.Failure.runCleared) { try shelf.mark("Socks", .done, in: run) }
    #expect(throws: AppDatabase.Failure.runCleared) { try shelf.mark("Weather", .open, in: run) }
    #expect(throws: AppDatabase.Failure.runCleared) {
      try database.add(RoutineTask(name: "Tent"), at: .step(3), of: run, for: .routine)
    }
    #expect(throws: AppDatabase.Failure.runCleared) { try database.clear(run) }
    #expect(try shelf.run(run) == unfinished)
    #expect(try shelf.routine(trip.id) == trip)
  }

  // MARK: Order

  @Test func onlyTheCurrentStepCanBeDoneOrSkipped() throws {
    for state in [RunTask.State.done, .skipped] {
      for task in ["Socks", "Car"] {
        #expect(throws: AppDatabase.Failure.taskLocked) { try shelf.mark(task, state, in: run) }
      }
    }
    try shelf.mark("Weather", .skipped, in: run, at: minute(1))
    // A group's tasks go in any order, and all of them before the next step.
    try shelf.mark("Jacket", .done, in: run, at: minute(2))
    #expect(throws: AppDatabase.Failure.taskLocked) { try shelf.mark("Car", .done, in: run) }
    try shelf.mark("Socks", .skipped, in: run, at: minute(3))
    #expect(try shelf.run(run).finishedAt == nil)
    try shelf.mark("Car", .done, in: run, at: minute(4))

    let finished = try shelf.run(run)
    #expect(
      finished.outline == ["Weather skipped", "Clothes: Socks skipped, Jacket done", "Car done"]
    )
    #expect(finished.currentStep == nil && finished.finishedAt == minute(4))
  }

  @Test func reopeningMovesTheCurrentStepBack() throws {
    for task in ["Weather", "Socks", "Jacket", "Car"] {
      try shelf.mark(task, .done, in: run, at: minute(1))
    }

    try shelf.mark("Jacket", .open, in: run, at: minute(2))

    let reopened = try shelf.run(run)
    #expect(reopened.outline == ["Weather done", "Clothes: Socks done, Jacket", "Car done"])
    #expect(reopened.currentStep?.content.groupName == "Clothes" && reopened.finishedAt == nil)
    // The steps around it are locked again, though what is done there can be reopened.
    for task in ["Weather", "Car"] {
      #expect(throws: AppDatabase.Failure.taskLocked) { try shelf.mark(task, .skipped, in: run) }
    }
    try shelf.mark("Car", .open, in: run)
    try shelf.mark("Jacket", .done, in: run)
    #expect(try shelf.run(run).currentStep?.content.tasks.first?.name == "Car")
    try shelf.mark("Car", .skipped, in: run, at: minute(3))
    #expect(try shelf.run(run).finishedAt == minute(3))
  }

  @Test func aGroupWithoutTasksNeverBlocks() throws {
    let empty = Routine(
      name: "Spring Cleaning",
      steps: [.group("Before"), .task("Dust"), .group("Between"), .task("Mop"), .group("After")]
    )
    try database.save(empty)
    let run = try database.startRun(of: empty.id)

    try shelf.mark("Dust", .done, in: run)
    try shelf.mark("Mop", .done, in: run, at: minute(1))
    #expect(try shelf.run(run).finishedAt == minute(1))

    // With nothing to do at all, a run is finished from the start.
    let bare = Routine(name: "Someday", steps: [.group("Ideas")])
    try database.save(bare)
    let bareRun = try database.startRun(of: bare.id, at: minute(2))
    #expect(try shelf.run(bareRun).finishedAt == minute(2))
  }

  // MARK: Adding a task

  @Test func addsATaskForThisRunOnly() throws {
    try shelf.mark("Weather", .done, in: run)

    try shelf.add("Hat", at: .group("Clothes"), of: run, for: .run)
    try shelf.add("Tent", at: .step(1), of: run, for: .run)
    try shelf.add("Gas", at: .step(4), of: run, for: .run)

    let added = try shelf.run(run)
    #expect(added.outline == ["Weather done", "Tent", "Clothes: Socks, Jacket, Hat", "Car", "Gas"])
    #expect(added.currentStep?.content.tasks.map(\.name) == ["Tent"])
    let marked = added.steps.flatMap(\.content.tasks).filter { $0.addedFor == .run }
    #expect(marked.map(\.name) == ["Tent", "Hat", "Gas"])
    #expect(try shelf.routine(trip.id) == trip)
  }

  @Test func addsNoTaskToWhatIsFinished() throws {
    try shelf.mark("Weather", .done, in: run)
    #expect(throws: AppDatabase.Failure.placeLocked) {
      try shelf.add("Tent", at: .step(0), of: run, for: .run)
    }

    for task in ["Socks", "Jacket", "Car"] { try shelf.mark(task, .done, in: run) }
    #expect(throws: AppDatabase.Failure.placeLocked) {
      try shelf.add("Hat", at: .group("Clothes"), of: run, for: .routine)
    }
    #expect(throws: AppDatabase.Failure.placeLocked) {
      try shelf.add("Tent", at: .step(2), of: run, for: .routine)
    }
    #expect(try shelf.routine(trip.id) == trip)

    // Past the last step, it reopens the run.
    try shelf.add("Tent", at: .step(3), of: run, for: .run)
    #expect(try shelf.run(run).currentStep?.content.tasks.map(\.name) == ["Tent"])
    #expect(try shelf.run(run).finishedAt == nil)
  }

  @Test func addsATaskForTheRoutineInTheMatchingPlace() throws {
    // What only the run has doesn't count toward the place.
    try shelf.add("Gas", at: .step(0), of: run, for: .run)
    try shelf.add("Map", at: .step(2), of: run, for: .routine, note: "On paper")
    try shelf.add("Hat", at: .group("Clothes"), of: run, for: .routine)
    try shelf.add("Tent", at: .step(4), of: run, for: .routine)

    let added = try shelf.run(run)
    #expect(
      added.outline == ["Gas", "Weather", "Map", "Clothes: Socks, Jacket, Hat", "Tent", "Car"]
    )
    let marked = added.steps.flatMap(\.content.tasks).filter { $0.addedFor == .routine }
    #expect(marked.map(\.name) == ["Map", "Hat", "Tent"])
    let routine = try shelf.routine(trip.id)
    #expect(
      routine?.outline == ["Weather", "Map", "Clothes: Socks, Jacket, Hat", "Tent", "Car"]
    )
    #expect(routine?.steps[1].content.tasks.first?.note == "On paper")
  }

  // New names, notes, and tasks in a group leave the steps where they were.
  @Test func anEditThatMovesNoStepKeepsTheMatchingPlace() throws {
    var edited = trip
    edited.steps[0].content = .task(RoutineTask(name: "Forecast"))
    edited.steps[1].content = .group(name: "Layers", tasks: [RoutineTask(name: "Fleece")])
    try database.save(edited)

    try shelf.add("Hat", at: .group("Clothes"), of: run, for: .routine)
    try shelf.add("Map", at: .step(1), of: run, for: .routine)

    #expect(
      try shelf.routine(trip.id)?.outline == ["Forecast", "Map", "Layers: Fleece, Hat", "Car"]
    )
  }

  @Test(arguments: StepChange.allCases)
  func addsATaskAtTheEndOnceTheRoutinesStepsHaveChanged(change: StepChange) throws {
    var edited = trip
    change.apply(to: &edited)
    try database.save(edited)

    try shelf.add("Map", at: .step(1), of: run, for: .routine)
    try shelf.add("Hat", at: .group("Clothes"), of: run, for: .routine)

    #expect(try shelf.routine(trip.id)?.outline == edited.outline + ["Map", "Hat"])
    #expect(
      try shelf.run(run).outline == ["Weather", "Map", "Clothes: Socks, Jacket, Hat", "Car"]
    )
  }

  enum StepChange: CaseIterable {
    case added
    case removed
    case moved
    case ungrouped

    func apply(to routine: inout Routine) {
      switch self {
      case .added: routine.steps.append(.task("Lock the door"))
      case .removed: routine.steps.removeFirst()
      case .moved: routine.steps.swapAt(0, 1)
      case .ungrouped: routine.steps[1].content = .task(RoutineTask(name: "Clothes"))
      }
    }
  }

  // MARK: The routine and the app during a run

  @Test func editingTheRoutineLeavesItsRunAlone() throws {
    let before = try shelf.run(run)
    try database.save(Routine(id: trip.id, name: "Day Trip", steps: [.task("Lunch")]))
    #expect(try shelf.run(run) == before)

    for task in ["Weather", "Socks", "Jacket", "Car"] { try shelf.mark(task, .done, in: run) }
    try database.clear(run)
    #expect(try shelf.run(run).name == "Camping Trip")
    #expect(try shelf.run(try database.startRun(of: trip.id)).outline == ["Lunch"])
  }

  @Test func deletingTheRoutineDeletesItsRuns() throws {
    try database.clear(run)
    let current = try database.startRun(of: trip.id)
    let weather = try #require(try shelf.run(current).task("Weather"))

    try database.delete(routine: trip.id)

    #expect(try shelf.routine(trip.id) == nil)
    #expect(throws: AppDatabase.Failure.runGone) { try database.mark(weather, .done, in: current) }
    #expect(throws: AppDatabase.Failure.routineGone) { try database.startRun(of: trip.id) }
    for table in ["routineStep", "routineTask", "run", "runStep", "runTask"] {
      #expect(try shelf.count(table) == 0, "\(table) has rows left")
    }
  }

  @Test func aRunSurvivesARelaunch() throws {
    try shelf.mark("Weather", .done, in: run)
    try shelf.mark("Jacket", .skipped, in: run)
    try shelf.add("Hat", at: .group("Clothes"), of: run, for: .run)
    let before = try shelf.run(run)

    try shelf.relaunch()

    #expect(try shelf.currentRun(of: trip.id) == before)
    try shelf.mark("Socks", .done, in: run)
    #expect(
      try shelf.run(run).outline
        == ["Weather done", "Clothes: Socks done, Jacket skipped, Hat", "Car"]
    )
  }
}
