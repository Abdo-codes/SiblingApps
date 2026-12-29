import Foundation

/// Text with one value for each language code, for example `["en": "Games", "ar": "الألعاب"]`.
public struct LocalizedText: Sendable, Hashable, Codable {
  public var values: [String: String]

  public init(_ values: [String: String]) {
    self.values = values
  }

  public init(from decoder: any Decoder) throws {
    values = try decoder.singleValueContainer().decode([String: String].self)
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(values)
  }

  /// Use an explicit catalog translation when available, then English, then a stable fallback.
  public func resolved(for locale: Locale) -> String {
    resolved(for: locale, catalogBundle: nil)
  }

  /// The app list and the remote feed can share translations without caching stale text.
  /// Only the exact English source string can match an entry in the dedicated table.
  func resolved(for locale: Locale, catalogBundle: Bundle?) -> String {
    let language = locale.language
    if let code = language.languageCode?.identifier {
      let script = language.script?.identifier
      let region = language.region?.identifier
      if let script, let region, let value = values["\(code)-\(script)-\(region)"] { return value }
      if let region, let value = values["\(code)-\(region)"] { return value }
      if let script, let value = values["\(code)-\(script)"] { return value }
      if code != "en", let value = values[code] { return value }
    }
    guard let source = values["en"] else { return values.values.sorted().first ?? "" }
    guard let catalogBundle, !source.isEmpty else { return source }
    return String(localized: LocalizedStringResource(
      String.LocalizationValue(source),
      table: "SiblingAppsCatalog",
      locale: locale,
      bundle: .atURL(catalogBundle.bundleURL)
    ))
  }
}
