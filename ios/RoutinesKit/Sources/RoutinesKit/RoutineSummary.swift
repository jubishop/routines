// Copyright Justin Bishop, 2027

import Foundation
import GRDB

// How many of a run's tasks are done or skipped.
public struct RunProgress: Hashable, Sendable {
  public let done: Int
  public let skipped: Int
  // Every task, open ones included.
  public let total: Int

  // Such as "3 of 14 done, 1 skipped".
  public var text: String {
    let text = "\(done) of \(total) done"
    return skipped == 0 ? text : "\(text), \(skipped) skipped"
  }
}

// A routine as the list of them shows it.
public struct RoutineSummary: Identifiable, Hashable, Sendable {
  public enum State: Hashable, Sendable {
    case inProgress(RunProgress)
    // Its run is finished, and not cleared yet.
    case finished
    // When the last run that was finished and then cleared was finished.
    case lastDone(Date)
    case neverDone
  }

  public let id: Routine.ID
  public let name: String
  public let state: State

  public var isInProgress: Bool {
    if case .inProgress = state { true } else { false }
  }

  // Such as "Last done 5 weeks ago".
  public func stateText(on today: Date, calendar: Calendar = .current) -> String {
    switch state {
    case .inProgress(let progress): "In progress, \(progress.text)"
    case .finished: "Finished"
    case .lastDone(let day): "Last done \(Self.age(of: day, on: today, calendar: calendar))"
    case .neverDone: "Never done"
    }
  }

  // How long ago a day was, in the largest unit that it is at least two of.
  private static func age(of day: Date, on today: Date, calendar: Calendar) -> String {
    let (day, today) = (calendar.startOfDay(for: day), calendar.startOfDay(for: today))
    func count(_ unit: Calendar.Component) -> Int {
      calendar.dateComponents([unit], from: day, to: today).value(for: unit) ?? 0
    }
    let days = count(.day)
    // The phone's clock can have been ahead when the routine was done.
    if days <= 0 { return "today" }
    if days == 1 { return "yesterday" }
    if count(.year) >= 2 { return "\(count(.year)) years ago" }
    if count(.month) >= 2 { return "\(count(.month)) months ago" }
    return days >= 14 ? "\(days / 7) weeks ago" : "\(days) days ago"
  }
}

private struct SummaryRow: Decodable, FetchableRecord {
  let id: UUID
  let name: String
  let hasRun: Bool
  let finishedAt: Date?
  let done: Int
  let skipped: Int
  let total: Int
  let lastFinishedAt: Date?

  var state: RoutineSummary.State {
    if hasRun && finishedAt != nil { return .finished }
    if hasRun { return .inProgress(RunProgress(done: done, skipped: skipped, total: total)) }
    return if let lastFinishedAt { .lastDone(lastFinishedAt) } else { .neverDone }
  }
}

extension AppDatabase {
  // Every routine, those in progress first, and each part by name.
  @Sendable static func routineSummaries(in db: Database) throws -> [RoutineSummary] {
    let rows = try SQLRequest<SummaryRow>(
      literal: """
        SELECT routine.id, routine.name, run.id IS NOT NULL AS hasRun, run.finishedAt,
          COUNT(CASE runTask.state WHEN 'done' THEN 1 END) AS done,
          COUNT(CASE runTask.state WHEN 'skipped' THEN 1 END) AS skipped,
          COUNT(runTask.id) AS total,
          (
            SELECT MAX(past.finishedAt) FROM run AS past
            WHERE past.routineId = routine.id AND past.clearedAt IS NOT NULL
          ) AS lastFinishedAt
        FROM routine
        LEFT JOIN run ON run.routineId = routine.id AND run.clearedAt IS NULL
        LEFT JOIN runStep ON runStep.runId = run.id
        LEFT JOIN runTask ON runTask.runStepId = runStep.id
        GROUP BY routine.id
        """
    )
    .fetchAll(db)
    return rows.map { RoutineSummary(id: $0.id, name: $0.name, state: $0.state) }
      .sorted { one, two in
        if one.isInProgress != two.isInProgress { return one.isInProgress }
        let order = one.name.localizedStandardCompare(two.name)
        // Routines can share a name.
        if order == .orderedSame { return one.id.uuidString < two.id.uuidString }
        return order == .orderedAscending
      }
  }
}
