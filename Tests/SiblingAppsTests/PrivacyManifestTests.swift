import Foundation
@testable import SiblingApps
import Testing

struct PrivacyManifestTests {
  @Test func privacyManifestDeclaresNoTrackingNoCollectedDataAndNoRequiredReasonAPIs() throws {
    let url = try #require(Bundle.module.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
    let data = try Data(contentsOf: url)
    let plist = try #require(
      PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
    )

    #expect(plist["NSPrivacyTracking"] as? Bool == false)
    #expect((plist["NSPrivacyTrackingDomains"] as? [Any])?.isEmpty == true)
    #expect((plist["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
    #expect((plist["NSPrivacyAccessedAPITypes"] as? [Any])?.isEmpty == true)
  }
}
