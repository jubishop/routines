// Copyright Justin Bishop, 2027

import AppTelemetry
import Foundation
import Sentry

// What the app tells Sentry: crashes and hangs, which the SDK catches itself, and its own failures.
// Only a Release build on a device reports; Dev and the Simulator never start Sentry. Nothing it
// sends holds the text of a routine or task, or says who sent it.
public struct SentryReporter: FailureReporter {
  // The routines-ios project's DSN. It is public: every Release build contains it.
  private static let dsn =
    "https://6408eadb9337c5bd4ec9d5d9385719ec@o4508469263663104.ingest.us.sentry.io/4512703867846656"

  private let log: FailureLog
  private let isReporting: Bool

  // Starts Sentry for a build that reports. Call it once, early in launch. It needs the main actor,
  // since Sentry started on another thread loses what it catches before the main one is next free.
  @MainActor
  public static func start(_ configuration: AppConfiguration) -> SentryReporter {
    #if targetEnvironment(simulator)
    start(configuration, dsn: dsn, inSimulator: true)
    #else
    start(configuration, dsn: dsn, inSimulator: false)
    #endif
  }

  @MainActor
  static func start(
    _ configuration: AppConfiguration,
    dsn: String,
    inSimulator: Bool,
    log: FailureLog = FailureLog(),
    configure: @escaping @Sendable (Options) -> Void = { _ in }
  ) -> SentryReporter {
    let environment: TelemetryEnvironment =
      switch configuration.variant {
      case .release where !inSimulator: .release("production")
      case .release, .dev: .development
      }
    let telemetry = Telemetry.start(
      TelemetryConfiguration(
        dsn: dsn,
        bundleID: configuration.bundleID,
        version: configuration.version,
        build: String(configuration.build),
        gitCommit: configuration.gitCommit,
        environment: environment,
        crashText: .drop
      ),
      hooks: TelemetryHooks(
        processBreadcrumb: SentryPrivacy.scrub,
        configureOptions: configure
      )
    )
    return SentryReporter(log: log, isReporting: telemetry.isReporting)
  }

  // Logs the failure and sends it as an error event, which Sentry groups into one issue per
  // failure and error.
  public func report(_ failure: AppFailure, _ error: any Error) {
    log.report(failure, error)
    guard isReporting else { return }
    let detail = AppFailure.detail(error)
    let event = Event(level: .error)
    event.exceptions = [Exception(value: detail, type: failure.rawValue)]
    event.fingerprint = [failure.rawValue, detail]
    SentrySDK.capture(event: event)
  }
}
