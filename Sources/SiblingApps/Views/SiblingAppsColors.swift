import SwiftUI

/// Platform-aware surface colors that keep iOS/iPadOS system colors unchanged while supporting tvOS.
enum SiblingAppsColors {
  static var tertiaryFill: Color {
    #if os(tvOS)
    Color.white.opacity(0.14)
    #else
    Color(.tertiarySystemFill)
    #endif
  }

  static var groupedBackground: Color {
    #if os(tvOS)
    Color.clear
    #else
    Color(.systemGroupedBackground)
    #endif
  }

  static var cardBackground: Color {
    #if os(tvOS)
    Color.white.opacity(0.08)
    #else
    Color(.secondarySystemGroupedBackground)
    #endif
  }
}
