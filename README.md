<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset=".github/brand/logo-dark.png">
    <img src=".github/brand/logo-light.png" alt="SiblingApps" width="420">
  </picture>
</p>

<p align="center"><b>Show your other apps in the Settings screen of your SwiftUI app.</b></p>

<p align="center">
  <img src="https://img.shields.io/badge/SwiftPM-compatible-brightgreen" alt="SwiftPM compatible">
  <img src="https://img.shields.io/badge/platforms-iOS%2017%2B%20%7C%20tvOS%2017%2B-blue" alt="Platforms: iOS 17+ | tvOS 17+">
  <img src="https://img.shields.io/badge/Swift-6.0-orange" alt="Swift 6.0">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-black" alt="License: MIT"></a>
  <a href="https://github.com/Abdo-codes/SiblingApps/actions/workflows/ci.yml"><img src="https://github.com/Abdo-codes/SiblingApps/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
</p>

<p align="center">
  <img src="Tests/SiblingAppsTests/__Snapshots__/SnapshotTests/settingsSection-_.light.png" alt="The Settings section in light mode" width="260">
  &nbsp;
  <img src="Tests/SiblingAppsTests/__Snapshots__/SnapshotTests/settingsSection-_.dark.png" alt="The Settings section in dark mode" width="260">
</p>

You make more than one app. Each app can help people find the others. This package adds a small "More apps by us" section to Settings, a full list of your apps, and the App Store sheet. It works on iPhone, iPad, and Apple TV in light and dark mode. Package controls support all 50 App Store localizations plus Persian.

- **Settings section:** your featured apps and a "See All Apps" row.
- **All Apps screen:** a list on iPhone, a grid of cards on iPad, and a focus-driven grid on Apple TV (with scannable App Store QR codes for iPhone, iPad, and Mac apps).
- **In-app App Store page:** a tap opens the App Store sheet on iOS or the TV App Store page on Apple TV. If the app is installed, the tap opens the app.
- **No self-promotion:** the package hides the app that shows the section.
- **Remote catalog:** add a new app to a JSON file on your server. It appears without an app update.

## Quick start

1. Add the package: `https://github.com/Abdo-codes/SiblingApps`.
2. List your apps:

   ```swift
   import SiblingApps

   let moreApps = SiblingAppsConfiguration(
     catalog: .inline(Catalog(schemaVersion: 1, apps: [
       CatalogApp(
         id: 1234567890,  // the App Store ID
         bundleID: "com.example.notes",
         name: LocalizedText(["en": "Notes Pro"]),
         subtitle: LocalizedText(["en": "Write anything"]),
         category: LocalizedText(["en": "Productivity"]),
         platforms: [.iPhone, .iPad],
         iconURL: URL(string: "https://example.com/notes.png")
       )
     ]))
   )
   ```

3. Put the section in your Settings list:

   ```swift
   NavigationStack {
     List {
       // Your sections …
       SiblingAppsSection(configuration: moreApps)
     }
   }
   ```

## Installation

**Xcode:** select **File > Add Package Dependencies**, enter the URL, and add the `SiblingApps` library to your app target.

**Package.swift:**

```swift
dependencies: [
  .package(url: "https://github.com/Abdo-codes/SiblingApps", from: "0.6.1"),
],
targets: [
  .target(name: "MyApp", dependencies: [
    .product(name: "SiblingApps", package: "SiblingApps"),
  ]),
]
```

## Usage

The section must be in a `List` or `Form` inside a `NavigationStack`. If the catalog has no apps other than the host app, the section shows nothing.

### A catalog in code

Use `.inline(Catalog(...))`, as in the quick start. This is good for a short list.

### A JSON file in your app

