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

  static let shared = StoreProductPresenter()

  private let dependencies: Dependencies
  private var isPresenting = false
  private weak var activeController: SKStoreProductViewController?

  private var hasActivePresentation: Bool {
    guard let controller = activeController else { return false }
    return dependencies.isControllerPresented(controller)
  }

  override convenience init() {
    self.init(dependencies: .live)
  }

  init(dependencies: Dependencies) {
    self.dependencies = dependencies
    super.init()
  }

  func present(appID: Int, campaignToken: String, providerToken: String?) async {
    guard !Task.isCancelled, !isPresenting, !hasActivePresentation else { return }

    let webURL = URL(string: "https://apps.apple.com/app/id\(appID)")!
    guard let presenter = dependencies.topViewController() else {
      isPresenting = true
      defer { isPresenting = false }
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

    isPresenting = true
    defer { isPresenting = false }

    // Present first, so that the sheet appears at once and shows a spinner while the page loads.
    let controller = dependencies.makeController()
    controller.delegate = self
    activeController = controller
    dependencies.presentController(presenter, controller)
    let didAttach = dependencies.isControllerPresented(controller)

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
        dismissIfActive(controller, didAttach: didAttach)
      }
    } catch is CancellationError {
      dismissIfActive(controller, didAttach: didAttach)
    } catch {
      if Task.isCancelled {
        dismissIfActive(controller, didAttach: didAttach)
        return
      }
      let wasDismissedByUser =
        activeController !== controller
        || (didAttach && !dependencies.isControllerPresented(controller))
      if wasDismissedByUser {
        if activeController === controller {
          activeController = nil
        }
        return
      }
      // The sheet cannot show some pages, for example an Apple TV app on iPhone. Use the web page.
      activeController = nil
      dependencies.dismissController(controller)
      await dependencies.openURL(webURL)
    }
  }

  nonisolated func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {
    // StoreKit calls this delegate method on the main thread.
    MainActor.assumeIsolated {
      if activeController === viewController {
        activeController = nil
      }
      dependencies.dismissController(viewController)
    }
  }

  private func dismissIfActive(_ controller: SKStoreProductViewController, didAttach: Bool) {
    guard activeController === controller else { return }
    activeController = nil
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
