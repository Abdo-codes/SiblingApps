#if !os(tvOS)
import Foundation
@testable import SiblingApps
import StoreKit
import Testing
import UIKit

@MainActor
struct StoreProductPresenterTests {
  @Test func concurrentDoubleTapWhileLoadingPresentsOnce() async {
    let root = StubViewController()
    var presentCount = 0
    var loadCount = 0
    var openedURLs: [URL] = []
    var loadEntered: CheckedContinuation<Void, Never>?
    var loadGate: CheckedContinuation<Void, Error>?

    let presenter = StoreProductPresenter(
      dependencies: StoreProductPresenter.Dependencies(
        topViewController: { root },
        makeController: { SKStoreProductViewController() },
        presentController: { _, _ in presentCount += 1 },
        isControllerPresented: { _ in false },
        loadProduct: { _, _ in
          loadCount += 1
          loadEntered?.resume()
          loadEntered = nil
          try await withCheckedThrowingContinuation { continuation in
            loadGate = continuation
          }
        },
        dismissController: { _ in },
        openURL: { openedURLs.append($0) }
      )
    )

    let firstTap = Task {
      await presenter.present(appID: 1, campaignToken: "more-apps", providerToken: nil)
    }
    await withCheckedContinuation { continuation in
      if loadCount > 0 {
        continuation.resume()
      } else {
        loadEntered = continuation
      }
    }

    await presenter.present(appID: 2, campaignToken: "more-apps", providerToken: nil)
    #expect(presentCount == 1)
    #expect(loadCount == 1)
    #expect(openedURLs.isEmpty)

    loadGate?.resume(returning: ())
    await firstTap.value
    #expect(presentCount == 1)
    #expect(loadCount == 1)
    #expect(openedURLs.isEmpty)
  }

  @Test func blocksTapWhileSheetIsPresentedAndResetsAfterDelegateOrSwipeDown() async {
    let root = StubViewController()
    var controllers: [SKStoreProductViewController] = []
    var presentCount = 0
    var dismissCount = 0
    var isPresented = false

    let presenter = StoreProductPresenter(
      dependencies: StoreProductPresenter.Dependencies(
        topViewController: { root },
        makeController: {
          let controller = SKStoreProductViewController()
          controllers.append(controller)
          return controller
        },
        presentController: { _, _ in
          presentCount += 1
          isPresented = true
        },
        isControllerPresented: { _ in isPresented },
        loadProduct: { _, _ in },
        dismissController: { _ in
          dismissCount += 1
          isPresented = false
        },
        openURL: { _ in }
      )
    )

    await presenter.present(appID: 1, campaignToken: "more-apps", providerToken: nil)
    #expect(presentCount == 1)

    await presenter.present(appID: 2, campaignToken: "more-apps", providerToken: nil)
    #expect(presentCount == 1)

    presenter.productViewControllerDidFinish(controllers[0])
    #expect(dismissCount == 1)

    await presenter.present(appID: 2, campaignToken: "more-apps", providerToken: nil)
    #expect(presentCount == 2)

    isPresented = false
    await presenter.present(appID: 3, campaignToken: "more-apps", providerToken: nil)
    #expect(presentCount == 3)
    #expect(dismissCount == 1)
  }

  @Test func ignoresPresentationWhenTopPresenterIsBusyOrStoreSheet() async {
    let busyPresented = StubViewController()
    busyPresented.stubPresentedViewController = UIViewController()

    let beingPresented = StubViewController()
    beingPresented.stubIsBeingPresented = true

    let beingDismissed = StubViewController()
    beingDismissed.stubIsBeingDismissed = true

    let storeController = SKStoreProductViewController()

    for currentTop in [busyPresented, beingPresented, beingDismissed, storeController] {
      var presentCount = 0
      var openedURLs: [URL] = []

      let presenter = StoreProductPresenter(
        dependencies: StoreProductPresenter.Dependencies(
          topViewController: { currentTop },
          makeController: { SKStoreProductViewController() },
          presentController: { _, _ in presentCount += 1 },
          isControllerPresented: { _ in false },
          loadProduct: { _, _ in },
          dismissController: { _ in },
          openURL: { openedURLs.append($0) }
        )
      )

      await presenter.present(appID: 1, campaignToken: "more-apps", providerToken: nil)
      #expect(presentCount == 0)
      #expect(openedURLs.isEmpty)
    }
  }

