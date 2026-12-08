#if !os(tvOS)
import SnapshotTesting
import SwiftUI
import Testing
@testable import SiblingApps
import SiblingAppsAbdoCatalog

/// Renders the screens of the Paper design: light, dark, and Arabic RTL on iPhone, and the iPad grid.
/// The tests run only on the simulator of `SnapshotEnvironment`.
@MainActor
@Suite(.serialized, .enabled(if: SnapshotEnvironment.isCurrent, Comment(rawValue: SnapshotEnvironment.skipReason)))
struct SnapshotTests {
  @Test(arguments: Variant.allCases)
  func settingsSection(_ variant: Variant) {
    let view = NavigationStack {
      List {
        Section {
          Label("General", systemImage: "gear")
        }
        SiblingAppsSection(viewModel: Fixtures.viewModel())
      }
      .navigationTitle(variant.settingsTitle)
    }
    assertSnapshot(of: variant.apply(to: view), as: variant.strategy(.iPhone13), named: variant.rawValue)
  }

  @Test(arguments: Variant.allCases)
  func allAppsList(_ variant: Variant) {
    let view = NavigationStack {
      SiblingAppsView(viewModel: Fixtures.viewModel())
    }
    assertSnapshot(of: variant.apply(to: view), as: variant.strategy(.iPhone13), named: variant.rawValue)
  }

  @Test(arguments: [Variant.light, .arabic])
  func sheet(_ variant: Variant) {
    let view = SiblingAppsSheet(viewModel: Fixtures.viewModel())
    assertSnapshot(of: variant.apply(to: view), as: variant.strategy(.iPhone13), named: variant.rawValue)
  }

  /// A subtitle that is longer than one line must wrap to a second line, and the capsule must stay centered.
  @Test(arguments: [Variant.light, .arabic])
  func longSubtitle(_ variant: Variant) {
    let app = CatalogApp(
      id: AppID.wifiQR,
      bundleID: "com.example.long",
      name: LocalizedText(["en": "Wi-Fi QR", "ar": "واي فاي كيو آر"]),
      subtitle: LocalizedText([
        "en": "Share your Wi-Fi with guests using a QR code",
        "ar": "شارك شبكة الواي فاي مع ضيوفك برمز سريع",
      ]),
      category: LocalizedText(["en": "Utilities", "ar": "أدوات"]),
      platforms: [.iPhone, .iPad]
    )
    func row(_ style: AppRow.Style) -> some View {
      AppRow(app: app, action: .get, style: style, devicePlatform: .iPhone, iconBundle: nil)
    }
    let view = List {
      row(.compact)
      row(.regular)
    }
    assertSnapshot(of: variant.apply(to: view), as: variant.strategy(.iPhone13), named: variant.rawValue)
  }

  @Test func icon() {
    let view = SiblingAppsIcon(
      configuration: SiblingAppsConfiguration(
        hostBundleID: Fixtures.hostBundleID,
        catalog: AbdoCatalog.source,
        catalogClient: .preview,
        appLauncher: .preview
      ),
      size: 60
    )
    .padding()
    assertSnapshot(of: view, as: .image)
  }

  @Test(arguments: [Variant.light, .dark])
  func iPadGrid(_ variant: Variant) {
    let view = NavigationStack {
      SiblingAppsView(viewModel: Fixtures.viewModel(platform: .iPad))
    }
    assertSnapshot(
      of: variant.apply(to: view),
      as: variant.strategy(.iPadPro11(.landscape)),
      named: variant.rawValue
    )
  }

  @Test(arguments: [Variant.light, .dark])
  func highContrast(_ variant: Variant) {
    let app = CatalogApp(
      id: AppID.wifiQR,
      bundleID: "com.example.long",
      name: LocalizedText(["en": "Wi-Fi QR", "ar": "واي فاي كيو آر"]),
      subtitle: LocalizedText([
        "en": "Share your Wi-Fi with guests using a QR code",
        "ar": "شارك شبكة الواي فاي مع ضيوفك برمز سريع",
      ]),
      category: LocalizedText(["en": "Utilities", "ar": "أدوات"]),
      platforms: [.iPhone, .iPad]
    )
    let iconBundle = AbdoCatalog.source.bundle
    let view = List {
      AppRow(app: app, action: .get, style: .compact, devicePlatform: .iPhone, iconBundle: iconBundle)
      AppRow(app: app, action: .open, style: .regular, devicePlatform: .iPhone, iconBundle: iconBundle)
    }
    let traits = UITraitCollection(traitsFrom: [
      UITraitCollection(userInterfaceStyle: variant == .dark ? .dark : .light),
      UITraitCollection(accessibilityContrast: .high),
    ])
    assertSnapshot(
      of: variant.apply(to: view),
      as: .image(layout: .device(config: .iPhone13), traits: traits),
      named: variant.rawValue
    )
  }

