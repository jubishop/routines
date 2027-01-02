// Copyright Justin Bishop, 2027

// What the app's screens work with.
public struct Services: Sendable {
  public let database: AppDatabase
  public let reporter: any FailureReporter

  public init(database: AppDatabase, reporter: any FailureReporter) {
    self.database = database
    self.reporter = reporter
  }
}
