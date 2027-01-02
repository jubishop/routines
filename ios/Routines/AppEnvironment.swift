// Copyright Justin Bishop, 2027

import SwiftUI

extension EnvironmentValues {
  // A time in the day it is, which RootView keeps up with, so what the list says about when a routine
  // was done never lags.
  @Entry var today = Date()
}
