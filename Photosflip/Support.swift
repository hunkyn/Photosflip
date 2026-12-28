import SwiftUI
import UIKit

enum Haptics {
    static func select() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func open() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func page() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

enum Formatters {
    /// Formats a media duration as m:ss or h:mm:ss.
    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(Int(seconds.rounded()), 0)
        if total >= 3600 {
            return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
        }
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    static func items(_ count: Int) -> String {
        "\(count) \(count == 1 ? "item" : "items")"
    }

    static func memories(_ count: Int) -> String {
        "\(count) \(count == 1 ? "memory" : "memories")"
    }
}

// MARK: - Back and dismiss gestures

/// Installs a UIKit gesture recognizer on the view of the page that hosts it.
/// UIKit gestures work over scroll views and page swipes, and they do not
/// block taps. The recognizer is removed when the page goes away.
class GestureInstallerController: UIViewController, UIGestureRecognizerDelegate {
    private var recognizers: [UIGestureRecognizer] = []
    private weak var hostView: UIView?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        view.isUserInteractionEnabled = false
    }

    override func didMove(toParent parent: UIViewController?) {
        super.didMove(toParent: parent)
        if parent == nil {
            detach()
        } else {
            installIfNeeded()
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        installIfNeeded()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        detach()
    }

    /// Subclasses return the recognizers to add to the host view.
    func makeRecognizers() -> [UIGestureRecognizer] { [] }

    private func installIfNeeded() {
        guard recognizers.isEmpty else { return }
        guard let host = parent?.view else { return }
        let items = makeRecognizers()
        guard !items.isEmpty else { return }
        for recognizer in items {
            recognizer.delegate = self
            host.addGestureRecognizer(recognizer)
        }
        recognizers = items
        hostView = host
    }

    func detach() {
        if let hostView {
            for recognizer in recognizers {
                hostView.removeGestureRecognizer(recognizer)
            }
        }
        recognizers = []
        hostView = nil
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

/// Swipe from the left edge of the screen to go back.
final class EdgeSwipeController: GestureInstallerController {
    var onSwipe: (() -> Void)?

    override func makeRecognizers() -> [UIGestureRecognizer] {
        let recognizer = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(handleEdgeSwipe(_:)))
        recognizer.edges = .left
        return [recognizer]
    }

    @objc private func handleEdgeSwipe(_ recognizer: UIScreenEdgePanGestureRecognizer) {
        guard recognizer.state == .ended, let view = recognizer.view else { return }
        let dx = recognizer.translation(in: view).x
        let vx = recognizer.velocity(in: view).x
        if dx > 50 || vx > 600 {
            onSwipe?()
        }
    }
}

/// Swipe down to close. Reports the live distance while the finger moves and
/// the released distance plus a projected end distance on release.
final class SwipeDownController: GestureInstallerController {
    var onChanged: ((CGFloat) -> Void)?
    var onEnded: ((CGFloat, CGFloat) -> Void)?

    override func makeRecognizers() -> [UIGestureRecognizer] {
        let recognizer = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        recognizer.maximumNumberOfTouches = 1
        recognizer.cancelsTouchesInView = false
        return [recognizer]
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return true }
        let velocity = pan.velocity(in: view)
        return velocity.y > 0 && velocity.y > abs(velocity.x) * 1.3
    }

    @objc private func handlePan(_ recognizer: UIPanGestureRecognizer) {
        guard let view = recognizer.view else { return }
        let distance = max(recognizer.translation(in: view).y, 0)
        switch recognizer.state {
        case .changed:
            onChanged?(distance)
        case .ended:
            let velocity = recognizer.velocity(in: view).y
            onEnded?(distance, max(distance + velocity * 0.25, 0))
        case .cancelled, .failed:
            onEnded?(0, 0)
        default:
            break
        }
    }
}

struct EdgeSwipeBack: UIViewControllerRepresentable {
    let action: () -> Void

    final class Coordinator {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> EdgeSwipeController {
        let controller = EdgeSwipeController()
        controller.onSwipe = action
        return controller
    }

    func updateUIViewController(_ controller: EdgeSwipeController, context: Context) {
        controller.onSwipe = action
    }

    static func dismantleUIViewController(_ controller: EdgeSwipeController, coordinator: Coordinator) {
        controller.detach()
    }
}

struct SwipeDownDismiss: UIViewControllerRepresentable {
    let onChanged: (CGFloat) -> Void
    let onEnded: (CGFloat, CGFloat) -> Void

    final class Coordinator {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> SwipeDownController {
        let controller = SwipeDownController()
        controller.onChanged = onChanged
        controller.onEnded = onEnded
        return controller
    }

    func updateUIViewController(_ controller: SwipeDownController, context: Context) {
        controller.onChanged = onChanged
        controller.onEnded = onEnded
    }

    static func dismantleUIViewController(_ controller: SwipeDownController, coordinator: Coordinator) {
        controller.detach()
    }
}

extension View {
    /// Adds a swipe from the left edge of the screen that goes back.
    func edgeSwipeBack(_ action: @escaping () -> Void) -> some View {
        background(EdgeSwipeBack(action: action))
    }
}
