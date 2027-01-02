// Copyright Justin Bishop, 2027

import RoutinesKit
import SwiftUI

// The buttons above the list of routines.
struct RoutinesToolbar: ToolbarContent {
  let model: RoutinesModel

  var body: some ToolbarContent {
    ToolbarItem(placement: .topBarTrailing) {
      Button("New Routine", systemImage: "plus") { model.add() }
    }
  }
}
