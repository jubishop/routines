// Copyright Justin Bishop, 2027

import Foundation
import GRDB
import Sentry
import Testing

@testable import RoutinesKit

// What a Release build sends Sentry and writes to its log, read from the envelopes the real SDK
// makes. The app starts the global SDK, so these run one at a time.
@MainActor @Suite(.serialized)
struct SentryReporterTests {
  private let capture = SentryCapture()
  private let lines = Lines()
  // What someone's task might be, none of which may leave the app.
  private static let name = "Pack Grandma's medicine"
  private static let note = "Behind the \"good\" towels"

  private func start(
    _ variant: String = "release",
    inSimulator: Bool = false
  ) throws -> SentryReporter {
    let capture = capture
    return SentryReporter.start(
      try AppConfiguration(infoDictionary: [
        "RoutinesVariant": variant,
        "CFBundleIdentifier": "com.artisanalsoftware.Routines",
        "CFBundleShortVersionString": "0.1.0",
        "CFBundleVersion": "24",
        "GitCommit": "1d852446366909f8bd7bcbfa219127ff7a27a9d4",
      ]),
      dsn: capture.dsn,
      inSimulator: inSimulator,
      log: lines.log,
      configure: { capture.configure($0) }
    )
  }

  private static func exception(_ item: SentryCapture.Item) throws -> [String: Any] {
    let exceptions = try #require(try item.json()["exception"] as? [String: Any])
    return try #require((exceptions["values"] as? [[String: Any]])?.first)
  }

  private static func holdsTask(_ text: String) -> Bool {
    ["Grandma", "medicine", "good", "towels"].contains { text.contains($0) }
  }

  // An error from the database that quotes the task it was saving, as GRDB's do in Debug builds.
  private static func databaseError() throws -> any Error {
    var configuration = Configuration()
    configuration.publicStatementArguments = true
    let queue = try DatabaseQueue(configuration: configuration)
    do {
      try queue.write { db in
        try db.execute(sql: "CREATE TABLE task (name TEXT UNIQUE, note TEXT)")
        for _ in 1...2 {
          try db.execute(sql: "INSERT INTO task VALUES (?, ?)", arguments: [name, note])
        }
      }
    } catch {
      return error
    }
    throw CocoaError(.featureUnsupported)
  }

  @Test func reportsAndLogsAFailureWithoutTheTaskItWasAbout() async throws {
    defer { capture.close() }
    let reporter = try start()
    let error = try Self.databaseError()
    #expect(Self.holdsTask("\(error)"))

    reporter.report(.launch, error)

    let event = try #require(try await capture.items(ofType: "event").first)
    let exception = try Self.exception(event)
    #expect(exception["type"] as? String == "LaunchFailure")
    #expect(exception["value"] as? String == "GRDB.DatabaseError 2067")
    #expect(!Self.holdsTask(event.text))
    #expect(lines.written == ["LaunchFailure: GRDB.DatabaseError 2067"])
    let json = try event.json()
    #expect(json["fingerprint"] as? [String] == ["LaunchFailure", "GRDB.DatabaseError 2067"])
    #expect(json["user"] == nil)
    #expect(json["release"] as? String == "com.artisanalsoftware.Routines@0.1.0+24")
    #expect(json["environment"] as? String == "production")
    let tags = json["tags"] as? [String: String]
    #expect(tags?["git-commit-hash"] == "1d852446366909f8bd7bcbfa219127ff7a27a9d4")
  }

  // A crash as Sentry reports it at the next launch, whose reason holds what the exception said.
  // Sentry's breadcrumbs of screens and taps, which go with it, carry titles and labels.
  @Test func sendsACrashWithoutItsTextOrWhatWasOnScreen() async throws {
    defer { capture.close() }
    _ = try start()
    let screen = Breadcrumb(level: .info, category: "ui.lifecycle")
    screen.setData(value: "UIHostingController", key: "screen")
    screen.setData(value: Self.name, key: "title")
    SentrySDK.addBreadcrumb(screen)
    let tap = Breadcrumb(level: .info, category: "touch")
    tap.setData(value: "<UIButton: \(Self.name)>", key: "view")
    SentrySDK.addBreadcrumb(tap)
    let exception = Exception(value: "\(Self.name) > \(Self.note)", type: "NSRangeException")
    exception.mechanism = Mechanism(type: "nsexception")
    let event = Event(level: .fatal)
    event.exceptions = [exception]

    SentrySDK.capture(event: event)

    let sent = try #require(try await capture.items(ofType: "event").first)
    #expect(try Self.exception(sent)["type"] as? String == "NSRangeException")
    #expect(sent.text.contains("UIHostingController"))
    #expect(!Self.holdsTask(sent.text))
  }

  @Test(arguments: [("dev", false), ("dev", true), ("release", true)])
  func devAndSimulatorBuildsOnlyLog(variant: String, inSimulator: Bool) throws {
    defer { capture.close() }
    let reporter = try start(variant, inSimulator: inSimulator)

    reporter.report(.launch, CocoaError(.fileWriteOutOfSpace))

    #expect(lines.written == ["LaunchFailure: NSCocoaErrorDomain 640"])
    #expect(!SentrySDK.isEnabled)
    #expect(try capture.sent().isEmpty)
  }
}