  @Test func fallsBackToWebURLWhenNoTopViewControllerAndGuardsConcurrentOpen() async {
    var openedURLs: [URL] = []
    var openEntered: CheckedContinuation<Void, Never>?
    var openGate: CheckedContinuation<Void, Never>?

    let presenter = StoreProductPresenter(
      dependencies: StoreProductPresenter.Dependencies(
        topViewController: { nil },
        makeController: { SKStoreProductViewController() },
        presentController: { _, _ in Issue.record("Should not present without a presenter") },
        isControllerPresented: { _ in false },
        loadProduct: { _, _ in },
        dismissController: { _ in },
        openURL: { url in
          openedURLs.append(url)
          openEntered?.resume()
          openEntered = nil
          await withCheckedContinuation { continuation in
            openGate = continuation
          }
        }
      )
    )

    let firstTap = Task {
      await presenter.present(appID: 42, campaignToken: "more-apps", providerToken: nil)
    }
    await withCheckedContinuation { continuation in
      if !openedURLs.isEmpty {
        continuation.resume()
      } else {
        openEntered = continuation
      }
    }

    await presenter.present(appID: 99, campaignToken: "more-apps", providerToken: nil)
    #expect(openedURLs == [URL(string: "https://apps.apple.com/app/id42?mt=8&ct=more-apps")!])

    openGate?.resume()
    await firstTap.value
    #expect(openedURLs == [URL(string: "https://apps.apple.com/app/id42?mt=8&ct=more-apps")!])
  }

  @Test func loadErrorDismissesActiveSheetAndFallsBackToWebURL() async {
    let root = StubViewController()
    var presentCount = 0
    var dismissCount = 0
    var openedURLs: [URL] = []
    var isPresented = false

    let presenter = StoreProductPresenter(
      dependencies: StoreProductPresenter.Dependencies(
        topViewController: { root },
        makeController: { SKStoreProductViewController() },
        presentController: { _, _ in
          presentCount += 1
          isPresented = true
        },
        isControllerPresented: { _ in isPresented },
        loadProduct: { _, _ in throw TestError.failed },
        dismissController: { _ in
          dismissCount += 1
          isPresented = false
        },
        openURL: { openedURLs.append($0) }
      )
    )

    await presenter.present(appID: 77, campaignToken: "more-apps", providerToken: "118222814")
    #expect(presentCount == 1)
    #expect(dismissCount == 1)
    #expect(openedURLs == [URL(string: "https://apps.apple.com/app/id77?mt=8&ct=more-apps&pt=118222814")!])

    await presenter.present(appID: 78, campaignToken: "more-apps", providerToken: nil)
    #expect(presentCount == 2)
    #expect(dismissCount == 2)
  }

