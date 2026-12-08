import UIKit

/// Finds installed apps, opens them, and shows App Store pages.
public struct AppLauncherClient: Sendable {
  /// Returns true if an installed app handles `url`.
  /// The host app must list the URL scheme in `LSApplicationQueriesSchemes`.
  public var canOpen: @MainActor @Sendable (URL) -> Bool
  public var open: @MainActor @Sendable (URL) async -> Void
  /// Shows the App Store page of the app with this App Store ID.
  public var showProductPage: @MainActor @Sendable (_ appID: Int, _ campaignToken: String, _ providerToken: String?) async -> Void

  public init(
    canOpen: @escaping @MainActor @Sendable (URL) -> Bool,
    open: @escaping @MainActor @Sendable (URL) async -> Void,
    showProductPage: @escaping @MainActor @Sendable (_ appID: Int, _ campaignToken: String, _ providerToken: String?) async -> Void
  ) {
    self.canOpen = canOpen
    self.open = open
    self.showProductPage = showProductPage
  }
}

extension AppLauncherClient {
  public static let live = AppLauncherClient(
    canOpen: { UIApplication.shared.canOpenURL($0) },
    open: { _ = await UIApplication.shared.open($0) },
    showProductPage: { appID, campaignToken, providerToken in
      #if os(tvOS)
      let url = Self.tvAppStoreURL(
        appID: appID,
        campaignToken: campaignToken,
        providerToken: providerToken
      )
      _ = await UIApplication.shared.open(url)
      #else
      await StoreProductPresenter.shared.present(
        appID: appID,
        campaignToken: campaignToken,
        providerToken: providerToken
      )
      #endif
    }
  )

  /// For tests and previews: no apps are installed, and taps do nothing.
  public static let preview = AppLauncherClient(
    canOpen: { _ in false },
    open: { _ in },
    showProductPage: { _, _, _ in }
  )

  static func tvAppStoreURL(appID: Int, campaignToken: String, providerToken: String?) -> URL {
    appStoreURL(
      scheme: "com.apple.TVAppStore",
      host: "itunes.apple.com",
      appID: appID,
      campaignToken: campaignToken,
      providerToken: providerToken
    )
  }

  static func webAppStoreURL(appID: Int, campaignToken: String, providerToken: String?) -> URL {
    appStoreURL(
      scheme: "https",
      host: "apps.apple.com",
      appID: appID,
      campaignToken: campaignToken,
      providerToken: providerToken
    )
  }

  private static func appStoreURL(
    scheme: String,
    host: String,
    appID: Int,
    campaignToken: String,
    providerToken: String?
  ) -> URL {
    var components = URLComponents()
    components.scheme = scheme
    components.host = host
    components.path = "/app/id\(appID)"
    var queryItems = [URLQueryItem(name: "mt", value: "8")]
    if !campaignToken.isEmpty {
      queryItems.append(URLQueryItem(name: "ct", value: campaignToken))
    }
    if let providerToken, !providerToken.isEmpty {
      queryItems.append(URLQueryItem(name: "pt", value: providerToken))
    }
    components.queryItems = queryItems
    return components.url!
  }
}
