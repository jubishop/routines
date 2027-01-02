// Copyright Justin Bishop, 2027

import Foundation
import GRDB
import Observation

// The list of routines, and what a person can do from it.
@MainActor
@Observable
public final class RoutinesModel {
  public enum Contents: Equatable, Sendable {
    case loading
    case noRoutines
    case routines([RoutineSummary])
  }

  public private(set) var contents = Contents.loading
  // The editor of a routine, new or not, while it shows.
  public var editor: RoutineEditorModel?
  // What went wrong with the last change, for an alert.
  public var problem: String?
  @ObservationIgnored private var observation: AnyDatabaseCancellable?
  private let services: Services

  public init(services: Services) {
    self.services = services
  }

  // Follows the database from now on.
  public func start() {
    guard observation == nil else { return }
    observation = services.database.observe(
      AppDatabase.routineSummaries,
      onError: { [weak self] error in self?.fail(.observeRoutines, error) },
      onChange: { [weak self] routines in
        self?.contents = routines.isEmpty ? .noRoutines : .routines(routines)
      }
    )
  }

  public func add() {
    editor = RoutineEditorModel(services: services)
  }

  public func edit(_ id: Routine.ID) {
    do {
      guard let routine = try services.database.routine(id) else { return }
      editor = RoutineEditorModel(editing: routine, services: services)
    } catch {
      fail(.loadRoutine, error)
    }
  }

  // Deletes a routine with its history.
  public func delete(_ id: Routine.ID) {
    do {
      try services.database.delete(routine: id)
    } catch {
      fail(.deleteRoutine, error)
    }
  }

  private func fail(_ action: AppFailure, _ error: any Error) {
    services.reporter.report(action, error)
    problem = action.explanation
  }
}
