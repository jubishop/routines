// Copyright Justin Bishop, 2027

import Foundation
import GRDB
import Testing

@testable import RoutinesKit

@MainActor
struct LaunchModelTests {
  private let directory = TemporaryDirectory()
  private let lines = Lines()

  private func prepare(_ data: String, variant: AppConfiguration.Variant = .dev) throws {
    try TestLaunch(environment: ["ROUTINES_DATA": data], variant: variant)
      .prepareDatabase(in: directory.url)
  }

  private func launch() -> LaunchModel {
    let url = directory.url
    return LaunchModel(reporter: lines.log) { try AppDatabase(directory: url) }
  }

  @Test func opensOnceAnotherTryWorks() throws {
    try prepare("broken")

    let model = launch()

    guard case .failed(let problem) = model.state else {
      Issue.record("It opened a file that isn't a database")
      return
    }
    #expect(problem.detail == "GRDB.DatabaseError 26")
    #expect(lines.written == ["LaunchFailure: GRDB.DatabaseError 26"])

    try prepare("fresh")
    model.tryAgain()

    guard case .ready(let services) = model.state else {
      Issue.record("It didn't open a new database")
      return
    }
    #expect(try services.database.writer.read { db in try Int.fetchOne(db, sql: "SELECT 1") } == 1)
    #expect(lines.written.count == 1)
  }

  // A Release build never touches the person's data for a test.
  @Test func onlyDevHeedsATest() throws {
    try FileManager.default.createDirectory(at: directory.url, withIntermediateDirectories: true)
    let file = directory.url.appending(path: AppDatabase.fileName)
    try Data("kept".utf8).write(to: file)

    for data in ["fresh", "sample", "broken"] { try prepare(data, variant: .release) }
    #expect(try Data(contentsOf: file) == Data("kept".utf8))
    let still = ["ROUTINES_ANIMATIONS": "0"]
    #expect(TestLaunch(environment: still, variant: .release).animates)
    #expect(!TestLaunch(environment: still, variant: .dev).animates)

    try prepare("fresh")
    #expect(!FileManager.default.fileExists(atPath: file.path(percentEncoded: false)))
  }
}
