// Copyright Justin Bishop, 2027

import Observation

// The app as it opens its database: ready, or stopped with a problem that its screen explains.
@MainActor
@Observable
public final class LaunchModel {
  public enum State {
    case ready(Services)
    case failed(Problem)
  }

  public struct Problem: Equatable, Sendable {
    public let title: String
    public let explanation: String
    // The error's domain and code, to tell the developer.
    public let detail: String
  }

  public private(set) var state: State
  private let reporter: any FailureReporter
  private let openDatabase: @MainActor () throws -> AppDatabase

  public init(
    reporter: any FailureReporter,
    openDatabase: @escaping @MainActor () throws -> AppDatabase
  ) {
    self.reporter = reporter
    self.openDatabase = openDatabase
    state = Self.open(openDatabase, reporter: reporter)
  }

  public func tryAgain() {
    state = Self.open(openDatabase, reporter: reporter)
  }

  private static func open(
    _ openDatabase: () throws -> AppDatabase,
    reporter: any FailureReporter
  ) -> State {
    do {
      return .ready(Services(database: try openDatabase(), reporter: reporter))
    } catch {
      reporter.report(.launch, error)
      return .failed(
        Problem(
          title: "Your Routines Couldn't Be Opened",
          explanation: "The app couldn't open the file that holds your routines. Try again, or "
            + "restart your iPhone.",
          detail: AppFailure.detail(error)
        )
      )
    }
  }
}
