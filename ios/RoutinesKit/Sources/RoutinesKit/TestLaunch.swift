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
    // `ROUTINES_DATA=sample`: made-up routines.
    case sample
    // `ROUTINES_DATA=broken`: a file that isn't a database, which can't be opened.
    case broken
  }

  private let data: StartingData
  // `ROUTINES_ANIMATIONS=0`: change UIKit's views without animating them.
  public let animates: Bool

  public init(environment: [String: String], variant: AppConfiguration.Variant) {
    data =
      switch (variant, environment["ROUTINES_DATA"]) {
      case (.dev, "fresh"): .fresh
      case (.dev, "sample"): .sample
      case (.dev, "broken"): .broken
      default: .kept
      }
    animates = variant != .dev || environment["ROUTINES_ANIMATIONS"] != "0"
  }

  // Puts the database to start from in `directory`, before the app opens it.
  public func prepareDatabase(in directory: URL) throws {
    guard data != .kept else { return }
    if FileManager.default.fileExists(atPath: directory.path(percentEncoded: false)) {
      try FileManager.default.removeItem(at: directory)
    }
    switch data {
    case .kept, .fresh: break
    case .sample: try SampleRoutines.write(to: directory)
    case .broken:
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      try Data("This is not a database.".utf8)
        .write(to: directory.appending(path: AppDatabase.fileName))
    }
  }
}