Add `catalog.json` to your app target (see [JSON schema](#json-schema)) and use `.bundled(.main)`:

```swift
let moreApps = SiblingAppsConfiguration(catalog: .bundled(.main))
```

To use a different file name, pass `.bundled(.main, resource: "my-apps")`.

### Icons

The package downloads `iconURL` for each app. To show icons with no download, add 180 × 180 px images named `appicon-<App Store ID>` to an asset catalog. A `.bundled` catalog finds them in its own bundle. For an `.inline` catalog, set the bundle:

```swift
SiblingAppsConfiguration(catalog: .inline(catalog), iconBundle: .main)
```

### Show "Open" for installed apps

Give each app a `urlScheme` in the catalog, and add the schemes to the `Info.plist` of the host app:

```xml
<key>LSApplicationQueriesSchemes</key>
<array>
  <string>notespro</string>
</array>
```

If a scheme is not in this list, the app shows "Get".

## Catalog translations

Use language, script, or regional keys such as `fr`, `zh-Hant`, or `pt-BR` in the JSON file. The views prefer translations in that file. For subtitles and categories you can also put a `SiblingAppsCatalog.xcstrings` table in the icon bundle. The table uses the exact English text as its key, so changes in a remote feed never pick up an old translation. New text without a translation appears in English. App names stay as supplied by the catalog.

<p align="center">
  <img src=".github/localization/ja.png" alt="The app list in Japanese" width="240">
  &nbsp;
  <img src=".github/localization/ur.png" alt="The app list in Urdu with right-to-left controls" width="240">
</p>

## Remote catalog

Host the same JSON on your server and set `remoteCatalogURL`. When the screen appears, the package downloads the file and caches it. With no cache and no network, it uses `catalog`.

When you withdraw an app, remove its entry and add its numeric App Store ID to the optional top-level `retiredAppIDs` array in your bundled catalog. The package filters these IDs out of older caches and downloads too. Apps added only to the remote feed remain available.

A view model downloads the file one time in each `remoteCatalogRefreshInterval`. The package ignores a downloaded file that has no apps or has a `schemaVersion` larger than `1`. It then keeps the catalog that it shows.

```swift
SiblingAppsConfiguration(
  catalog: .bundled(.main),
  remoteCatalogURL: URL(string: "https://example.com/apps/catalog.json")
)
```

## Customization

| Setting | Default | What it does |
|---------|---------|--------------|
| `catalog` | `.inline(.empty)` | The apps to show. |
| `iconBundle` | the bundle of a `.bundled` catalog | The bundle with the `appicon-<id>` images. |
| `remoteCatalogURL` | `nil` | A hosted catalog. |
| `remoteCatalogRefreshInterval` | 1 hour | The minimum time between two downloads of the hosted catalog. |
| `featuredCount` | `3` | The number of apps in the Settings section. |
| `prioritizedBundleIDs` | `[]` | Bundle IDs to move to the front of the catalog, in the given order. |
| `campaignToken` | `"more-apps"` | App Store Connect shows it in App Analytics > Sources. |
| `providerToken` | `nil` | Your provider ID. App Analytics needs it to attribute campaigns. |
| `onEvent` | no-op | Gets a `SiblingAppsEvent` when the All Apps screen shows or a person taps an app. Send it to your own analytics. |
| `hostBundleID`, `hostAppName` | from `Bundle.main` | The host app, which the package hides. |

### Your own Settings design

If your Settings screen is not a `List` (cards in a `ScrollView`, a game menu), draw one row in your style and present `SiblingAppsSheet`. The sheet has its own navigation stack and a Done button. `SiblingAppsIcon` draws the 2×2 icon of your apps.

```swift
Button {
  showsSiblingApps = true
} label: {
  HStack {
    SiblingAppsIcon(configuration: moreApps, size: 40)
    Text(SiblingAppsStrings.rowTitle)
  }
}
.sheet(isPresented: $showsSiblingApps) {
  SiblingAppsSheet(configuration: moreApps)
}
```

`SiblingAppsView(configuration:)` is the full screen with no navigation stack, if you want to push it yourself.

Each view that you make from a configuration has its own catalog and its own download. To share them, keep one `SiblingAppsViewModel` and pass it to the views:

```swift
SiblingAppsIcon(viewModel: siblingApps, size: 40)
SiblingAppsSheet(viewModel: siblingApps)
```

### Tests and previews

Pass the `.preview` clients. They use no network and no cache, they see no installed apps, and taps do nothing.

```swift
SiblingAppsConfiguration(catalog: .bundled(.main), catalogClient: .preview, appLauncher: .preview)
```

### Your own views

`SiblingAppsViewModel` is a plain `@Observable` class. A view reads `state`, calls `send(_:)` with an `Input`, and the host app gets each `Output` in `onEvent`.

```swift
let viewModel = SiblingAppsViewModel(configuration: moreApps)
ForEach(viewModel.state.featuredApps) { app in
  Button(app.name.resolved(for: .current)) {
    Task { await viewModel.send(.appTapped(app)) }
  }
}
.task { await viewModel.send(.refresh) }
```

## JSON schema

```json
{
  "schemaVersion": 1,
  "apps": [
    {
      "id": 1234567890,
      "bundleID": "com.example.notes",
      "name": { "en": "Notes Pro" },
      "subtitle": { "en": "Write anything", "ar": "اكتب أي شيء" },
      "category": { "en": "Productivity", "ar": "الإنتاجية" },
      "platforms": ["iPhone", "iPad"],
      "iconURL": "https://example.com/notes.png",
      "urlScheme": "notespro"
    }
  ]
}
```

| Field | Required | Description |
|-------|----------|-------------|
| `schemaVersion` | Yes | Use `1`. The package ignores a hosted catalog with a larger number. |
| `id` | Yes | The App Store ID. |
| `bundleID` | Yes | The package hides the app with the bundle ID of the host. |
| `name`, `subtitle`, `category` | Yes | One value for each language code. A missing language uses `en`. |
| `platforms` | Yes | `iPhone`, `iPad`, `appleTV`, `mac`. iPad also shows iPhone apps. |
| `previousName` | No | A bundled entry can specify the old name by language. When the store and bundle IDs match, an exact old translation in a download or cache takes the current bundled name for that language. Other names stay as supplied. |
| `iconURL` | No | Used when no icon is bundled. |
| `urlScheme` | No | Shows "Open" for an installed app. |

The order of `apps` is the display order. The package skips an entry that does not decode and ignores unknown platforms, so old app versions keep working when you add new fields.

## Requirements

- iOS 17 or later (iPhone and iPad) and tvOS 17 or later (Apple TV)
- Swift 6 (Xcode 16 or later)
- No third-party dependencies

## Privacy

- The package does no tracking and collects no data.
- It makes no network calls, unless you set `remoteCatalogURL` or a catalog app has an `iconURL` with no bundled icon.
- `onEvent` stays in your app. You decide if it goes to your analytics.
- `canOpenURL` checks only the schemes that you list in `LSApplicationQueriesSchemes`.

## Contributing

Issues and pull requests are welcome. New languages for the built-in text are a great first contribution.

1. Fork the repo and make a branch.
2. Run the tests:

   ```bash
   xcodebuild test -scheme SiblingApps-Package -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2'
   ```

   The snapshot tests run only on an iPhone 17 simulator with iOS 27.2. On a different simulator, the tests skip them, and CI runs them for your pull request.

3. If a screen changes, delete its old snapshots and run the tests two times on that simulator to record them again. If you do not have that simulator, download the `new-snapshots` artifact from the failed `snapshots` job of your pull request and commit its images.
4. Add a line to [CHANGELOG.md](CHANGELOG.md) and open a pull request.

## License

The code is MIT. See [LICENSE](LICENSE).

The `SiblingAppsAbdoCatalog` product holds the catalog and icons of the author's own apps. These brand assets are not under the MIT license, so do not ship them in your app. See [NOTICE](NOTICE).