  @Test func loadErrorAfterDelegateFinishOrSwipeDownSkipsWebFallback() async {
    for simulateDelegateFinish in [true, false] {
      let root = StubViewController()
      var controllers: [SKStoreProductViewController] = []
      var dismissCount = 0
      var openedURLs: [URL] = []
      var isPresented = false
      var loadEntered: CheckedContinuation<Void, Never>?
      var loadGate: CheckedContinuation<Void, Error>?

      let presenter = StoreProductPresenter(
        dependencies: StoreProductPresenter.Dependencies(
          topViewController: { root },
          makeController: {
            let controller = SKStoreProductViewController()
            controllers.append(controller)
            return controller
          },
          presentController: { _, _ in isPresented = true },
          isControllerPresented: { _ in isPresented },
          loadProduct: { _, _ in
            loadEntered?.resume()
            loadEntered = nil
            try await withCheckedThrowingContinuation { continuation in
              loadGate = continuation
            }
          },
          dismissController: { _ in
            dismissCount += 1
            isPresented = false
          },
          openURL: { openedURLs.append($0) }
        )
      )

      let tap = Task {
        await presenter.present(appID: 55, campaignToken: "more-apps", providerToken: nil)
      }
      await withCheckedContinuation { continuation in
        if loadGate != nil {
          continuation.resume()
        } else {
          loadEntered = continuation
        }
      }

      if simulateDelegateFinish {
        presenter.productViewControllerDidFinish(controllers[0])
      } else {
        isPresented = false
      }

      loadGate?.resume(throwing: TestError.failed)
      await tap.value

      #expect(openedURLs.isEmpty)
      #expect(dismissCount == (simulateDelegateFinish ? 1 : 0))
    }
  }

  @Test func taskCancellationDismissesActiveSheetWithoutOpeningWebURL() async {
    for throwCancellationError in [true, false] {
      let root = StubViewController()
      var presentCount = 0
      var dismissCount = 0
      var openedURLs: [URL] = []
      var isPresented = false
      var loadEntered: CheckedContinuation<Void, Never>?
      var loadGate: CheckedContinuation<Void, Error>?

      let presenter = StoreProductPresenter(
        dependencies: StoreProductPresenter.Dependencies(
          topViewController: { root },
          makeController: { SKStoreProductViewController() },
          presentController: { _, _ in
            presentCount += 1
            isPresented = true
          },
          isControllerPresented: { _ in isPresented },
          loadProduct: { _, _ in
            loadEntered?.resume()
            loadEntered = nil
            try await withCheckedThrowingContinuation { continuation in
              loadGate = continuation
            }
          },
          dismissController: { _ in
            dismissCount += 1
            isPresented = false
          },
          openURL: { openedURLs.append($0) }
        )
      )

      let tap = Task {
        await presenter.present(appID: 88, campaignToken: "more-apps", providerToken: nil)
      }
      await withCheckedContinuation { continuation in
        if loadGate != nil {
          continuation.resume()
        } else {
          loadEntered = continuation
        }
      }

      tap.cancel()
      if throwCancellationError {
        loadGate?.resume(throwing: CancellationError())
      } else {
        loadGate?.resume(returning: ())
      }
      await tap.value

      #expect(presentCount == 1)
      #expect(dismissCount == 1)
      #expect(openedURLs.isEmpty)

      loadGate = nil
      loadEntered = nil
    }

    let preCancelledRoot = StubViewController()
    var preCancelledPresentCount = 0
    let preCancelledPresenter = StoreProductPresenter(
      dependencies: StoreProductPresenter.Dependencies(
        topViewController: { preCancelledRoot },
        makeController: { SKStoreProductViewController() },
        presentController: { _, _ in preCancelledPresentCount += 1 },
        isControllerPresented: { _ in false },
        loadProduct: { _, _ in },
        dismissController: { _ in },
        openURL: { _ in }
      )
    )
    let cancelledTask = Task {
      await Task.yield()
      await preCancelledPresenter.present(appID: 1, campaignToken: "more-apps", providerToken: nil)
    }
    cancelledTask.cancel()
    await cancelledTask.value
    #expect(preCancelledPresentCount == 0)
  }

  @Test func allowsNewPresentationAfterDelegateDismissWhileLoadIsStillPending() async {
    for staleLoadFails in [false, true] {
      await verifyNewPresentationWhileStaleLoadRemainsPending(
        dismissViaDelegate: true,
        staleLoadFails: staleLoadFails
      )
    }
  }

  @Test func allowsNewPresentationAfterSwipeDownWhileLoadIsStillPending() async {
    for staleLoadFails in [false, true] {
      await verifyNewPresentationWhileStaleLoadRemainsPending(
        dismissViaDelegate: false,
        staleLoadFails: staleLoadFails
      )
    }
  }

