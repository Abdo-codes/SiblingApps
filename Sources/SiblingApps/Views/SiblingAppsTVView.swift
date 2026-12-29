#if os(tvOS)
import SwiftUI

/// The full screen of apps tuned for Apple TV's 10-foot UI and Siri Remote focus navigation.
struct SiblingAppsTVView: View {
  let viewModel: SiblingAppsViewModel
  var onDismiss: (() -> Void)?

  @Environment(\.scenePhase) private var scenePhase
  @FocusState private var focusedAppID: Int?

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 40) {
        header
        appSection(
          viewModel.state.deviceApps,
          title: SectionTitles.thisDevice(for: viewModel.state.devicePlatform),
          iconSize: 96
        )
        appSection(
          viewModel.state.otherDeviceApps,
          title: SectionTitles.otherDevices(viewModel.state.otherDeviceApps, excluding: viewModel.state.devicePlatform),
          iconSize: 84
        )
      }
      .padding(.horizontal, 88)
      .padding(.vertical, 60)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .ignoresSafeArea(edges: .horizontal)
    .background(Color(red: 0.06, green: 0.06, blue: 0.08).ignoresSafeArea())
    .environment(\.colorScheme, .dark)
    .preferredColorScheme(.dark)
    .fullScreenCover(item: qrAppBinding) { app in
      SiblingAppsQRCodeSheet(
        app: app,
        configuration: viewModel.configuration,
        onDismiss: {
          Task { await viewModel.send(.dismissQRCode) }
        }
      )
      .preferredColorScheme(.dark)
    }
    .task { await viewModel.send(.refresh) }
    .onChange(of: scenePhase) { _, phase in
      // A person can install an Apple TV app and return; refresh installed status.
      if phase == .active {
        Task { await viewModel.send(.refresh) }
      }
    }
    .onAppear {
      if focusedAppID == nil {
        focusedAppID = (viewModel.state.deviceApps.first ?? viewModel.state.otherDeviceApps.first)?.id
      }
      Task { await viewModel.send(.allAppsShown) }
    }
  }

  private var qrAppBinding: Binding<CatalogApp?> {
    Binding(
      get: { viewModel.state.presentedQRCodeApp },
      set: { newValue in
        if newValue == nil {
          Task { await viewModel.send(.dismissQRCode) }
        }
      }
    )
  }

  private var header: some View {
    HStack(alignment: .top, spacing: 24) {
      VStack(alignment: .leading, spacing: 10) {
        Text("moreApps.title", bundle: .module)
          .font(.largeTitle.bold())
          .foregroundStyle(.primary)
          .accessibilityAddTraits(.isHeader)
        Text("moreApps.subtitle \(viewModel.configuration.hostAppName)", bundle: .module)
          .font(.title3)
          .foregroundStyle(.secondary)
        Text("moreApps.section.footer", bundle: .module)
          .font(.callout)
          .foregroundStyle(.secondary)
      }

      Spacer()

      if let onDismiss {
        Button(action: onDismiss) {
          TVCloseButtonLabel()
        }
        .buttonStyle(SiblingAppsTVButtonStyle())
        .accessibilityLabel(Text("moreApps.done", bundle: .module))
      }
    }
    .focusSection()
  }

  @ViewBuilder
  private func appSection(_ apps: [CatalogApp], title: Text, iconSize: CGFloat) -> some View {
    if !apps.isEmpty {
      let rows = stride(from: 0, to: apps.count, by: 2).map { index in
        Array(apps[index..<min(index + 2, apps.count)])
      }
      VStack(alignment: .leading, spacing: 20) {
        title
          .font(.headline)
          .foregroundStyle(.secondary)
          .accessibilityAddTraits(.isHeader)

        VStack(spacing: 36) {
          ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
            HStack(spacing: 36) {
              ForEach(row) { app in
                Button {
                  Task { await viewModel.send(.appTapped(app)) }
                } label: {
                  TVAppCardLabel(
                    app: app,
                    action: viewModel.state.action(for: app),
                    devicePlatform: viewModel.state.devicePlatform,
                    iconBundle: viewModel.configuration.iconBundle,
                    iconSize: iconSize
                  )
                }
                .buttonStyle(SiblingAppsTVButtonStyle())
                .focused($focusedAppID, equals: app.id)
              }
              if row.count == 1 {
                Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
              }
            }
          }
        }
        .focusSection()
      }
    }
  }
}

private struct TVAppCardLabel: View {
  let app: CatalogApp
  let action: AppAction
  let devicePlatform: ApplePlatform
  let iconBundle: Bundle?
  let iconSize: CGFloat

  @Environment(\.isFocused) private var isFocused
  @Environment(\.locale) private var locale

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
    HStack(spacing: 24) {
      AppIconView(app: app, size: iconSize, bundle: iconBundle)

      VStack(alignment: .leading, spacing: 6) {
        Text(app.name.resolved(for: locale))
          .font(.headline)
          .foregroundStyle(.primary)
          .lineLimit(1)
        Text(app.subtitle.resolved(for: locale, catalogBundle: iconBundle))
          .font(.callout)
          .foregroundStyle(.secondary)
          .lineLimit(2)
        if let badge = app.secondaryPlatformBadge(for: devicePlatform) {
          HStack(spacing: 6) {
            Image(systemName: badge.systemImage)
            Text(badge.label)
          }
          .font(.footnote)
          .foregroundStyle(.secondary)
          .lineLimit(1)
        } else {
          Text(app.category.resolved(for: locale, catalogBundle: iconBundle))
            .font(.footnote)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      ActionButtonLabel(action: action, minWidth: 108)
    }
    .padding(28)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(shape.fill(Color.white.opacity(isFocused ? 0.18 : 0.08)))
    .overlay(
      shape.strokeBorder(
        Color.white.opacity(isFocused ? 0.45 : 0.10),
        lineWidth: isFocused ? 2 : 1
      )
    )
    .scaleEffect(isFocused ? 1.03 : 1.0)
    .shadow(
      color: .black.opacity(isFocused ? 0.45 : 0.15),
      radius: isFocused ? 18 : 6,
      y: isFocused ? 8 : 3
    )
    .animation(.easeInOut(duration: 0.15), value: isFocused)
    .accessibilityElement(children: .combine)
  }
}

private struct TVCloseButtonLabel: View {
  @Environment(\.isFocused) private var isFocused

  var body: some View {
    Image(systemName: "xmark.circle.fill")
      .font(.system(size: 38))
      .foregroundStyle(isFocused ? Color.primary : Color.secondary)
      .scaleEffect(isFocused ? 1.15 : 1.0)
      .animation(.easeInOut(duration: 0.15), value: isFocused)
  }
}
#endif
