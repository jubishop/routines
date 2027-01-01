// Copyright Justin Bishop, 2027

import OSLog

// The app's log on the device, which holds only its failures. Nothing else in the app logs, so no
// routine or task text can reach a log.
struct FailureLog: FailureReporter {
  private let write: @Sendable (String) -> Void

  init() {
    let logger = Logger(subsystem: "com.artisanalsoftware.Routines", category: "failures")
    self.init { line in logger.error("\(line, privacy: .public)") }
  }

  init(write: @escaping @Sendable (String) -> Void) {
    self.write = write
  }

  func report(_ failure: AppFailure, _ error: any Error) {
    write("\(failure.rawValue): \(AppFailure.detail(error))")
  }
}
