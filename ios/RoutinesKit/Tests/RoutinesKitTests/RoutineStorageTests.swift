// Copyright Justin Bishop, 2027

import Foundation
import Testing

@testable import RoutinesKit

struct RoutineStorageTests {
  private let shelf: Shelf
  private var database: AppDatabase { shelf.database }

  init() throws {
    shelf = try Shelf()
  }

  @Test func keepsStepsGroupsAndNotesInOrder() throws {
    let trip = Routine(
      name: "Camping Trip",
      steps: [
        .task("Check the weather", note: "For both nights"),
        .group("Clothes", "Socks", "Jacket", "Hat"),
        .group("Food"),
        .task("Load the car"),
      ]
    )
    let other = Routine(name: "Piano", steps: [.task("Scales")])

    try database.save(trip)
    try database.save(other)

    #expect(try shelf.routine(trip.id) == trip)
    #expect(try shelf.routine(other.id) == other)
  }

  @Test func savesEveryKindOfEdit() throws {
    var trip = Routine(
      name: "Camping Trip",
      steps: [
        .task("Check the weather"), .group("Clothes", "Socks", "Jacket"), .task("Load the car"),
      ]
    )
    try database.save(trip)

    trip.name = "Winter Trip"
    // The first task moves into the group, a task of the group becomes a step, and the last goes.
    let weather = try #require(trip.steps.removeFirst().content.tasks.first)
    trip.steps.removeLast()
    var clothes = trip.steps[0].content.tasks
    let socks = clothes.removeFirst()
    clothes[0].note = "The warm one"
    trip.steps[0].content = .group(name: "Get Ready", tasks: clothes + [weather])
    trip.steps.insert(RoutineStep(.task(socks)), at: 0)
    try database.save(trip)

    #expect(try shelf.routine(trip.id) == trip)
  }
}
