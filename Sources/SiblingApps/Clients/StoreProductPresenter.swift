#if !os(tvOS)
import StoreKit
import UIKit

/// Shows an App Store page in a sheet, so that the person stays in the host app.
@MainActor
final class StoreProductPresenter: NSObject, SKStoreProductViewControllerDelegate {
  struct Dependencies {
    var topViewController: @MainActor () -> UIViewController?
    var makeController: @MainActor () -> SKStoreProductViewController
    var presentController: @MainActor (_ presenter: UIViewController, _ controller: SKStoreProductViewController) -> Void
    var isControllerPresented: @MainActor (_ controller: SKStoreProductViewController) -> Bool
    var loadProduct: @MainActor (_ controller: SKStoreProductViewController, _ parameters: [String: Any]) async throws -> Void
    var dismissController: @MainActor (_ controller: SKStoreProductViewController) -> Void
    var openURL: @MainActor (URL) async -> Void

    static let live = Self(
      topViewController: { StoreProductPresenter.topViewController() },
      makeController: { SKStoreProductViewController() },
      presentController: { presenter, controller in
        presenter.present(controller, animated: true)
      },
      isControllerPresented: { controller in
        (controller.presentingViewController != nil || controller.isBeingPresented)
          && !controller.isBeingDismissed
      },
      loadProduct: { controller, parameters in
        try await controller.loadProduct(withParameters: parameters)
      },
      dismissController: { controller in
        controller.dismiss(animated: true)
      },
      openURL: { url in
        _ = await UIApplication.shared.open(url)
      }
    )
  }

  private struct ActivePresentation {
    let id: UUID
    weak var controller: SKStoreProductViewController?
    var didAttach: Bool
    var isLoading: Bool
  }

  static let shared = StoreProductPresenter()

  private let dependencies: Dependencies
  private var isOpeningWebURL = false
  private var activePresentation: ActivePresentation?

  private var isBusy: Bool {
    if isOpeningWebURL { return true }
    guard let active = activePresentation, let controller = active.controller else {
      return false
    }
    if active.didAttach {
      return dependencies.isControllerPresented(controller)
    }
    return active.isLoading
  }

  override convenience init() {
    self.init(dependencies: .live)
  }

  init(dependencies: Dependencies) {
    self.dependencies = dependencies
    super.init()
  }

  func present(appID: Int, campaignToken: String, providerToken: String?) async {
    guard !Task.isCancelled, !isBusy else { return }

    let webURL = AppLauncherClient.webAppStoreURL(
      appID: appID,
      campaignToken: campaignToken,
      providerToken: providerToken
    )
    guard let presenter = dependencies.topViewController() else {
      isOpeningWebURL = true
      defer { isOpeningWebURL = false }
      await dependencies.openURL(webURL)
      return
    }

    guard
      !(presenter is SKStoreProductViewController),
      presenter.presentedViewController == nil,
      !presenter.isBeingPresented,
      !presenter.isBeingDismissed
    else {
      return
    }

    // Present first, so that the sheet appears at once and shows a spinner while the page loads.
    let controller = dependencies.makeController()
    controller.delegate = self
    let presentationID = UUID()
    activePresentation = ActivePresentation(
      id: presentationID,
      controller: controller,
      didAttach: false,
      isLoading: true
    )
    dependencies.presentController(presenter, controller)
    let didAttach = dependencies.isControllerPresented(controller)
    if activePresentation?.id == presentationID {
      activePresentation?.didAttach = didAttach
    }

    defer {
      if activePresentation?.id == presentationID {
        activePresentation?.isLoading = false
      }
    }

    var parameters: [String: Any] = [
      SKStoreProductParameterITunesItemIdentifier: NSNumber(value: appID),
      SKStoreProductParameterCampaignToken: campaignToken,
    ]
    if let providerToken {
      parameters[SKStoreProductParameterProviderToken] = providerToken
    }
    do {
      try await dependencies.loadProduct(controller, parameters)
      if Task.isCancelled {
        dismissIfActive(presentationID: presentationID, controller: controller, didAttach: didAttach)
      }
    } catch is CancellationError {
      dismissIfActive(presentationID: presentationID, controller: controller, didAttach: didAttach)
    } catch {
      if Task.isCancelled {
        dismissIfActive(presentationID: presentationID, controller: controller, didAttach: didAttach)
        return
      }
      guard activePresentation?.id == presentationID else { return }
      if didAttach && !dependencies.isControllerPresented(controller) {
        activePresentation = nil
        return
      }
      // The sheet cannot show some pages, for example an Apple TV app on iPhone. Use the web page.
      activePresentation = nil
      dependencies.dismissController(controller)
      isOpeningWebURL = true
      defer { isOpeningWebURL = false }
      await dependencies.openURL(webURL)
    }
  }

  nonisolated func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {
    // StoreKit calls this delegate method on the main thread.
    MainActor.assumeIsolated {
      if activePresentation?.controller === viewController {
        activePresentation = nil
      }
      dependencies.dismissController(viewController)
    }
  }

  private func dismissIfActive(
    presentationID: UUID,
    controller: SKStoreProductViewController,
    didAttach: Bool
  ) {
    guard activePresentation?.id == presentationID else { return }
    activePresentation = nil
    if !didAttach || dependencies.isControllerPresented(controller) {
      dependencies.dismissController(controller)
    }
  }

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    var top = scene?.keyWindow?.rootViewController
    while let presented = top?.presentedViewController, !presented.isBeingDismissed {
      top = presented
    }
    return top
  }
}
#endif
