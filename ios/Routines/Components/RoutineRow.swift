// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// A routine in the list: its picture, its name, and where it stands. VoiceOver reads it as one
// element, named for the routine.
struct RoutineRow: View {
  let routine: RoutineSummary
  @Environment(\.today) private var today
  @ScaledMetric(relativeTo: .body) private var side: CGFloat = 40

  var body: some View {
    let state = routine.stateText(on: today)
    HStack(spacing: 12) {
      Image(systemName: "checklist")
        .resizable()
        .scaledToFit()
        .foregroundStyle(.tint)
        .padding(6)
        // It grows with the text until it would crowd it.
        .frame(width: min(side, 72), height: min(side, 72))
      VStack(alignment: .leading, spacing: 2) {
        Text(routine.name)
          .foregroundStyle(Color.primary)
        Text(state)
          .font(.subheadline)
          .foregroundStyle(routine.isInProgress ? Color.accentColor : .muted)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(routine.name)
    .accessibilityValue(state)
  }
}
