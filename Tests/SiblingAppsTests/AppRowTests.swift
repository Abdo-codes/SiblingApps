@testable import SiblingApps
import Testing
import UIKit

@MainActor
struct AppRowTests {
  @Test func subtitleColorStepsUpContrastForIncreaseContrastInLightAndDarkModes() throws {
    let lightNormal = resolvedSubtitleColor(style: .light, contrast: .normal)
    let lightHigh = resolvedSubtitleColor(style: .light, contrast: .high)
    let darkNormal = resolvedSubtitleColor(style: .dark, contrast: .normal)
    let darkHigh = resolvedSubtitleColor(style: .dark, contrast: .high)

    let lightBackground = UIColor.white
    let darkListRowBackground = UIColor(red: 0x1C / 255, green: 0x1C / 255, blue: 0x1E / 255, alpha: 1)
    let darkCardBackground = UIColor(red: 0x24 / 255, green: 0x24 / 255, blue: 0x26 / 255, alpha: 1)

    let lightNormalRatio = try contrastRatio(lightNormal, against: lightBackground)
    let lightHighRatio = try contrastRatio(lightHigh, against: lightBackground)
    let darkNormalRatio = try contrastRatio(darkNormal, against: darkListRowBackground)
    let darkHighRowRatio = try contrastRatio(darkHigh, against: darkListRowBackground)
    let darkHighCardRatio = try contrastRatio(darkHigh, against: darkCardBackground)

    #expect(lightNormalRatio >= 4.5)
    #expect(lightHighRatio >= 7.0)
    #expect(lightHighRatio > lightNormalRatio)

    #expect(darkNormalRatio >= 4.5)
    #expect(darkHighRowRatio >= 7.0)
    #expect(darkHighCardRatio >= 7.0)
    #expect(darkHighRowRatio > darkNormalRatio)
  }

  private func resolvedSubtitleColor(
    style: UIUserInterfaceStyle,
    contrast: UIAccessibilityContrast
  ) -> UIColor {
    let traits = UITraitCollection(traitsFrom: [
      UITraitCollection(userInterfaceStyle: style),
      UITraitCollection(accessibilityContrast: contrast),
    ])
    return AppRow.subtitleUIColor.resolvedColor(with: traits)
  }

  private func contrastRatio(_ lhs: UIColor, against rhs: UIColor) throws -> Double {
    let l1 = try relativeLuminance(of: lhs)
    let l2 = try relativeLuminance(of: rhs)
    return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
  }

  private func relativeLuminance(of color: UIColor) throws -> Double {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0
    let converted = color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    try #require(converted)

    func linearize(_ channel: CGFloat) -> Double {
      let c = Double(channel)
      return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }

    return 0.2126 * linearize(red) + 0.7152 * linearize(green) + 0.0722 * linearize(blue)
  }
}
