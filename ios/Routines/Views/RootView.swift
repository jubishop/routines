// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// The app once it has launched: its routines, or why they didn't open.
struct RootView: View {
  let launch: LaunchModel
  @Environment(\.scenePhase) private var scenePhase
  @State private var today = Date()

  var body: some View {
    Group {
      switch launch.state {
      case .ready(let services): RoutinesView(services: services)
      case .failed(let problem): LaunchFailedView(problem: problem) { launch.tryAgain() }
      }
    }
    .environment(\.today, today)
    .onChange(of: scenePhase) { today = Date() }
    .task {
      // Midnight, and a change of the clock or time zone.
      let changes = NotificationCenter.default
        .notifications(named: UIApplication.significantTimeChangeNotification).map { _ in }
      for await _ in changes { today = Date() }
    }
  }
}
