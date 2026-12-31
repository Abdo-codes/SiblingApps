# Changelog

This project uses [Semantic Versioning](https://semver.org). Before 1.0.0, a minor version can break the API.

## Unreleased

### Fixed

- Show VaxPage on first launch and after an offline upgrade. Include Hourglass and its icon in the bundled directory.

## 0.6.1

### Fixed

- Replaced tvOS system `.card` and default close/done button chrome with zero-chrome `SiblingAppsTVButtonStyle` and explicit focus-aware dark card platters in an eager 2-column grid on `SiblingAppsTVView` and `SiblingAppsQRCodeSheet`, ensuring reliable rendering across both Apple TV hardware and snapshot harnesses.

## 0.6.0

### Added

- Support for `tvOS` 17+, including `ApplePlatform.current == .appleTV`, `SiblingAppsTVView` 10-foot focus grid layout, TV App Store deep-linking (`com.apple.TVAppStore`), and `SiblingAppsQRCodeSheet` scannable App Store QR codes for non-tvOS apps.
- German (`de`), Spanish (`es`), French (`fr`), and Dutch (`nl`) translations across all `Localizable.xcstrings` entries, plus `moreApps.group.iosAndMac` and `moreApps.qr.scan`.

## 0.5.5

### Added

- `SiblingApps` bundles `PrivacyInfo.xcprivacy` declaring no tracking, no collected data, and no required-reason APIs.
- `SiblingAppsGrid` adds an iPad pointer hover highlight matching each card's continuous corner radius.

### Changed

- `AppRow` stacks the icon and text vertically above the action capsule at accessibility Dynamic Type sizes and steps up subtitle contrast when Increase Contrast is enabled.

### Fixed

- `StoreProductPresenter` guards against concurrent or duplicate App Store sheet presentations and skips opening Safari when the task is cancelled or the user already dismissed the sheet.

## 0.5.4

### Fixed

- `SiblingAppsAbdoCatalog` adds `iPhone` to Tally's supported platforms (`["iPhone", "appleTV"]`) so iPhone and iPad host apps show Tally as an installable iOS app (`Get`) alongside its Apple TV version.
- `SiblingAppsAbdoCatalog` aligns Baba Abdo (`["iPhone", "iPad"]`) and SwingCoach (`["iPhone", "iPad"]`) platforms with their live App Store targets and syncs identically with `yoloabdo.com/apps/catalog.json`.

## 0.5.3

### Added

- `SiblingAppsConfiguration.prioritizedBundleIDs` lets a host app move specific catalog apps to the front in a chosen order across bundled, cached, and remote catalogs.

### Changed

- `SiblingAppsAbdoCatalog` moves ColorTalk to #4 (after Baba Abdo, Hona Elqahra, and Tateemi) and sharpens its Arabic subtitle.

## 0.5.2

### Added

- `SiblingAppsAbdoCatalog` lists Baba Abdo and Hona Elqahra at the top of the bundled catalog, with their icons.

## 0.5.1

### Fixed

- A long app subtitle wraps to a second line. Before, it ended with an ellipsis, for example "Share Wi-Fi with a QR code".

### Changed

- A view makes its view model when it draws for the first time. Before, each draw of the parent view read the catalog again.
- The package ignores a remote catalog or a cached catalog that has no apps or has a `schemaVersion` larger than `Catalog.supportedSchemaVersion`. Before, a bad file on the server removed the section.
- A view model downloads the remote catalog one time in each `remoteCatalogRefreshInterval`. The default is 1 hour.
- The views check again which apps are installed when the host app becomes active, so that "Get" changes to "Open" after an install.

### Tests

- CI runs the snapshot tests on an iPhone 17 simulator with iOS 27.2. On a different simulator, the tests skip them.

### Added

- `init(viewModel:)` is public on `SiblingAppsSection`, `SiblingAppsView`, `SiblingAppsSheet` and `SiblingAppsIcon`. Views with the same view model share one catalog and one download.
- `SiblingAppsConfiguration.remoteCatalogRefreshInterval` and `Catalog.supportedSchemaVersion`.

## 0.5.0

### Breaking

- The package has no third-party dependencies. A host app no longer gets `swift-dependencies`, `swift-clocks`, `combine-schedulers`, `swift-custom-dump`, `swift-concurrency-extras`, `swift-issue-reporting` and `swift-syntax` from this package. The test target still uses `swift-snapshot-testing`, and a host app does not get it.
- `SiblingAppsModel` is now `SiblingAppsViewModel`, with `Input`, `State` and `Output`:

| Old | New |
|-----|-----|
| `model.apps`, `model.featuredApps`, `model.deviceApps`, `model.otherDeviceApps` | `viewModel.state.apps` and the same names |
| `model.action(for:)` | `viewModel.state.action(for:)` |
| `await model.refresh()` | `await viewModel.send(.refresh)` |
| `await model.perform(app)` | `await viewModel.send(.appTapped(app))` |
| `withDependencies { $0.appLauncher = … }` | `SiblingAppsConfiguration(appLauncher: …)` |
| `withDependencies { $0.catalogClient = … }` | `SiblingAppsConfiguration(catalogClient: …)` |
| `.liveValue`, `.previewValue`, `.testValue` | `.live`, `.preview` |

- Tests and previews no longer get safe clients automatically. Pass `.preview` for `catalogClient` and `appLauncher`.
- A missing or bad catalog file now logs an error with `OSLog`. It no longer reports a runtime issue.

### Added

- `SiblingAppsAbdoCatalog` lists SwingCoach, with its icon.

## 0.4.0

### Breaking: the package is now SiblingApps

The package, products, modules and public types have new names. The behavior is the same as 0.3.0.

| Old (0.3.0) | New (0.4.0) |
|-------------|-------------|
| `https://github.com/Abdo-codes/MoreApps` | `https://github.com/Abdo-codes/SiblingApps` |
| `import MoreApps` | `import SiblingApps` |
| `import MoreAppsAbdoCatalog` | `import SiblingAppsAbdoCatalog` |
| `MoreAppsSection`, `MoreAppsView`, `MoreAppsSheet`, `MoreAppsIcon` | `SiblingAppsSection`, `SiblingAppsView`, `SiblingAppsSheet`, `SiblingAppsIcon` |
| `MoreAppsConfiguration`, `MoreAppsModel`, `MoreAppsEvent`, `MoreAppsStrings` | `SiblingAppsConfiguration`, `SiblingAppsModel`, `SiblingAppsEvent`, `SiblingAppsStrings` |
| `Bundle.moreAppsDisplayName` | `Bundle.siblingAppsDisplayName` |

To migrate:

1. Change the package URL to `https://github.com/Abdo-codes/SiblingApps` and the version to `from: "0.4.0"`.
2. Change the product names: `.product(name: "SiblingApps", package: "SiblingApps")`.
3. Replace `MoreApps` with `SiblingApps` in your imports and type names.

The cache folder of the remote catalog is now `Caches/SiblingApps`. The first launch after the update downloads the catalog again.

### Added

- A logo, a GitHub social preview, and a new README.

## 0.3.0

### Breaking

- The `MoreApps` product has no built-in apps. Give the apps with the new `MoreAppsConfiguration.catalog` setting. The default is an empty catalog, and the section then shows nothing.
- `CatalogClient.bundled` is removed. The model reads `configuration.catalog`.
- The author's catalog and icons moved to the new `MoreAppsAbdoCatalog` product. To keep the 0.2 behavior, add that product and pass `catalog: AbdoCatalog.source`.

### Added

- `CatalogSource`: `.bundled(Bundle, resource:)` reads a JSON file, `.inline(Catalog)` takes a catalog from code.
- `MoreAppsConfiguration.iconBundle`: the bundle with the `appicon-<App Store ID>` images. The default is the bundle of a `.bundled` catalog.
- `MoreAppsAbdoCatalog`: `AbdoCatalog.source` and `AbdoCatalog.remoteURL`.
- MIT `LICENSE`, `NOTICE`, this changelog, and a CI workflow.

## 0.2.1

- The `testValue` of the dependencies is safe for host-app tests: no network and no cache.
- `MoreAppsStrings.rowTitle(locale:)`.

## 0.2.0

- `MoreAppsSheet`, `MoreAppsIcon` and `MoreAppsStrings` for themed Settings screens.

## 0.1.0

- First version: `MoreAppsSection`, `MoreAppsView`, the App Store sheet, and English and Arabic text.
