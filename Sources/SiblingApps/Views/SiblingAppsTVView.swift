#if os(tvOS)
import SwiftUI

/// The full screen of apps tuned for Apple TV's 10-foot UI and Siri Remote focus navigation.
struct SiblingAppsTVView: View {
  let viewModel: SiblingAppsViewModel
  var onDismiss: (() -> Void)?

  @Environment(\.locale) private var locale
  @Environment(\.scenePhase) private var scenePhase
  @FocusState private var focusedAppID: Int?

  private let columns = [
    GridItem(.flexible(), spacing: 36),
    GridItem(.flexible(), spacing: 36),
  ]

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
          Image(systemName: "xmark")
            .font(.body.weight(.semibold))
        }
        .accessibilityLabel(Text("moreApps.done", bundle: .module))
      }
    }
    .focusSection()
  }

  @ViewBuilder
  private func appSection(_ apps: [CatalogApp], title: Text, iconSize: CGFloat) -> some View {
    if !apps.isEmpty {
      VStack(alignment: .leading, spacing: 20) {
        title
          .font(.headline)
          .foregroundStyle(.secondary)
          .accessibilityAddTraits(.isHeader)

        LazyVGrid(columns: columns, spacing: 36) {
          ForEach(apps) { app in
            Button {
              Task { await viewModel.send(.appTapped(app)) }
            } label: {
              tvCardContent(app: app, iconSize: iconSize)
            }
            .buttonStyle(.card)
            .focused($focusedAppID, equals: app.id)
          }
        }
        .focusSection()
      }
    }
  }

  private func tvCardContent(app: CatalogApp, iconSize: CGFloat) -> some View {
    let action = viewModel.state.action(for: app)
    return HStack(spacing: 24) {
      AppIconView(app: app, size: iconSize, bundle: viewModel.configuration.iconBundle)

      VStack(alignment: .leading, spacing: 6) {
        Text(app.name.resolved(for: locale))
          .font(.headline)
          .foregroundStyle(.primary)
          .lineLimit(1)
        Text(app.subtitle.resolved(for: locale))
          .font(.callout)
          .foregroundStyle(.secondary)
          .lineLimit(2)
        if let badge = app.secondaryPlatformBadge(for: viewModel.state.devicePlatform) {
          HStack(spacing: 6) {
            Image(systemName: badge.systemImage)
            Text(badge.label)
          }
          .font(.footnote)
          .foregroundStyle(.secondary)
          .lineLimit(1)
        } else {
          Text(app.category.resolved(for: locale))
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
    .accessibilityElement(children: .combine)
  }
}
#endif
