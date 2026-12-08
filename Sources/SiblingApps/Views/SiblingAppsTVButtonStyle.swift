#if os(tvOS)
import SwiftUI

/// Suppresses tvOS default button platter chrome so cards and buttons render explicit focus styling.
struct SiblingAppsTVButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .opacity(configuration.isPressed ? 0.85 : 1.0)
      .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
  }
}
#endif
