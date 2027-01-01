// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// The app once it has launched: its routines, or why they didn't open.
struct RootView: View {
  let launch: LaunchModel

  var body: some View {
    switch launch.state {
    case .ready: RoutinesView()
    case .failed(let problem): LaunchFailedView(problem: problem) { launch.tryAgain() }
    }
  }
}