  @Test(arguments: AXVariant.allCases)
  func accessibilityStacking(_ variant: AXVariant) {
    let wifiQR = CatalogApp(
      id: AppID.wifiQR,
      bundleID: "com.abdoelrhman.WiFiQR",
      name: LocalizedText(["en": "Wi-Fi QR", "ar": "واي فاي كيو آر"]),
      subtitle: LocalizedText([
        "en": "Share your Wi-Fi with guests using a QR code",
        "ar": "شارك شبكة الواي فاي مع ضيوفك برمز سريع",
      ]),
      category: LocalizedText(["en": "Utilities", "ar": "أدوات"]),
      platforms: [.iPhone, .iPad]
    )
    let tateemi = CatalogApp(
      id: AppID.tateemi,
      bundleID: "com.abdoelrhman.Tateemi",
      name: LocalizedText(["en": "Tateemi", "ar": "تطعيمي"]),
      subtitle: LocalizedText([
        "en": "Childhood immunization tracker",
        "ar": "متابعة تطعيمات الأطفال",
      ]),
      category: LocalizedText(["en": "Health & Fitness", "ar": "الصحة واللياقة"]),
      platforms: [.iPhone, .iPad]
    )
    let sajdah = CatalogApp(
      id: AppID.sajdah,
      bundleID: "com.sajdahQuraan.app",
      name: LocalizedText(["en": "Sajdah", "ar": "سجدة"]),
      subtitle: LocalizedText([
        "en": "Quran player for the living room",
        "ar": "القرآن الكريم لشاشة التلفاز",
      ]),
      category: LocalizedText(["en": "Reference", "ar": "مراجع"]),
      platforms: [.appleTV]
    )
    let iconBundle = AbdoCatalog.source.bundle
    let view = List {
      AppRow(app: wifiQR, action: .get, style: .compact, devicePlatform: .iPhone, iconBundle: iconBundle)
      AppRow(app: tateemi, action: .open, style: .regular, devicePlatform: .iPhone, iconBundle: iconBundle)
      AppRow(app: sajdah, action: .view, style: .regular, devicePlatform: .iPhone, iconBundle: iconBundle)
    }
    .environment(\.locale, Locale(identifier: variant.isArabic ? "ar" : "en"))
    .environment(\.layoutDirection, variant.isArabic ? .rightToLeft : .leftToRight)
    .environment(\.dynamicTypeSize, variant.dynamicTypeSize)

    let config = ViewImageConfig(
      safeArea: UIEdgeInsets(top: 47, left: 0, bottom: 34, right: 0),
      size: CGSize(width: 390, height: 1600),
      traits: UITraitCollection()
    )
    let traits = UITraitCollection(traitsFrom: [
      UITraitCollection(userInterfaceStyle: .light),
      UITraitCollection(preferredContentSizeCategory: variant.contentSizeCategory),
    ])
    assertSnapshot(
      of: view,
      as: .image(layout: .device(config: config), traits: traits),
      named: variant.rawValue
    )
  }

  enum AXVariant: String, CaseIterable, Sendable {
    case ax3English
    case ax3Arabic
    case ax5English
    case ax5Arabic

    var isArabic: Bool {
      self == .ax3Arabic || self == .ax5Arabic
    }

    var dynamicTypeSize: DynamicTypeSize {
      switch self {
      case .ax3English, .ax3Arabic: .accessibility3
      case .ax5English, .ax5Arabic: .accessibility5
      }
    }

    var contentSizeCategory: UIContentSizeCategory {
      switch self {
      case .ax3English, .ax3Arabic: .accessibilityExtraLarge
      case .ax5English, .ax5Arabic: .accessibilityExtraExtraExtraLarge
      }
    }
  }

  enum Variant: String, CaseIterable, Sendable {
    case light, dark, arabic

    var settingsTitle: String {
      self == .arabic ? "الإعدادات" : "Settings"
    }

    func strategy<V: View>(_ config: ViewImageConfig) -> Snapshotting<V, UIImage> {
      let style: UIUserInterfaceStyle = self == .dark ? .dark : .light
      return .image(
        layout: .device(config: config),
        traits: UITraitCollection(userInterfaceStyle: style)
      )
    }

    func apply(to view: some View) -> some View {
      view
        .environment(\.locale, Locale(identifier: self == .arabic ? "ar" : "en"))
        .environment(\.layoutDirection, self == .arabic ? .rightToLeft : .leftToRight)
    }
  }
}
#endif
