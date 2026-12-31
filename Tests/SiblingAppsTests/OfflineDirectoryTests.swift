import Foundation
import Testing
import UIKit
@testable import SiblingApps
import SiblingAppsAbdoCatalog

@MainActor
struct OfflineDirectoryTests {
  private func cachedApp(_ title: String = "Tateemi") throws -> CatalogApp {
    var app = try #require(Fixtures.bundledCatalog.apps.first { $0.id == AppID.tateemi })
    app.name = LocalizedText(["en": title, "ar": "تطعيمي", "fr": "Nom local"])
    app.subtitle = LocalizedText(["en": "Fresh subtitle"])
    return app
  }

  @Test func firstLaunchHasBothListingsAndAnOfflineIcon() throws {
    let model = Fixtures.viewModel(remoteCatalogURL: AbdoCatalog.remoteURL)
    let vaccine = try #require(model.state.apps.first { $0.id == AppID.tateemi })
    #expect(vaccine.name.resolved(for: Locale(identifier: "en-US")) == "VaxPage")
    let timer = try #require(model.state.deviceApps.first { $0.id == 6844788638 })
    #expect(model.state.action(for: timer) == .get)
    let bundle = try #require(model.configuration.iconBundle)
    #expect(UIImage(named: "appicon-\(timer.id)", in: bundle, with: nil) != nil)
  }

  @Test func offlineUpgradeCorrectsOnlyTheOldNameAndStillOpensTheInstalledApp() async throws {
    let old = try cachedApp()
    let extra = Fixtures.app(85)
    let cache = Catalog(schemaVersion: 1, apps: [extra, old])
    let opened = Locked<[URL]>([])
    let model = Fixtures.viewModel(remoteCatalogURL: AbdoCatalog.remoteURL) {
      $0.catalogClient.cached = { cache }
      $0.appLauncher.open = { url in opened.withValue { $0.append(url) } }
    }
    await model.send(.refresh)
    #expect(model.state.apps.map(\.id) == [extra.id, old.id])
    let vaccine = try #require(model.state.apps.last)
    #expect(vaccine.name.resolved(for: Locale(identifier: "en-GB")) == "VaxPage")
    #expect(vaccine.name.resolved(for: Locale(identifier: "ar-EG")) == "تطعيمي")
    #expect(vaccine.name.resolved(for: Locale(identifier: "fr")) == "Nom local")
    #expect(vaccine.subtitle == old.subtitle)
    await model.send(.appTapped(old))
    #expect(opened.value.map(\.absoluteString) == ["tateemi://"])
  }

  @Test func staleDownloadAlsoUpdatesTVCodeAndTheNextColdLaunch() async throws {
    let old = try cachedApp()
    let stale = Catalog(schemaVersion: 1, apps: [old])
    let saved = Locked<Catalog?>(nil)
    let model = Fixtures.viewModel(platform: .appleTV, remoteCatalogURL: AbdoCatalog.remoteURL, installedSchemes: []) {
      $0.catalogClient.fetch = { _ in stale }
      $0.catalogClient.save = { saved.setValue($0) }
    }
    await model.send(.appTapped(old))
    await model.send(.refresh)
    #expect(model.state.presentedQRCodeApp?.name.values["en"] == "VaxPage")
    #expect(saved.value?.apps.first?.name.values["en"] == "VaxPage")
    let next = Fixtures.viewModel(remoteCatalogURL: AbdoCatalog.remoteURL) {
      $0.catalogClient.cached = { saved.value }
    }
    #expect(next.state.apps.first?.name.values["en"] == "VaxPage")
  }

  @Test func remoteRenameOrDifferentIdentityWins() async throws {
    var alternate = try cachedApp()
    alternate.bundleID = "example.alternate"
    var unrelated = try cachedApp()
    unrelated.id = 42
    for app in [alternate, unrelated, try cachedApp("Updated name")] {
      let catalog = Catalog(schemaVersion: 1, apps: [app])
      let model = Fixtures.viewModel(remoteCatalogURL: AbdoCatalog.remoteURL) {
        $0.catalogClient.cached = { catalog }
        $0.catalogClient.fetch = { _ in catalog }
      }
      #expect(model.state.apps == [app])
      await model.send(.refresh)
      #expect(model.state.apps == [app])
    }
  }
}
