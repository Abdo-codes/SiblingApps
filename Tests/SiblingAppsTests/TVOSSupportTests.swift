import Foundation
import Testing
@testable import SiblingApps
import SiblingAppsAbdoCatalog

@MainActor
struct TVOSSupportTests {
  @Test func appleTVFiltersHostAndGroupsApps() {
    let configuration = SiblingAppsConfiguration(
      hostBundleID: "com.abdo.Tally",
      hostAppName: "Tally",
      catalog: AbdoCatalog.source,
      catalogClient: .preview,
      appLauncher: .preview
    )
    let model = SiblingAppsViewModel(configuration: configuration, devicePlatform: .appleTV)

    #expect(!model.state.apps.map(\.id).contains(AppID.tally))
    #expect(model.state.deviceApps.map(\.id) == [AppID.sajdah])
    #expect(model.state.otherDeviceApps.count == 9)
    #expect(model.state.otherDeviceApps.map(\.id).contains(AppID.nightcap))
    #expect(model.state.otherDeviceApps.map(\.id).contains(AppID.babaAbdo))
  }

  @Test func appleTVActionsReturnGetForTVAppsAndViewForOtherPlatforms() throws {
    let model = Fixtures.viewModel(platform: .appleTV, installedSchemes: [])
    let sajdah = try #require(model.state.apps.first { $0.id == AppID.sajdah })
    let babaAbdo = try #require(model.state.apps.first { $0.id == AppID.babaAbdo })
    let nightcap = try #require(model.state.apps.first { $0.id == AppID.nightcap })

    #expect(model.state.action(for: sajdah) == .get)
    #expect(model.state.action(for: babaAbdo) == .view)
    #expect(model.state.action(for: nightcap) == .view)
  }

  @Test func appleTVTapOnNonTVAppPresentsAndDismissesQRCodeSheetWithoutOpeningProductPage() async throws {
    let openedPages = Locked<[Int]>([])
    let events = Locked<[SiblingAppsEvent]>([])
    let model = Fixtures.viewModel(platform: .appleTV, events: events) {
      $0.appLauncher.showProductPage = { id, _, _ in
        openedPages.withValue { $0.append(id) }
      }
    }

    let babaAbdo = try #require(model.state.apps.first { $0.id == AppID.babaAbdo })
    await model.send(.appTapped(babaAbdo))

    #expect(model.state.presentedQRCodeApp == babaAbdo)
    #expect(openedPages.value.isEmpty)
    #expect(events.value == [.appTapped(appID: AppID.babaAbdo, action: .view)])

    await model.send(.dismissQRCode)
    #expect(model.state.presentedQRCodeApp == nil)
  }

  @Test func appleTVTapOnTVAppOpensProductPageWithoutPresentingQRCode() async throws {
    let openedPages = Locked<[String]>([])
    let events = Locked<[SiblingAppsEvent]>([])
    let model = Fixtures.viewModel(platform: .appleTV, providerToken: "42", events: events) {
      $0.appLauncher.showProductPage = { id, campaign, provider in
        openedPages.withValue { $0.append("\(id):\(campaign):\(provider ?? "-")") }
      }
    }

    let sajdah = try #require(model.state.apps.first { $0.id == AppID.sajdah })
    await model.send(.appTapped(sajdah))

    #expect(model.state.presentedQRCodeApp == nil)
    #expect(openedPages.value == ["\(AppID.sajdah):more-apps:42"])
    #expect(events.value == [.appTapped(appID: AppID.sajdah, action: .get)])
  }

  @Test func storeURLBuildersEncodeCampaignAndProviderTokens() {
    let tvURL = AppLauncherClient.tvAppStoreURL(
      appID: AppID.sajdah,
      campaignToken: "tally-tv",
      providerToken: "99"
    )
    #expect(tvURL.absoluteString == "com.apple.TVAppStore://itunes.apple.com/app/id6759179587?mt=8&ct=tally-tv&pt=99")

    let webURL = AppLauncherClient.webAppStoreURL(
      appID: AppID.babaAbdo,
      campaignToken: "tally-tv",
      providerToken: nil
    )
    #expect(webURL.absoluteString == "https://apps.apple.com/app/id6821673461?mt=8&ct=tally-tv")
  }

  @Test func secondaryPlatformBadgeMatchesTargetPlatforms() throws {
    let model = Fixtures.viewModel(platform: .appleTV)
    let sajdah = try #require(model.state.apps.first { $0.id == AppID.sajdah })
    let babaAbdo = try #require(model.state.apps.first { $0.id == AppID.babaAbdo })
    let nightcap = try #require(model.state.apps.first { $0.id == AppID.nightcap })

    #expect(sajdah.secondaryPlatformBadge(for: .appleTV) == nil)
    #expect(babaAbdo.secondaryPlatformBadge(for: .appleTV)?.label == "iPhone & iPad")
    #expect(nightcap.secondaryPlatformBadge(for: .appleTV)?.label == "Mac")
  }

  @Test func localizedRowTitleTranslatesSupportedLocales() {
    let locales = ["en", "ar", "de", "es", "fr", "nl"]
    let titles = locales.map { SiblingAppsStrings.rowTitle(locale: Locale(identifier: $0)) }
    #expect(titles.allSatisfy { !$0.isEmpty })
    #expect(Set(titles).count == locales.count)
  }
}
