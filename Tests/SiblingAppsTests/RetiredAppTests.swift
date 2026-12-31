import Foundation
import Testing
@testable import SiblingApps
import SiblingAppsAbdoCatalog

@MainActor
struct RetiredAppTests {
  private let retired = Fixtures.app(6766263673)
  private let newApp = Fixtures.app(42)

  @Test func offlineFirstLaunchAndUpgradeExcludeRetiredProductAcrossHosts() async {
    let hosts = [
      "com.abdoelrhman.CalmWave", "com.abdoelrhman.AngryNona", "com.abdoelrhman.KosharyFatma",
      "com.tateemi.app", "com.eaita.SwingCoach", "com.abdoelrhman.honaelqahra",
      "com.abdoelrhman.HourglassPomo", "com.abdoelrhman.WiFiQR", "com.abdo.Tally",
      "com.abdoelrhman.AutobeesComplete", "com.abdoelrhman.TideToss",
    ]
    let old = Catalog(schemaVersion: 1, apps: Fixtures.bundledCatalog.apps + [retired])
    for host in hosts {
      for cached in [nil, old] {
        let pages = Locked<[Int]>([])
        let model = Fixtures.viewModel(remoteCatalogURL: AbdoCatalog.remoteURL, installedSchemes: []) {
          $0.hostBundleID = host
          $0.catalogClient.cached = { cached }
          $0.appLauncher.showProductPage = { id, _, _ in pages.withValue { $0.append(id) } }
        }
        await model.send(.refresh)
        let expected = Fixtures.bundledCatalog.apps.filter { $0.bundleID != host }
        #expect(!expected.isEmpty)
        #expect(model.state.apps == expected)
        for app in model.state.apps { await model.send(.appTapped(app)) }
        #expect(pages.value == expected.map(\.id))
        #expect(!pages.value.contains(retired.id))
      }
    }
  }

  @Test func refreshDismissesWithdrawnTVCodeAndIgnoresDelayedTaps() async throws {
    let replacement = Catalog(schemaVersion: 1, apps: [newApp])
    let model = Fixtures.viewModel(platform: .appleTV, remoteCatalogURL: AbdoCatalog.remoteURL) {
      $0.catalogClient.fetch = { _ in replacement }
    }
    let item = try #require(model.state.apps.first { $0.id == AppID.babaAbdo })
    await model.send(.appTapped(item))
    #expect(model.state.presentedQRCodeApp == item)
    await model.send(.refresh)
    #expect(model.state.presentedQRCodeApp == nil)
    await model.send(.appTapped(item))
    #expect(model.state.presentedQRCodeApp == nil)
  }

  @Test func offlineUpgradeKeepsNewAppsButDropsRetiredOnes() async {
    let old = Catalog(schemaVersion: 1, apps: [retired, newApp])
    let pages = Locked<[Int]>([])
    let model = Fixtures.viewModel(remoteCatalogURL: AbdoCatalog.remoteURL) {
      $0.catalogClient.cached = { old }
      $0.appLauncher.showProductPage = { id, _, _ in pages.withValue { $0.append(id) } }
    }
    #expect(model.state.apps == [newApp])
    await model.send(.refresh)
    #expect(model.state.apps == [newApp])
    await model.send(.appTapped(retired))
    await model.send(.appTapped(newApp))
    #expect(pages.value == [newApp.id])
  }

  @Test func retiredOnlyCacheAndResponseKeepOfflineFallback() async {
    let old = Catalog(schemaVersion: 1, apps: [retired])
    let saved = Locked<Catalog?>(nil)
    let model = Fixtures.viewModel(platform: .appleTV, remoteCatalogURL: AbdoCatalog.remoteURL) {
      $0.catalogClient.cached = { old }
      $0.catalogClient.fetch = { _ in old }
      $0.catalogClient.save = { saved.setValue($0) }
    }
    let bundled = Fixtures.viewModel(platform: .appleTV)
    #expect(model.state.apps == bundled.state.apps)
    await model.send(.refresh)
    #expect(model.state.apps == bundled.state.apps)
    #expect(saved.value == nil)
    await model.send(.appTapped(retired))
    #expect(model.state.presentedQRCodeApp == nil)
  }

  @Test func oldResponseCannotReintroduceARetiredAppIntoTheCache() async {
    let old = Catalog(schemaVersion: 1, apps: [newApp, retired])
    let saved = Locked<Catalog?>(nil)
    let model = Fixtures.viewModel(remoteCatalogURL: AbdoCatalog.remoteURL) {
      $0.catalogClient.fetch = { _ in old }
      $0.catalogClient.save = { saved.setValue($0) }
    }
    await model.send(.refresh)
    #expect(model.state.apps == [newApp])
    #expect(saved.value?.apps == [newApp])
  }

  @Test func customCatalogDoesNotInheritAnotherPublishersRetirements() async {
    let own = Catalog(schemaVersion: 1, apps: [retired])
    let model = Fixtures.viewModel(remoteCatalogURL: RemoteCatalogTests.url) {
      $0.catalog = .inline(own)
      $0.catalogClient.cached = { own }
    }
    await model.send(.refresh)
    #expect(model.state.apps == [retired])
  }
}
