#if os(tvOS)
import CoreImage.CIFilterBuiltins
import SwiftUI

/// Full-screen QR code sheet for viewing an iPhone, iPad, or Mac app on the App Store from Apple TV.
struct SiblingAppsQRCodeSheet: View {
  let app: CatalogApp
  let configuration: SiblingAppsConfiguration
  let onDismiss: () -> Void

  @Environment(\.locale) private var locale
  @FocusState private var isDoneFocused: Bool

  var body: some View {
    let url = AppLauncherClient.webAppStoreURL(
      appID: app.id,
      campaignToken: configuration.campaignToken,
      providerToken: configuration.providerToken
    )

    VStack(spacing: 32) {
      VStack(spacing: 16) {
        AppIconView(app: app, size: 112, bundle: configuration.iconBundle)
        Text(app.name.resolved(for: locale))
          .font(.title2.bold())
          .foregroundStyle(.primary)
          .multilineTextAlignment(.center)
        Text(app.subtitle.resolved(for: locale))
          .font(.callout)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
        if let badge = app.secondaryPlatformBadge(for: .appleTV) {
          Label(badge.label, systemImage: badge.systemImage)
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }

      if let image = QRCodeRenderer.shared.image(for: url) {
        Image(decorative: image, scale: 1)
          .interpolation(.none)
          .resizable()
          .scaledToFit()
          .frame(width: 260, height: 260)
          .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
      }

      Text("moreApps.qr.scan", bundle: .module)
        .font(.callout)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: 640)

      Button(action: onDismiss) {
        Text("moreApps.done", bundle: .module)
          .font(.callout.bold())
          .frame(minWidth: 200)
      }
      .focused($isDoneFocused)
    }
    .padding(60)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .onAppear { isDoneFocused = true }
    .onExitCommand { onDismiss() }
  }
}

private final class QRCodeRenderer: @unchecked Sendable {
  static let shared = QRCodeRenderer()
  private let lock = NSLock()
  private let context = CIContext()
  private var cache: [String: CGImage] = [:]

  func image(for url: URL) -> CGImage? {
    let key = url.absoluteString
    if let cached = lock.withLock({ cache[key] }) {
      return cached
    }
    let filter = CIFilter.qrCodeGenerator()
    filter.message = Data(key.utf8)
    filter.correctionLevel = "M"
    guard let code = filter.outputImage else { return nil }
    // Keep a quiet border so iPhone cameras read the QR code reliably.
    let extent = code.extent.insetBy(dx: -4, dy: -4)
    let background = CIImage(color: .white).cropped(to: extent)
    let output = code.composited(over: background).transformed(by: CGAffineTransform(scaleX: 8, y: 8))
    guard let cgImage = context.createCGImage(output, from: output.extent) else { return nil }
    lock.withLock {
      if cache.count >= 16 { cache.removeAll() }
      cache[key] = cgImage
    }
    return cgImage
  }
}
#endif
