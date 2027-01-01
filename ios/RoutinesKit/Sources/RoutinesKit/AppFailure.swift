// Copyright Justin Bishop, 2027

import Foundation

// What the app was doing when an error stopped it, as its log and its reports name it.
public enum AppFailure: String, Sendable {
  case launch = "LaunchFailure"

  // The error's domain and code. Its description could quote the routine or task it was about, as a
  // database error's can, so nothing logs or reports that.
  static func detail(_ error: any Error) -> String {
    let error = error as NSError
    return "\(error.domain) \(error.code)"
  }
}

public protocol FailureReporter: Sendable {
  func report(_ failure: AppFailure, _ error: any Error)
}
