// Copyright Justin Bishop, 2027

import Foundation

// What a UI test asks of Routines Dev at launch, through its environment. Release builds ignore it.
public struct TestLaunch: Sendable {
  // The database to start from.
  private enum StartingData {
    // The one from the last launch.
    case kept
    // `ROUTINES_DATA=fresh`: none, as on first launch.
    case fresh
    // `ROUTINES_DATA=broken`: a file that isn't a database, which can't be opened.
    case broken
  }

  private let data: StartingData

  public init(environment: [String: String], variant: AppConfiguration.Variant) {
    data =
      switch (variant, environment["ROUTINES_DATA"]) {
      case (.dev, "fresh"): .fresh
      case (.dev, "broken"): .broken
      default: .kept
      }
  }

  // Puts the database to start from in `directory`, before the app opens it.
  public func prepareDatabase(in directory: URL) throws {
    guard data != .kept else { return }
    if FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)) {
      try FileManager.default.removeItem(at: directory)
    }
    guard data == .broken else { return }
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    try Data("This is not a database.".utf8)
      .write(to: directory.appending(path: AppDatabase.fileName))
  }
}
