// Copyright Justin Bishop, 2027

import Foundation

// What the app was doing when an error stopped it, as its log and its reports name it.
public enum AppFailure: String, Sendable {
  case launch = "LaunchFailure"
  case observeRoutines = "ObserveRoutinesFailure"
  case loadRoutine = "LoadRoutineFailure"
  case saveRoutine = "SaveRoutineFailure"
  case deleteRoutine = "DeleteRoutineFailure"

  // The error's domain and code. Its description could quote the routine or task it was about, as a
  // database error's can, so nothing logs or reports that.
  static func detail(_ error: any Error) -> String {
    let error = error as NSError
    return "\(error.domain) \(error.code)"
  }

  // What an alert says, which leaves out the error's own words, written for developers.
  var explanation: String {
    switch self {
    case .launch, .observeRoutines, .loadRoutine:
      "Routines couldn't read your routines. Close the app and open it again."
    case .saveRoutine, .deleteRoutine:
      "Routines couldn't save that change. Check that there is free space, then try again."
    }
  }
}

public protocol FailureReporter: Sendable {
  func report(_ failure: AppFailure, _ error: any Error)
}
