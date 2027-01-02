// Copyright Justin Bishop, 2027

import Foundation
import Testing

@testable import RoutinesKit

@MainActor
struct RoutineEditorModelTests {
  private let shelf: Shelf
  private let lines = Lines()
  private let trip = Routine(
    name: "Camping Trip",
    steps: [
      .task("Weather", note: "For both nights"), .group("Clothes", "Socks", "Jacket"),
      .group("Food", "Rice"), .task("Car"),
    ]
  )
  // The trip's editor, whose rows are Weather, Clothes, Socks, Jacket, the end of Clothes, Food,
  // Rice, the end of Food, and Car.
  private let model: RoutineEditorModel

  init() throws {
    shelf = try Shelf()
    try shelf.database.save(trip)
    model = RoutineEditorModel(
      editing: trip,
      services: Services(database: shelf.database, reporter: lines.log)
    )
  }

  private var outline: [String] { model.steps.map(\.content).outline }

  private func row(_ name: String) throws -> StepRow {
    try #require(model.rows.first { $0.name == name })
  }

  private func openTask(_ name: String) throws -> RoutineEditorModel.TaskDraft {
    model.open(try row(name))
    return try #require(model.openTask)
  }

  // MARK: Adding

  @Test func addsALineAtATime() throws {
    let model = RoutineEditorModel(
      services: Services(database: shelf.database, reporter: lines.log)
    )
    #expect(!model.canSave && !model.hasChanges && model.purpose == .add)
    model.name = " Piano "
    #expect(model.add(["Tune it "], at: .step) == .step)
    let group = try #require(model.add(["Scales"], at: .group))
    #expect(model.add(["C", " ", "D"], at: group) == group)
    // A blank line adds nothing, and ends the typing.
    #expect(model.add([" "], at: group) == nil)
    // What is typed but not entered is saved too.
    model[group] = "E"
    model[.step] = "Close the lid"
    model[.group] = "Pieces"

    model.save()

    #expect(model.isSaved)
    let saved = try #require(try shelf.summaries.first { $0.name == "Piano" })
    #expect(
      try shelf.routine(saved.id)?.outline
        == ["Tune it", "Scales: C, D, E", "Close the lid", "Pieces: "]
    )
  }

  // MARK: Moving

  @Test(arguments: [
    // Within a group, into one from either side, and out of one at either end.
    Move(3, to: 2, ["Weather", "Clothes: Jacket, Socks", "Food: Rice", "Car"]),
    Move(0, to: 2, ["Clothes: Weather, Socks, Jacket", "Food: Rice", "Car"]),
    Move(8, to: 4, ["Weather", "Clothes: Socks, Jacket, Car", "Food: Rice"]),
    Move(2, to: 1, ["Weather", "Socks", "Clothes: Jacket", "Food: Rice", "Car"]),
    Move(6, to: 8, ["Weather", "Clothes: Socks, Jacket", "Food: ", "Rice", "Car"]),
    Move(3, to: 9, ["Weather", "Clothes: Socks", "Food: Rice", "Car", "Jacket"]),
    // A group, which goes past the whole of another wherever in it someone drops it.
    Move(1, to: 0, ["Clothes: Socks, Jacket", "Weather", "Food: Rice", "Car"]),
    Move(1, to: 6, ["Weather", "Food: Rice", "Clothes: Socks, Jacket", "Car"]),
    Move(5, to: 3, ["Weather", "Food: Rice", "Clothes: Socks, Jacket", "Car"]),
    Move(5, to: 9, ["Weather", "Clothes: Socks, Jacket", "Car", "Food: Rice"]),
    // Dropped where it was, and the end of a group, which stays.
    Move(4, to: 9, ["Weather", "Clothes: Socks, Jacket", "Food: Rice", "Car"]),
    Move(1, to: 3, ["Weather", "Clothes: Socks, Jacket", "Food: Rice", "Car"]),
    Move(1, to: 5, ["Weather", "Clothes: Socks, Jacket", "Food: Rice", "Car"]),
  ])
  func dropsARow(move: Move) throws {
    model.move([move.row], to: move.destination)
    #expect(outline == move.outline)
    // A run matches the steps that are still there by their IDs, and a task keeps its note.
    let kept = Dictionary(uniqueKeysWithValues: trip.steps.map { ($0.content.label, $0.id) })
    for step in model.steps {
      if let id = kept[step.content.label] { #expect(step.id == id) }
    }
    #expect(model.steps.flatMap(\.content.tasks).contains { $0.note == "For both nights" })
  }

  struct Move: Sendable {
    let row: Int
    let destination: Int
    let outline: [String]

    init(_ row: Int, to destination: Int, _ outline: [String]) {
      self.row = row
      self.destination = destination
      self.outline = outline
    }
  }

  // What VoiceOver's actions do, one row at a time.
  @Test func movesUpAndDownWithoutDragging() throws {
    let weather = try row("Weather").id
    #expect(!model.canMove(weather, .up))
    #expect(model.move(weather, .up) == nil)
    let down = [
      "into Clothes", "below Socks", "below Jacket", "out of Clothes", "into Food", "below Rice",
      "out of Food", "below Car",
    ]
    for result in down { #expect(model.move(weather, .down) == "Moved \(result)") }
    #expect(outline == ["Clothes: Socks, Jacket", "Food: Rice", "Car", "Weather"])
    #expect(!model.canMove(weather, .down))
    #expect(model.move(weather, .up) == "Moved above Car")
    #expect(model.move(weather, .up) == "Moved into Food")
    #expect(outline == ["Clothes: Socks, Jacket", "Food: Rice, Weather", "Car"])

    let clothes = try row("Clothes").id
    #expect(!model.canMove(clothes, .up))
    #expect(model.move(clothes, .down) == "Moved below Food")
    #expect(model.move(clothes, .down) == "Moved below Car")
    #expect(!model.canMove(clothes, .down))
    #expect(model.move(clothes, .up) == "Moved above Car")
    #expect(model.move(clothes, .up) == "Moved above Food")
    #expect(outline == ["Clothes: Socks, Jacket", "Food: Rice, Weather", "Car"])
  }

  // MARK: Changing and deleting

  @Test func changesATaskAndItsGroup() throws {
    var socks = try openTask("Socks")
    #expect(socks.group == model.groups[0].id)
    socks.name = "Wool socks"
    socks.note = "Two pairs\n"
    socks.group = model.groups[1].id
    model.change(socks)
    #expect(outline == ["Weather", "Clothes: Jacket", "Food: Rice, Wool socks", "Car"])
    #expect(model.steps[2].content.tasks[1].note == "Two pairs")

    // Out of its group, it goes right after it.
    socks.group = nil
    model.change(socks)
    #expect(outline == ["Weather", "Clothes: Jacket", "Food: Rice", "Wool socks", "Car"])

    // Without a name, it keeps the one it had as its screen opened.
    var car = try openTask("Car")
    for name in ["Ca", "C", " "] {
      car.name = name
      model.change(car)
    }
    model.open(try row("Clothes"))
    var clothes = try #require(model.openGroup)
    clothes.name = "Warm clothes"
    model.change(clothes)
    #expect(outline == ["Weather", "Warm clothes: Jacket", "Food: Rice", "Wool socks", "Car"])
  }

  @Test func deletesATaskOrAGroupWithOrWithoutItsTasks() throws {
    model.delete(try row("Socks").id)
    model.delete(try row("Car").id)
    #expect(outline == ["Weather", "Clothes: Jacket", "Food: Rice"])
    // What was typed for a group goes with it.
    model[.task(in: model.groups[1].id)] = "Coffee"
    model.delete(try row("Food").id)
    #expect(outline == ["Weather", "Clothes: Jacket"])
    model.ungroup(try row("Clothes").id)
    model.save()
    #expect(try shelf.routine(trip.id)?.outline == ["Weather", "Jacket"])
  }

  // MARK: Saving

  @Test func keepsNothingUntilItSaves() throws {
    #expect(!model.hasChanges)
    model[.step] = "Map"
    #expect(model.hasChanges)
    model[.step] = ""
    #expect(!model.hasChanges)
    model.delete(try row("Weather").id)
    #expect(model.hasChanges)
    #expect(try shelf.routine(trip.id) == trip)

    model.name = "  "
    #expect(!model.canSave)
    model.save()
    #expect(!model.isSaved)

    model.name = "Day Trip"
    try shelf.breakDatabase()
    model.save()
    #expect(!model.isSaved && model.problem?.contains("couldn't save") == true)
    #expect(lines.written == ["SaveRoutineFailure: GRDB.DatabaseError 8"])
    #expect(try shelf.routine(trip.id) == trip)
  }
}

extension [StepContent<RoutineTask>] {
  fileprivate var outline: [String] { Routine(name: "", steps: map { RoutineStep($0) }).outline }
}

extension StepContent<RoutineTask> {
  // A group's name, or a single task's.
  fileprivate var label: String { groupName ?? tasks.map(\.name).joined() }
}
