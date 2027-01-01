// Copyright Justin Bishop, 2027

import Foundation
import GRDB

// The person's routines and runs, in a local database, which has no tables yet.
public struct AppDatabase: Sendable {
  static let fileName = "db.sqlite"

  let writer: any DatabaseWriter

  // Opens the database in `directory`, creating both as needed.
  public init(directory: URL) throws {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let file = directory.appending(path: Self.fileName)
    writer = try DatabaseQueue(path: file.path(percentEncoded: false))
  }
}
