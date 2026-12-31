import Foundation
import Observation
import OSLog

/// Holds the catalog for one host app.
///
/// A view reads `state` and calls `send(_:)` with an `Input`. The view model gives each `Output` to `configuration.onEvent`.
@MainActor
@Observable
public final class SiblingAppsViewModel {
  /// What the view model tells the host app. The host app gets it in `SiblingAppsConfiguration.onEvent`.
  public typealias Output = SiblingAppsEvent

  public let configuration: SiblingAppsConfiguration
  public private(set) var state: State
  private let bundledRetirements: Set<Int>
  /// The start time of the last download that did not fail.
  @ObservationIgnored private var lastDownload: ContinuousClock.Instant?

  public init(configuration: SiblingAppsConfiguration, devicePlatform: ApplePlatform = .current) {
    self.configuration = configuration
    state = State(devicePlatform: devicePlatform, featuredCount: configuration.featuredCount)
    let bundled = configuration.catalog.load()
    bundledRetirements = bundled.retiredAppIDs ?? []
    // Use the cache only when a remote catalog is set. Else an old download can hide newer bundled apps.
    let cached = configuration.remoteCatalogURL == nil ? nil : configuration.catalogClient.cached()
    let available = cached?.excludingRetiredApps(including: bundledRetirements)
    if let available, available.isUsableDownload {
      apply(available)
    } else {
      apply(bundled.excludingRetiredApps(including: bundledRetirements))
    }
  }

  public func send(_ input: Input) async {
    switch input {
    case .refresh:
      await refresh()
    case let .appTapped(app):
      // A refresh may have replaced the row before its tap reached the model.
      guard let current = state.apps.first(where: { $0.id == app.id }) else { return }
      await perform(current)
    case .dismissQRCode:
      state.presentedQRCodeApp = nil
    case .allAppsShown:
      configuration.onEvent(.allAppsViewed)
    }
  }

  /// Downloads the remote catalog, if one is set, and checks again which apps are installed.
  private func refresh() async {
    // Do this first. It does not use the network, and the download can be slow.
    refreshInstalledApps()
    guard let url = configuration.remoteCatalogURL, isDownloadDue else { return }
    // Set the time before the download starts, so that a second refresh does not start a second download.
    lastDownload = .now
    do {
      let download = try await configuration.catalogClient.fetch(url)
      let catalog = download.excludingRetiredApps(including: bundledRetirements)
      guard catalog.isUsableDownload else {
        // Keep the current catalog and the cache. A bad file on the server must not hide the apps.
        Logger(subsystem: "SiblingApps", category: "catalog")
          .error("The remote catalog has no apps or has a schema version that is too new. The package ignores it.")
        return
      }
      configuration.catalogClient.save(catalog)
      apply(catalog)
    } catch {
      // Keep the current catalog. The next refresh tries again.
      lastDownload = nil
    }
  }

  private var isDownloadDue: Bool {
    guard let lastDownload else { return true }
    return ContinuousClock.now - lastDownload >= configuration.remoteCatalogRefreshInterval
  }

  private func perform(_ app: CatalogApp) async {
    let action = state.action(for: app)
    configuration.onEvent(.appTapped(appID: app.id, action: action))
    if action == .open, let url = app.launchURL {
      await configuration.appLauncher.open(url)
    } else if action == .view && state.devicePlatform == .appleTV {
      // Apple TV has no browser and TV App Store cannot open iPhone/iPad/Mac pages.
      state.presentedQRCodeApp = app
    } else {
      await configuration.appLauncher.showProductPage(app.id, configuration.campaignToken, configuration.providerToken)
    }
  }

  private func apply(_ catalog: Catalog) {
    state.apps = ordered(catalog.apps)
    if let presented = state.presentedQRCodeApp {
      state.presentedQRCodeApp = state.apps.first { $0.id == presented.id }
    }
    refreshInstalledApps()
  }

  private func ordered(_ apps: [CatalogApp]) -> [CatalogApp] {
    let filtered = apps.filter { $0.bundleID != configuration.hostBundleID }
    guard !configuration.prioritizedBundleIDs.isEmpty else { return filtered }

    var priorityRank: [String: Int] = [:]
    priorityRank.reserveCapacity(configuration.prioritizedBundleIDs.count)
    for bundleID in configuration.prioritizedBundleIDs where priorityRank[bundleID] == nil {
      priorityRank[bundleID] = priorityRank.count
    }

    let unprioritizedRank = priorityRank.count
    return filtered.enumerated()
      .sorted { lhs, rhs in
        let lhsRank = priorityRank[lhs.element.bundleID] ?? unprioritizedRank
        let rhsRank = priorityRank[rhs.element.bundleID] ?? unprioritizedRank
        if lhsRank != rhsRank {
          return lhsRank < rhsRank
        }
        return lhs.offset < rhs.offset
      }
      .map(\.element)
  }

  private func refreshInstalledApps() {
    state.installedAppIDs = Set(
      state.apps.compactMap { app in
        guard let url = app.launchURL, configuration.appLauncher.canOpen(url) else { return nil }
        return app.id
      }
    )
  }
}
