import Foundation
@testable import SiblingApps
import SiblingAppsAbdoCatalog
import Testing
import UIKit

struct CatalogTests {
  @Test func bundledCatalogHasAllAppsInOrder() {
    #expect(
      Fixtures.bundledCatalog.apps.map(\.id) == [
        AppID.babaAbdo, AppID.honaElqahra, AppID.tateemi, AppID.colorTalk,
        AppID.capybaraRush, AppID.angryNona, AppID.wifiQR, AppID.swingCoach,
        AppID.sajdah, AppID.tally, AppID.nightcap,
      ]
    )
  }

  @Test func colorTalkHasSharpenedArabicSubtitle() throws {
    let colorTalk = try #require(Fixtures.bundledCatalog.apps.first { $0.id == AppID.colorTalk })
    #expect(colorTalk.subtitle.values["ar"] == "تلوين وتعليم الحروف العربية")
  }

  @Test func bundledAppsHaveArabicSubtitlesAndCategories() {
    for app in Fixtures.bundledCatalog.apps {
      #expect(app.subtitle.values["ar"] != nil, "\(app.name.values["en"] ?? "")")
      #expect(app.category.values["ar"] != nil, "\(app.name.values["en"] ?? "")")
    }
  }

  @Test func bundledAppsHaveBundledIcons() throws {
    let bundle = try #require(AbdoCatalog.source.bundle)
    for app in Fixtures.bundledCatalog.apps {
      #expect(
        UIImage(named: "appicon-\(app.id)", in: bundle, with: nil) != nil,
        "\(app.name.values["en"] ?? "")"
      )
    }
  }

  @Test func decodingSkipsBadEntriesAndUnknownPlatforms() throws {
    let json = """
      {
        "schemaVersion": 1,
        "apps": [
          { "id": 1, "bundleID": "a", "name": {"en": "A"}, "subtitle": {"en": "S"},
            "category": {"en": "C"}, "platforms": ["iPhone", "vision"] },
          { "id": 2, "name": {"en": "No bundle ID"}, "subtitle": {"en": "S"},
            "category": {"en": "C"}, "platforms": ["iPhone"] }
        ]
      }
      """
    let catalog = try JSONDecoder().decode(Catalog.self, from: Data(json.utf8))
    #expect(catalog.apps.map(\.id) == [1])
    #expect(catalog.apps.first?.platforms == [.iPhone])
  }

  @Test func encodingRoundTrips() throws {
    let data = try JSONEncoder().encode(Fixtures.bundledCatalog)
    #expect(try JSONDecoder().decode(Catalog.self, from: data) == Fixtures.bundledCatalog)
  }

  @Test func localizedTextFallsBackToEnglishThenAnyValue() {
    let text = LocalizedText(["en": "Games", "ar": "الألعاب"])
    #expect(text.resolved(for: Locale(identifier: "ar_EG")) == "الألعاب")
    #expect(text.resolved(for: Locale(identifier: "fr")) == "Games")
    #expect(LocalizedText(["fr": "Jeux", "de": "Spiele"]).resolved(for: Locale(identifier: "ar")) == "Jeux")
    #expect(LocalizedText([:]).resolved(for: Locale(identifier: "en")) == "")
  }

  @Test func iPadRunsIPhoneApps() {
    #expect(Fixtures.app(1, platforms: [.iPhone]).runs(on: .iPad))
    #expect(!Fixtures.app(1, platforms: [.iPad]).runs(on: .iPhone))
    #expect(!Fixtures.app(1, platforms: [.appleTV]).runs(on: .iPad))
    #expect(!Fixtures.app(1, platforms: [.mac]).runs(on: .iPhone))
  }

  @Test func bundledAppsMatchLiveTargetPlatforms() throws {
    let tally = try #require(Fixtures.bundledCatalog.apps.first { $0.id == AppID.tally })
    #expect(tally.platforms == [.iPhone, .appleTV])
    #expect(tally.runs(on: .iPhone))
    #expect(tally.runs(on: .iPad))
    #expect(tally.runs(on: .appleTV))

    for id in [AppID.babaAbdo, AppID.honaElqahra, AppID.swingCoach] {
      let app = try #require(Fixtures.bundledCatalog.apps.first { $0.id == id })
      #expect(app.platforms == [.iPhone, .iPad])
    }
  }

  @Test func launchURLUsesTheScheme() {
    var app = Fixtures.app(1)
    #expect(app.launchURL == nil)
    app.urlScheme = "tateemi"
    #expect(app.launchURL == URL(string: "tateemi://"))
  }
}

@Test func rowTitleFollowsLocale() {
  #expect(SiblingAppsStrings.rowTitle(locale: Locale(identifier: "en")) == "More apps by us")
  #expect(SiblingAppsStrings.rowTitle(locale: Locale(identifier: "ar")) == "المزيد من تطبيقاتنا")
}
