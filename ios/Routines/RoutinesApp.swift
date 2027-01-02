// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

@main
struct RoutinesApp: App {
  @State private var launch: LaunchModel

  init() {
    let configuration: AppConfiguration
    do {
      configuration = try AppConfiguration(infoDictionary: Bundle.main.infoDictionary ?? [:])
    } catch {
      fatalError("The build's Routines settings are invalid: \(error)")
    }
    // Sentry starts first, so it can catch a crash in the rest of launch.
    let reporter = SentryReporter.start(configuration)
    let test = TestLaunch(
      environment: ProcessInfo.processInfo.environment,
      variant: configuration.variant
    )
    if !test.animates { UIView.turnAnimationsOff() }
    let folder = URL.applicationSupportDirectory.appending(path: "Database")
    do {
      try test.prepareDatabase(in: folder)
    } catch {
      fatalError("A test's data couldn't be written: \(error)")
    }
    _launch = State(
      initialValue: LaunchModel(reporter: reporter) { try AppDatabase(directory: folder) }
    )
  }

  var body: some Scene {
    WindowGroup { RootView(launch: launch) }
  }
}
