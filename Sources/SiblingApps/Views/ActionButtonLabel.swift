import SwiftUI

/// The App Store style capsule: "Get", "Open", or "View". It uses the tint of the host app.
struct ActionButtonLabel: View {
  let action: AppAction
  var minWidth: CGFloat = 64

  var body: some View {
    title
      .font(buttonFont)
      .lineLimit(1)
      .padding(.horizontal, horizontalPadding)
      .frame(minWidth: minWidth, minHeight: minHeight)
      .foregroundStyle(action == .open ? AnyShapeStyle(.white) : AnyShapeStyle(.tint))
      .background {
        Capsule().fill(action == .open ? AnyShapeStyle(.tint) : AnyShapeStyle(SiblingAppsColors.tertiaryFill))
      }
      .fixedSize()
  }

  private var buttonFont: Font {
    #if os(tvOS)
    .callout.bold()
    #else
    .subheadline.bold()
    #endif
  }

  private var horizontalPadding: CGFloat {
    #if os(tvOS)
    18
    #else
    12
    #endif
  }

  private var minHeight: CGFloat {
    #if os(tvOS)
    42
    #else
    30
    #endif
  }

  private var title: Text {
    switch action {
    case .get: Text("moreApps.action.get", bundle: .module)
    case .open: Text("moreApps.action.open", bundle: .module)
    case .view: Text("moreApps.action.view", bundle: .module)
    }
  }
}
