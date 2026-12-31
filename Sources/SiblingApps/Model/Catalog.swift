import Foundation

/// The list of apps to show. The order of `apps` is the display order.
public struct Catalog: Sendable, Hashable, Codable {
  public var schemaVersion: Int
  public var apps: [CatalogApp]
  /// Store IDs withdrawn by this publisher, including from earlier cached catalogs.
  public var retiredAppIDs: Set<Int>?

  /// The newest schema version that this version of the package can read.
  public static let supportedSchemaVersion = 1
  public static let empty = Catalog(schemaVersion: supportedSchemaVersion, apps: [])

  /// Returns true if the package can show this downloaded catalog.
  /// A newer schema or a catalog with no apps is a sign of a bad file, because the decoder skips bad entries.
  var isUsableDownload: Bool {
    schemaVersion <= Self.supportedSchemaVersion && !apps.isEmpty
  }

  public init(schemaVersion: Int, apps: [CatalogApp], retiredAppIDs: Set<Int>? = nil) {
    self.schemaVersion = schemaVersion
    self.apps = apps
    self.retiredAppIDs = retiredAppIDs
  }

  /// Keep remote-only additions. Absence from the bundle does not mean an app was withdrawn.
  func applyingUpdates(from bundle: Catalog) -> Catalog {
    let excluded = (bundle.retiredAppIDs ?? []).union(retiredAppIDs ?? [])
    let renames = bundle.apps.filter { $0.previousName != nil }
    guard !excluded.isEmpty || !renames.isEmpty else { return self }
    var result = self
    result.apps.removeAll { excluded.contains($0.id) }
    for index in result.apps.indices {
      let app = result.apps[index]
      guard let current = renames.first(where: { $0.id == app.id && $0.bundleID == app.bundleID }),
            let old = current.previousName else { continue }
      // A newer remote title or a translation supplied by the server must win.
      for (language, value) in old.values where app.name.values[language] == value {
        if let updated = current.name.values[language] {
          result.apps[index].name.values[language] = updated
        }
      }
    }
    return result
  }

  private enum CodingKeys: String, CodingKey {
    case schemaVersion, apps, retiredAppIDs
  }

  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    schemaVersion = try container.decode(Int.self, forKey: .schemaVersion)
    retiredAppIDs = try container.decodeIfPresent(Set<Int>.self, forKey: .retiredAppIDs)
    // Skip an app entry that does not decode, so that one bad entry does not hide all apps.
    apps = try container.decode([LossyApp].self, forKey: .apps).compactMap(\.app)
  }
}

private struct LossyApp: Decodable {
  let app: CatalogApp?

  init(from decoder: any Decoder) throws {
    app = try? CatalogApp(from: decoder)
  }
}
