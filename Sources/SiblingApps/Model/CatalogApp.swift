import Foundation

/// One app in the catalog.
public struct CatalogApp: Sendable, Hashable, Identifiable, Codable {
  /// The App Store ID, for example `6821673461`.
  public var id: Int
  public var bundleID: String
  public var name: LocalizedText
  /// A bundled rename applies only when a cached or downloaded translation still has this exact value.
  public var previousName: LocalizedText?
  public var subtitle: LocalizedText
  public var category: LocalizedText
  public var platforms: [ApplePlatform]
  /// A remote icon. The package uses it only when no icon is bundled for this app.
  public var iconURL: URL?
  /// A URL scheme that the app registers. The host uses it to find out if the app is installed.
  public var urlScheme: String?

  public init(
    id: Int,
    bundleID: String,
    name: LocalizedText,
    subtitle: LocalizedText,
    category: LocalizedText,
    platforms: [ApplePlatform],
    iconURL: URL? = nil,
    urlScheme: String? = nil
  ) {
    self.id = id
    self.bundleID = bundleID
    self.name = name
    self.subtitle = subtitle
    self.category = category
    self.platforms = platforms
    self.iconURL = iconURL
    self.urlScheme = urlScheme
  }

  /// Returns true if a person can install the app on `platform`. iPad also runs iPhone apps.
  public func runs(on platform: ApplePlatform) -> Bool {
    switch platform {
    case .iPad: platforms.contains(.iPad) || platforms.contains(.iPhone)
    default: platforms.contains(platform)
    }
  }

  /// The URL that opens the installed app, if the app has a URL scheme.
  var launchURL: URL? {
    urlScheme.flatMap { URL(string: "\($0)://") }
  }

  /// Platform icon and label when this app does not run on `devicePlatform`.
  func secondaryPlatformBadge(for devicePlatform: ApplePlatform) -> (systemImage: String, label: String)? {
    guard !runs(on: devicePlatform) else { return nil }
    if devicePlatform == .appleTV {
      if platforms.contains(.iPhone) && platforms.contains(.iPad) {
        return (ApplePlatform.iPhone.systemImage, "iPhone & iPad")
      }
      if let other = platforms.first(where: { $0 != .appleTV }) {
        return (other.systemImage, other.displayName)
      }
      return nil
    }
    guard let other = platforms.first(where: { $0 != .iPhone && $0 != .iPad }) else {
      return nil
    }
    return (other.systemImage, other.displayName)
  }

  private enum CodingKeys: String, CodingKey {
    case id, bundleID, name, previousName, subtitle, category, platforms, iconURL, urlScheme
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    id = try container.decode(Int.self, forKey: .id)
    bundleID = try container.decode(String.self, forKey: .bundleID)
    name = try container.decode(LocalizedText.self, forKey: .name)
    previousName = try? container.decode(LocalizedText.self, forKey: .previousName)
    subtitle = try container.decode(LocalizedText.self, forKey: .subtitle)
    category = try container.decode(LocalizedText.self, forKey: .category)
    // Ignore platform names that this version of the package does not know.
    platforms = try container.decode([String].self, forKey: .platforms)
      .compactMap(ApplePlatform.init(rawValue:))
    iconURL = try container.decodeIfPresent(URL.self, forKey: .iconURL)
    urlScheme = try container.decodeIfPresent(String.self, forKey: .urlScheme)
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encode(bundleID, forKey: .bundleID)
    try container.encode(name, forKey: .name)
    try container.encodeIfPresent(previousName, forKey: .previousName)
    try container.encode(subtitle, forKey: .subtitle)
    try container.encode(category, forKey: .category)
    try container.encode(platforms.map(\.rawValue), forKey: .platforms)
    try container.encodeIfPresent(iconURL, forKey: .iconURL)
    try container.encodeIfPresent(urlScheme, forKey: .urlScheme)
  }
}
