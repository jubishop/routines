// Copyright Justin Bishop, 2027

import Foundation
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
