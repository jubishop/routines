// Copyright Justin Bishop, 2027

import SwiftUI

// Text colors that keep a 4.5:1 contrast at small sizes in light and dark mode, which the system's
// secondary label falls short of. They match Pantry Dates'.
extension ShapeStyle where Self == Color {
  // De-emphasized text, such as an error's code.
  static var muted: Color { Color(uiColor: .label).opacity(0.7) }
}
