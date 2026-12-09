import AppKit
import QuartzCore

/// Floating, click-through animated pointer arrow shown at the right edge of the editor
/// when jumping via **Go to Source** from the preview (matches the web app's `.cm-goto-indicator`).
@MainActor
final class GoToSourceIndicatorView: NSView {
    static let indicatorSize = NSSize(width: 45, height: 28)
    static let tipInsetX: CGFloat = (2.5 / 32.0) * 45.0
    static let animationDuration: CFTimeInterval = 3.0

    private static weak var activeIndicator: GoToSourceIndicatorView?

    private let arrowLayer = CAShapeLayer()
    private var cleanupWorkItem: DispatchWorkItem?

    override var isFlipped: Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        setupLayers()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupLayers() {
        guard let rootLayer = layer else { return }
        rootLayer.masksToBounds = false
        rootLayer.shadowColor = NSColor.black.cgColor
        rootLayer.shadowOpacity = 0.45
        rootLayer.shadowRadius = 5.0
        rootLayer.shadowOffset = CGSize(width: 0, height: -3.0)

        let sx: CGFloat = Self.indicatorSize.width / 32.0
        let sy: CGFloat = Self.indicatorSize.height / 20.0

        // SVG path: M2.5 10 L10.5 3.5 H26.5 C28.4 3.5 30 5.1 30 7 V13 C30 14.9 28.4 16.5 26.5 16.5 H10.5 L2.5 10 Z
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 2.5 * sx, y: 10.0 * sy))
        path.addLine(to: CGPoint(x: 10.5 * sx, y: 3.5 * sy))
        path.addLine(to: CGPoint(x: 26.5 * sx, y: 3.5 * sy))
        path.addCurve(
            to: CGPoint(x: 30.0 * sx, y: 7.0 * sy),
            control1: CGPoint(x: 28.4 * sx, y: 3.5 * sy),
            control2: CGPoint(x: 30.0 * sx, y: 5.1 * sy)
        )
        path.addLine(to: CGPoint(x: 30.0 * sx, y: 13.0 * sy))
        path.addCurve(
            to: CGPoint(x: 26.5 * sx, y: 16.5 * sy),
            control1: CGPoint(x: 30.0 * sx, y: 14.9 * sy),
            control2: CGPoint(x: 28.4 * sx, y: 16.5 * sy)
        )
        path.addLine(to: CGPoint(x: 10.5 * sx, y: 16.5 * sy))
        path.closeSubpath()

        arrowLayer.path = path
        arrowLayer.bounds = CGRect(origin: .zero, size: Self.indicatorSize)
        arrowLayer.position = CGPoint(x: Self.indicatorSize.width / 2, y: Self.indicatorSize.height / 2)
        arrowLayer.fillColor = NSColor.white.cgColor
        arrowLayer.strokeColor = NSColor.black.cgColor
        arrowLayer.lineWidth = 2.2 * sx
        arrowLayer.lineJoin = .round
        rootLayer.addSublayer(arrowLayer)
    }

    /// Shows the animated indicator straddling the right edge of `editorFrameInHost`
    /// at the vertical center of `lineRectInHost`.
    @discardableResult
    static func show(
        in hostView: NSView,
        editorFrameInHost: NSRect,
        lineRectInHost: NSRect
    ) -> GoToSourceIndicatorView {
        dismissActive()

        let size = indicatorSize
        let x = round(editorFrameInHost.maxX - tipInsetX)
        let rawY = lineRectInHost.midY - size.height / 2
        let clampedY = round(min(max(hostView.bounds.minY + 4, rawY), hostView.bounds.maxY - size.height - 4))
        let frame = NSRect(x: x, y: clampedY, width: size.width, height: size.height)

        let indicator = GoToSourceIndicatorView(frame: frame)
        hostView.addSubview(indicator, positioned: .above, relativeTo: nil)
        activeIndicator = indicator
        indicator.startAnimations()
        return indicator
    }

    static func dismissActive() {
        activeIndicator?.dismiss()
        activeIndicator = nil
    }

    private func startAnimations() {
        guard let rootLayer = layer else { return }
        let duration = Self.animationDuration

        // Center anchorPoint so scale animates around the indicator's midpoint
        let oldFrame = rootLayer.frame
        rootLayer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        rootLayer.frame = oldFrame

        // 1. Fade + scale envelope (matches @keyframes cm-goto-fade)
        let opacityAnim = CAKeyframeAnimation(keyPath: "opacity")
        opacityAnim.values = [0.0, 1.0, 1.0, 0.0]
        opacityAnim.keyTimes = [0.0, 0.08, 0.88, 1.0]
        opacityAnim.duration = duration
        opacityAnim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        opacityAnim.fillMode = .forwards
        opacityAnim.isRemovedOnCompletion = false

        let scaleAnim = CAKeyframeAnimation(keyPath: "transform.scale")
        scaleAnim.values = [0.86, 1.0, 1.0, 0.92]
        scaleAnim.keyTimes = [0.0, 0.08, 0.88, 1.0]
        scaleAnim.duration = duration
        scaleAnim.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        scaleAnim.fillMode = .forwards
        scaleAnim.isRemovedOnCompletion = false

        let group = CAAnimationGroup()
        group.animations = [opacityAnim, scaleAnim]
        group.duration = duration
        group.fillMode = .forwards
        group.isRemovedOnCompletion = false
        rootLayer.add(group, forKey: "cm-goto-fade")

        // 2. Circular orbit (matches @keyframes cm-goto-circle: 2 full revolutions, radius 2.5pt)
        let center = CGPoint(x: Self.indicatorSize.width / 2, y: Self.indicatorSize.height / 2)
        let radius: CGFloat = 2.5
        let orbitPath = CGMutablePath()
        orbitPath.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)

        let orbitAnim = CAKeyframeAnimation(keyPath: "position")
        orbitAnim.path = orbitPath
        orbitAnim.duration = duration / 2.0
        orbitAnim.repeatCount = 2
        orbitAnim.calculationMode = .paced
        orbitAnim.timingFunction = CAMediaTimingFunction(name: .linear)
        arrowLayer.add(orbitAnim, forKey: "cm-goto-circle")

        let workItem = DispatchWorkItem { [weak self] in
            self?.dismiss()
        }
        cleanupWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + duration + 0.15, execute: workItem)
    }

    func dismiss() {
        cleanupWorkItem?.cancel()
        cleanupWorkItem = nil
        layer?.removeAllAnimations()
        arrowLayer.removeAllAnimations()
        removeFromSuperview()
        if Self.activeIndicator === self {
            Self.activeIndicator = nil
        }
    }
}
