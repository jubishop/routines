// Copyright Justin Bishop, 2027

import SwiftUI

// The list of routines, which can't hold any yet.
struct RoutinesView: View {
  var body: some View {
    NavigationStack {
      MessageView(
        title: "No Routines Yet",
        systemImage: "checklist",
        text: "A routine is something you do again and again, such as packing for a trip."
      )
      .navigationTitle("Routines")
    }
  }
}
