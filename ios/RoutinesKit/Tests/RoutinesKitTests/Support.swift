// Copyright Justin Bishop, 2027

import Foundation
import GRDB
import Synchronization
import Testing

@testable import RoutinesKit

// A folder for one test, which goes when the test ends.
final class TemporaryDirectory {
  let url = URL.temporaryDirectory.appending(path: "RoutinesKitTests-\(UUID().uuidString)")

  deinit {
    guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return }
    do {
      try FileManager.default.removeItem(at: url)
    } catch {
      Issue.record(error, "Could not remove \(url)")
    }
  }
}

// The lines a `FailureLog` writes.
final class Lines: Sendable {
  private let lines = Mutex<[String]>([])

  var written: [String] { lines.withLock { $0 } }

  var log: FailureLog { FailureLog { line in self.lines.withLock { $0.append(line) } } }
}

// A time in a made-up day, this many minutes in.
func minute(_ minutes: Int) -> Date {
  Date(timeIntervalSince1970: Double(1_800_000_000 + minutes * 60))
}

// A database for one test, whose folder goes when the test ends, and its tasks and groups by name.
final class Shelf {
  enum Place {
    case group(String)
    case step(Int)
  }

  private let directory = TemporaryDirectory()
  private(set) var database: AppDatabase

  init() throws {
    database = try AppDatabase(directory: directory.url)
  }

  // Closes the database and opens it again, as the app's next launch does.
  func relaunch() throws {
    try database.writer.close()
    database = try AppDatabase(directory: directory.url)
  }

  // Makes every later change to the database fail.
  func breakDatabase() throws {
    try database.writer.write { db in try db.execute(sql: "PRAGMA query_only = 1") }
  }

  func routine(_ id: Routine.ID) throws -> Routine? { try database.routine(id) }

  var summaries: [RoutineSummary] {
    get throws { try database.writer.read(AppDatabase.routineSummaries) }
  }

  func run(_ id: Run.ID) throws -> Run {
    try #require(try database.writer.read { db in try AppDatabase.run(id, in: db) })
  }

  func currentRun(of routine: Routine.ID) throws -> Run? {
    try database.writer.read { db in try AppDatabase.currentRun(of: routine, in: db) }
  }

  func count(_ table: String) throws -> Int {
    try database.writer.read { db in try Table(table).fetchCount(db) }
  }

  func mark(
    _ task: String,
    _ state: RunTask.State,
    in run: Run.ID,
    at now: Date = Date()
  ) throws {
    let task = try #require(try self.run(run).task(task))
    try database.mark(task, state, in: run, at: now)
  }

  func add(
    _ name: String,
    at place: Place,
    of run: Run.ID,
    for purpose: RunTask.Purpose,
    note: String = ""
  ) throws {
    let runPlace: Run.Place =
      switch place {
      case .group(let name):
        .group(try #require(try self.run(run).steps.first { $0.content.groupName == name }).id)
      case .step(let index): .step(index)
      }
    try database.add(RoutineTask(name: name, note: note), at: runPlace, of: run, for: purpose)
  }
}

extension RoutineStep {
  static func task(_ name: String, note: String = "") -> RoutineStep {
    RoutineStep(.task(RoutineTask(name: name, note: note)))
  }

  static func group(_ name: String, _ tasks: String...) -> RoutineStep {
    RoutineStep(.group(name: name, tasks: tasks.map { RoutineTask(name: $0) }))
  }
}

// One line for each step, such as "Car" or "Clothes: Socks, Jacket".
extension Routine {
  var outline: [String] { steps.map { $0.content.outline(\.name) } }
}

// The same, with the tasks that aren't open marked, such as "Car done".
extension Run {
  var outline: [String] {
    steps.map { step in
      step.content.outline { $0.state == .open ? $0.name : "\($0.name) \($0.state)" }
    }
  }

  func task(_ name: String) -> RunTask.ID? {
    steps.flatMap(\.content.tasks).first { $0.name == name }?.id
  }
}

extension StepContent {
  fileprivate func outline(_ text: (Item) -> String) -> String {
    let tasks = tasks.map(text).joined(separator: ", ")
    guard let groupName else { return tasks }
    return "\(groupName): \(tasks)"
  }
}
