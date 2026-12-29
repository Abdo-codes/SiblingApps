import Foundation
@testable import SiblingApps
import SiblingAppsAbdoCatalog
import Testing

struct LocalizationTests {
  static let languages = [
    "ar", "bn", "ca", "cs", "da", "de", "el", "en", "en-AU", "en-CA", "en-GB", "es", "es-MX",
    "fa", "fi", "fr", "fr-CA", "gu", "he", "hi", "hr", "hu", "id", "it", "ja", "kn", "ko", "ml",
    "mr", "ms", "nb", "nl", "or", "pa", "pl", "pt-BR", "pt-PT", "ro", "ru", "sk", "sl", "sv",
    "ta", "te", "th", "tr", "uk", "ur", "vi", "zh-Hans", "zh-Hant",
  ]

  @Test(arguments: languages)
  func controlsAndCatalogArePresentWithoutFallback(_ language: String) throws {
    let labels = try resources(in: .module, language: language)
    let locale = Locale(identifier: language)
    let controls = [
      "action.get", "action.open", "action.view", "done", "group.appleTV", "group.iosAndMac",
      "group.mac", "group.otherDevices", "group.thisDevice", "qr.scan", "section.footer",
      "section.title", "seeAll", "subtitle %@", "title",
    ]
    for control in controls {
      let key = "moreApps." + control
      let format = labels.localizedString(forKey: key, value: nil, table: nil)
      #expect(format != key && !format.isEmpty, "\(language) missing \(key)")
      if control == "subtitle %@" {
        #expect(String(format: format, locale: locale, "TestApp").contains("TestApp"))
      }
      if control == "section.title" {
        #expect(SiblingAppsStrings.rowTitle(locale: locale) == format)
      }
    }

    let bundle = try #require(AbdoCatalog.source.bundle)
    let cards = try resources(in: bundle, language: language)
    var source = Set(Fixtures.bundledCatalog.apps.flatMap { [$0.subtitle, $0.category] }.compactMap { $0.values["en"] })
    source.insert("Pomodoro sand timer") // Currently only in the hosted feed.
    for key in source {
      let expected = cards.localizedString(forKey: key, value: "<missing>", table: "SiblingAppsCatalog")
      #expect(expected != "<missing>" && !expected.isEmpty, "\(language) missing \(key)")
      let item = LocalizedText(["en": key])
      #expect(item.resolved(for: locale, catalogBundle: bundle) == expected)
    }
  }

  @Test func feedTranslationsTakePriorityAndNewSubtitlesRemainVerbatim() {
    let bundle = AbdoCatalog.source.bundle
    let locale = Locale(identifier: "ja-JP")
    let original = LocalizedText(["en": "Quran radio"])
    #expect(original.resolved(for: locale, catalogBundle: bundle) == "コーランラジオ")
    #expect(original.resolved(for: locale) == "Quran radio")
    let changed = LocalizedText(["en": "New subtitle"])
    #expect(changed.resolved(for: locale, catalogBundle: bundle) == "New subtitle")
    let translated = LocalizedText(["en": "Quran radio", "ja": "別の説明"])
    #expect(translated.resolved(for: locale, catalogBundle: bundle) == "別の説明")
  }

  @Test func dictionariesMatchScriptAndRegionBeforeBaseLanguage() {
    let text = LocalizedText(["en": "A", "fr": "B", "fr-CA": "C", "zh-Hant": "D", "zh-Hans": "E"])
    #expect(text.resolved(for: Locale(identifier: "fr_CA")) == "C")
    #expect(text.resolved(for: Locale(identifier: "fr_FR")) == "B")
    #expect(text.resolved(for: Locale(identifier: "zh_TW")) == "D")
    #expect(text.resolved(for: Locale(identifier: "zh_CN")) == "E")
  }

  private func resources(in bundle: Bundle, language: String) throws -> Bundle {
    let path = try #require(
      bundle.path(forResource: language, ofType: "lproj")
        ?? bundle.path(forResource: language.lowercased(), ofType: "lproj")
    )
    return try #require(Bundle(path: path))
  }
}
