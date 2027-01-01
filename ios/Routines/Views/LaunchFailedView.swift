// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// Says why the routines didn't open, with another try.
struct LaunchFailedView: View {
  let problem: LaunchModel.Problem
  let tryAgain: () -> Void

  var body: some View {
    MessageView(
      title: problem.title,
      systemImage: "exclamationmark.triangle",
      text: problem.explanation
    ) {
      VStack(spacing: 12) {
        Button("Try Again", action: tryAgain)
          .buttonStyle(.bordered)
          .controlSize(.large)
        Text(problem.detail)
          .font(.footnote)
          .foregroundStyle(.muted)
      }
    }
  }
}
