import SwiftUI

/// Group titles that the list, the iPad grid, and the Apple TV grid share.
enum SectionTitles {
  static var thisDevice: Text {
    thisDevice(for: .iPhone)
  }

  static func thisDevice(for devicePlatform: ApplePlatform) -> Text {
    switch devicePlatform {
    case .appleTV: Text("moreApps.group.appleTV", bundle: .module)
    case .mac: Text("moreApps.group.mac", bundle: .module)
    case .iPhone, .iPad: Text("moreApps.group.thisDevice", bundle: .module)
    }
  }

  /// Section title for apps that run on other devices, relative to `devicePlatform`.
  static func otherDevices(_ apps: [CatalogApp], excluding devicePlatform: ApplePlatform = .iPhone) -> Text {
    let platforms = Set(apps.flatMap(\.platforms))
    if devicePlatform == .appleTV {
      let hasIOS = platforms.contains(.iPhone) || platforms.contains(.iPad)
      let hasMac = platforms.contains(.mac)
      switch (hasIOS, hasMac) {
      case (true, false): return Text("moreApps.group.thisDevice", bundle: .module)
      case (false, true): return Text("moreApps.group.mac", bundle: .module)
      default: return Text("moreApps.group.iosAndMac", bundle: .module)
      }
    }
    switch (platforms.contains(.appleTV), platforms.contains(.mac)) {
    case (true, false): return Text("moreApps.group.appleTV", bundle: .module)
    case (false, true): return Text("moreApps.group.mac", bundle: .module)
    default: return Text("moreApps.group.otherDevices", bundle: .module)
    }
  }
}
