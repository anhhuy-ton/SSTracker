import SwiftUI
import UIKit

/// Touch and hold, then drag. A quick swipe that starts on a pin is left to the map.
/// Points are in global coordinates, because the pin itself moves during the drag.
struct PinDragGesture: UIGestureRecognizerRepresentable {
    let onBegan: (CGPoint) -> Void
    let onMoved: (CGPoint) -> Void
    /// `false` when the system interrupted the drag, so the pin should go back.
    let onEnded: (Bool) -> Void

    /// MapKit has its own long press on annotations that begins first and would block this one.
    /// Only that is let through, so the map still can't pan during a drag.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool {
            other is UILongPressGestureRecognizer
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.25
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let point = context.converter.location(in: .global)
        switch recognizer.state {
        case .began: onBegan(point)
        case .changed: onMoved(point)
        case .ended: onEnded(true)
        case .cancelled, .failed: onEnded(false)
        default: break
        }
    }
}
