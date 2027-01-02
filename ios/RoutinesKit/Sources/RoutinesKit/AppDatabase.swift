// Copyright Justin Bishop, 2027

import Foundation
import GRDB

// The person's routines and runs, in a local database. Its schema changes only through `migrator`.
public struct AppDatabase: Sendable {
  enum Failure: Error {
    case routineGone
    case runGone
    // The routine already has a run that isn't cleared.
    case runInProgress
    // A cleared run is history, and never changes.
    case runCleared
    // The task isn't in the run's current step.
    case taskLocked
    // The run takes no new task there.
    case placeLocked
    // A stored step that isn't a group has other than one task.
    case malformedStep
  }

  static let fileName = "db.sqlite"

  let writer: any DatabaseWriter

  // Opens the database in `directory`, creating both as needed, and brings its schema up to date.
  public init(directory: URL) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let file = directory.appending(path: Self.fileName)
    let queue = try DatabaseQueue(path: file.path(percentEncoded: false))
    try Self.migrator.migrate(queue)
    writer = queue
  }

  // Tells `onChange` what `fetch` reads: at once, before this returns, and again after each change to
  // it, until the result goes.
  @MainActor
  func observe<Value: Sendable & Equatable>(
    _ fetch: @escaping @Sendable (Database) throws -> Value,
    onError: @escaping @MainActor (any Error) -> Void,
    onChange: @escaping @MainActor (Value) -> Void
  ) -> AnyDatabaseCancellable {
    ValueObservation.tracking(fetch).removeDuplicates()
      .start(in: writer, scheduling: .immediate, onError: onError, onChange: onChange)
  }
}
