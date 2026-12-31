import Replixa
import SwiftUI
import UIKit

/// Hosts `ReplixaChatView`. For `push` it slides in from the trailing side and
/// can be swiped back from the leading edge, like a navigation push.
final class ReplixaFlutterHostingController: UIHostingController<ReplixaChatView> {
  // `transitioningDelegate` is weak.
  private var slide: ReplixaFlutterSlideTransition?

  func useSlideTransition(rtl: Bool) {
    let transition = ReplixaFlutterSlideTransition(rtl: rtl)
    slide = transition
    transitioningDelegate = transition
    modalPresentationStyle = .overFullScreen
    modalPresentationCapturesStatusBarAppearance = true
    transition.addSwipeBack(to: self)
  }
}

@MainActor
final class ReplixaFlutterSlideTransition: NSObject, UIViewControllerTransitioningDelegate {
  let rtl: Bool
  private var interaction: UIPercentDrivenInteractiveTransition?
  private weak var controller: UIViewController?

  init(rtl: Bool) {
    self.rtl = rtl
  }

  func addSwipeBack(to controller: UIViewController) {
    self.controller = controller
    let swipe = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(swipeBack(_:)))
    swipe.edges = rtl ? .right : .left
    controller.view.addGestureRecognizer(swipe)
  }

  @objc private func swipeBack(_ gesture: UIScreenEdgePanGestureRecognizer) {
    guard let controller, let view = controller.view else { return }
    let direction: CGFloat = rtl ? -1 : 1
    let width = max(view.bounds.width, 1)
    // Measured in the window, because the view itself moves.
    let progress = min(max(gesture.translation(in: view.window).x * direction / width, 0), 1)
    switch gesture.state {
    case .began:
      interaction = UIPercentDrivenInteractiveTransition()
      controller.dismiss(animated: true)
    case .changed:
      interaction?.update(progress)
    case .ended, .cancelled, .failed:
      let velocity = gesture.velocity(in: view.window).x * direction
      if gesture.state == .ended, progress > 0.35 || velocity > 500 {
        interaction?.finish()
      } else {
        interaction?.cancel()
      }
      interaction = nil
    default:
      break
    }
  }

  func animationController(
    forPresented presented: UIViewController,
    presenting: UIViewController,
    source: UIViewController
  ) -> (any UIViewControllerAnimatedTransitioning)? {
    ReplixaFlutterSlideAnimator(presenting: true, rtl: rtl)
  }

  func animationController(
    forDismissed dismissed: UIViewController
  ) -> (any UIViewControllerAnimatedTransitioning)? {
    ReplixaFlutterSlideAnimator(presenting: false, rtl: rtl)
  }

  func interactionControllerForDismissal(
    using animator: any UIViewControllerAnimatedTransitioning
  ) -> (any UIViewControllerInteractiveTransitioning)? {
    interaction
  }
}

@MainActor
private final class ReplixaFlutterSlideAnimator: NSObject, UIViewControllerAnimatedTransitioning {
  private let presenting: Bool
  private let rtl: Bool

  init(presenting: Bool, rtl: Bool) {
    self.presenting = presenting
    self.rtl = rtl
  }

  func transitionDuration(using context: (any UIViewControllerContextTransitioning)?) -> TimeInterval {
    0.35
  }

  func animateTransition(using context: any UIViewControllerContextTransitioning) {
    guard
      let controller = context.viewController(forKey: presenting ? .to : .from),
      let view = controller.view
    else {
      context.completeTransition(false)
      return
    }
    let container = context.containerView
    let width = container.bounds.width
    let offScreen = CGAffineTransform(translationX: rtl ? -width : width, y: 0)
    if presenting {
      view.frame = context.finalFrame(for: controller)
      view.transform = offScreen
      container.addSubview(view)
    }
    // A finger-driven dismissal has to follow the finger linearly.
    let curve: UIView.AnimationOptions = context.isInteractive ? .curveLinear : .curveEaseInOut
    let presenting = self.presenting
    UIView.animate(
      withDuration: transitionDuration(using: context),
      delay: 0,
      options: curve,
      animations: { view.transform = presenting ? .identity : offScreen },
      completion: { _ in
        let cancelled = context.transitionWasCancelled
        if cancelled {
          view.transform = presenting ? offScreen : .identity
        }
        context.completeTransition(!cancelled)
      }
    )
  }
}