  private func verifyNewPresentationWhileStaleLoadRemainsPending(
    dismissViaDelegate: Bool,
    staleLoadFails: Bool
  ) async {
    let root = StubViewController()
    var controllers: [SKStoreProductViewController] = []
    var presentedControllers: Set<ObjectIdentifier> = []
    var presentCount = 0
    var dismissCount = 0
    var loadCount = 0
    var openedURLs: [URL] = []
    var loadEntered: CheckedContinuation<Void, Never>?
    var loadGates: [ObjectIdentifier: CheckedContinuation<Void, Error>] = [:]

    let presenter = StoreProductPresenter(
      dependencies: StoreProductPresenter.Dependencies(
        topViewController: { root },
        makeController: {
          let controller = SKStoreProductViewController()
          controllers.append(controller)
          return controller
        },
        presentController: { _, controller in
          presentCount += 1
          presentedControllers.insert(ObjectIdentifier(controller))
        },
        isControllerPresented: { controller in
          presentedControllers.contains(ObjectIdentifier(controller))
        },
        loadProduct: { controller, _ in
          loadCount += 1
          let key = ObjectIdentifier(controller)
          try await withCheckedThrowingContinuation { continuation in
            loadGates[key] = continuation
            loadEntered?.resume()
            loadEntered = nil
          }
        },
        dismissController: { controller in
          dismissCount += 1
          presentedControllers.remove(ObjectIdentifier(controller))
        },
        openURL: { openedURLs.append($0) }
      )
    )

    let firstTap = Task {
      await presenter.present(appID: 1, campaignToken: "more-apps", providerToken: nil)
    }
    await withCheckedContinuation { continuation in
      if let first = controllers.first, loadGates[ObjectIdentifier(first)] != nil {
        continuation.resume()
      } else {
        loadEntered = continuation
      }
    }
    #expect(presentCount == 1)
    #expect(loadCount == 1)

    let firstController = controllers[0]
    let firstKey = ObjectIdentifier(firstController)
    if dismissViaDelegate {
      presenter.productViewControllerDidFinish(firstController)
    } else {
      presentedControllers.remove(firstKey)
    }

    let secondTap = Task {
      await presenter.present(appID: 2, campaignToken: "more-apps", providerToken: nil)
    }
    await withCheckedContinuation { continuation in
      if controllers.count >= 2, loadGates[ObjectIdentifier(controllers[1])] != nil {
        continuation.resume()
      } else {
        loadEntered = continuation
      }
    }
    #expect(presentCount == 2)
    #expect(loadCount == 2)

    let secondController = controllers[1]
    let secondKey = ObjectIdentifier(secondController)

    if staleLoadFails {
      loadGates.removeValue(forKey: firstKey)?.resume(throwing: TestError.failed)
    } else {
      loadGates.removeValue(forKey: firstKey)?.resume(returning: ())
    }
    await firstTap.value

    #expect(openedURLs.isEmpty)
    #expect(dismissCount == (dismissViaDelegate ? 1 : 0))
    #expect(presentedControllers.contains(secondKey))

    await presenter.present(appID: 3, campaignToken: "more-apps", providerToken: nil)
    #expect(presentCount == 2)
    #expect(loadCount == 2)

    loadGates.removeValue(forKey: secondKey)?.resume(returning: ())
    await secondTap.value
    #expect(openedURLs.isEmpty)
  }
}

private enum TestError: Error {
  case failed
}

@MainActor
private final class StubViewController: UIViewController {
  var stubPresentedViewController: UIViewController?
  var stubIsBeingPresented = false
  var stubIsBeingDismissed = false

  override var presentedViewController: UIViewController? { stubPresentedViewController }
  override var isBeingPresented: Bool { stubIsBeingPresented }
  override var isBeingDismissed: Bool { stubIsBeingDismissed }
}
#endif
