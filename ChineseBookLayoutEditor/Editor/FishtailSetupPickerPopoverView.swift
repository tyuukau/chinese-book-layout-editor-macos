import AppKit
import QuartzCore

// MARK: - Native CoreSVG Image Helper

enum FishtailSVGImageBuilder {
    static func makeImage(
        from geom: FishtailPreviewGeometry,
        flipped: Bool,
        width: CGFloat,
        color: NSColor? = nil
    ) -> NSImage? {
        let scale = width / 6.0
        let height = max(1.0, CGFloat(geom.viewHeight) * scale)
        let hex = color.map(hexString(for:)) ?? "#000000"
        let transform = flipped
            ? "translate(0 \(-geom.viewMinY))"
            : "translate(0 \(geom.viewMaxY)) scale(1 -1)"
        let svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"\(width)\" height=\"\(height)\" viewBox=\"0 0 6 \(geom.viewHeight)\"><g color=\"\(hex)\" stroke-width=\"\(geom.strokeWidth)\" transform=\"\(transform)\">\(geom.markup)</g></svg>"
        guard let image = svg.data(using: .utf8).flatMap({ NSImage(data: $0) }) else { return nil }
        if color == nil { image.isTemplate = true }
        return image
    }

    private static func hexString(for color: NSColor) -> String {
        let c = color.usingColorSpace(.sRGB) ?? color
        let r = Int(round(max(0, min(1, c.redComponent)) * 255))
        let g = Int(round(max(0, min(1, c.greenComponent)) * 255))
        let b = Int(round(max(0, min(1, c.blueComponent)) * 255))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}

// MARK: - Shape, Cutout & Preset Metadata

private struct FishtailShapeMeta {
    let id: String
    let high: Double
    let low: Double
    let mid: Double?
    var supportsDecorations: Bool { id != "crown" && id != "vase" }
}

private let fishtailShapes: [FishtailShapeMeta] = [
    FishtailShapeMeta(id: "plain", high: 0.50, low: 1.0 / 6.0, mid: nil),
    FishtailShapeMeta(id: "concave", high: 0.50, low: 1.0 / 6.0, mid: nil),
    FishtailShapeMeta(id: "convex", high: 0.50, low: 1.0 / 6.0, mid: nil),
    FishtailShapeMeta(id: "crown", high: 2.9 / 6.0, low: 1.0 / 6.0, mid: 2.06 / 6.0),
    FishtailShapeMeta(id: "vase", high: 4.1 / 6.0, low: 0.85 / 6.0, mid: 2.35 / 6.0),
    FishtailShapeMeta(id: "flower", high: 2.5605 / 6.0, low: 0.558 / 6.0, mid: 1.4225 / 6.0),
    FishtailShapeMeta(id: "flower-concave", high: 2.88 / 6.0, low: 0.7 / 6.0, mid: 1.66 / 6.0),
]

private struct FishtailCutoutMeta {
    let id: String
    let label: String
    let hollowOnly: Bool
}

private let fishtailCutouts: [FishtailCutoutMeta] = [
    FishtailCutoutMeta(id: "none", label: "None", hollowOnly: false),
    FishtailCutoutMeta(id: "petal", label: "Petal", hollowOnly: false),
    FishtailCutoutMeta(id: "circles", label: "3 Circles", hollowOnly: false),
    FishtailCutoutMeta(id: "circle", label: "Circle", hollowOnly: false),
    FishtailCutoutMeta(id: "corner-arc", label: "Corner Arc", hollowOnly: true),
    FishtailCutoutMeta(id: "arc", label: "Arc", hollowOnly: true),
]

private struct FishtailQuickPreset {
    let id: String
    let label: String
    let defaultName: String
    let shape: String
    let fill: String
    let cutout: String
    let topLine: Bool
    let bottomLine: Bool
    let lowOverride: Double?
}

private let fishtailPresets: [FishtailQuickPreset] = [
    FishtailQuickPreset(id: "black", label: "black", defaultName: "my-black", shape: "plain", fill: "solid", cutout: "none", topLine: false, bottomLine: true, lowOverride: nil),
    FishtailQuickPreset(id: "white", label: "white", defaultName: "my-white", shape: "plain", fill: "none", cutout: "none", topLine: false, bottomLine: true, lowOverride: nil),
    FishtailQuickPreset(id: "flower", label: "flower", defaultName: "my-flower", shape: "flower", fill: "solid", cutout: "petal", topLine: true, bottomLine: true, lowOverride: nil),
    FishtailQuickPreset(id: "crown", label: "crown", defaultName: "my-crown", shape: "crown", fill: "solid", cutout: "none", topLine: true, bottomLine: true, lowOverride: nil),
    FishtailQuickPreset(id: "vase", label: "vase", defaultName: "my-vase", shape: "vase", fill: "none", cutout: "none", topLine: true, bottomLine: true, lowOverride: nil),
    FishtailQuickPreset(id: "split", label: "split", defaultName: "split-tail", shape: "plain", fill: "solid", cutout: "none", topLine: false, bottomLine: true, lowOverride: 0.0),
]

private let defaultTopCircleRadius: Double = 0.55 / 6.0
private let defaultTopCircleHeight: Double = 0.6 / 6.0

// MARK: - AppKit Layout Helpers

@MainActor
private func pinEdges(_ child: NSView, to parent: NSView, insets: NSEdgeInsets = NSEdgeInsets()) {
    child.translatesAutoresizingMaskIntoConstraints = false
    parent.addSubview(child)
    NSLayoutConstraint.activate([
        child.topAnchor.constraint(equalTo: parent.topAnchor, constant: insets.top),
        child.leadingAnchor.constraint(equalTo: parent.leadingAnchor, constant: insets.left),
        child.trailingAnchor.constraint(equalTo: parent.trailingAnchor, constant: -insets.right),
        child.bottomAnchor.constraint(equalTo: parent.bottomAnchor, constant: -insets.bottom),
    ])
}

@MainActor
private func vStack(
    _ views: [NSView],
    spacing: CGFloat,
    edgeInsets: NSEdgeInsets = NSEdgeInsets(),
    fillWidth: Bool = true
) -> NSStackView {
    let stack = NSStackView(views: views)
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = spacing
    stack.edgeInsets = edgeInsets
    stack.translatesAutoresizingMaskIntoConstraints = false
    if fillWidth {
        let insetW = -(edgeInsets.left + edgeInsets.right)
        for child in views {
            child.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: insetW).isActive = true
        }
    }
    return stack
}

@MainActor
private func hStack(
    _ views: [NSView],
    spacing: CGFloat = 0,
    alignment: NSLayoutConstraint.Attribute = .centerY
) -> NSStackView {
    let stack = NSStackView(views: views)
    stack.orientation = .horizontal
    stack.alignment = alignment
    stack.spacing = spacing
    stack.translatesAutoresizingMaskIntoConstraints = false
    return stack
}

@MainActor
private func makeEqualGrid(
    _ rows: [[NSView]],
    rowSpacing: CGFloat = 0,
    colSpacing: CGFloat = 4,
    yPlacement: NSGridCell.Placement = .fill
) -> NSGridView {
    let grid = NSGridView(views: rows)
    grid.rowSpacing = rowSpacing
    grid.columnSpacing = colSpacing
    grid.xPlacement = .fill
    grid.yPlacement = yPlacement
    grid.translatesAutoresizingMaskIntoConstraints = false
    if grid.numberOfRows > 0, grid.numberOfColumns > 1,
       let first = grid.cell(atColumnIndex: 0, rowIndex: 0).contentView {
        first.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        for col in 1..<grid.numberOfColumns {
            if let view = grid.cell(atColumnIndex: col, rowIndex: 0).contentView {
                view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
                view.widthAnchor.constraint(equalTo: first.widthAnchor).isActive = true
            }
        }
    }
    return grid
}

// MARK: - Preloaded Thumbnail & Default Preview Cache

@MainActor
final class FishtailPreviewCache {
    static let shared = FishtailPreviewCache()

    private(set) var shapeThumbnailImages: [String: NSImage] = [:]
    private(set) var defaultPreview: FishtailPreviewGeometry?
    private var preloadTask: Task<Void, Never>?

    private init() {}

    func preloadIfNeeded() {
        guard preloadTask == nil else { return }
        preloadTask = Task(priority: .utility) { [weak self] in
            guard let self else { return }
            let defaultSpec = FishtailSetupSpec(
                shape: "flower", fill: "solid", cutout: "petal",
                topLine: true, bottomLine: true, topGap: 1.0, bottomGap: 1.0,
                high: 2.5605 / 6.0, low: 0.558 / 6.0, mid: 1.4225 / 6.0, topCircle: nil
            )
            if self.defaultPreview == nil,
               let geom = try? await WoodblockJSEngine.shared.renderFishtailPreview(spec: defaultSpec) {
                self.defaultPreview = geom
            }
            for meta in fishtailShapes where self.shapeThumbnailImages[meta.id] == nil {
                let spec = FishtailSetupSpec(
                    shape: meta.id, fill: "solid", cutout: "none",
                    topLine: false, bottomLine: false, topGap: 1.0, bottomGap: 1.0,
                    high: meta.high, low: meta.low, mid: meta.mid, topCircle: nil
                )
                if let geom = try? await WoodblockJSEngine.shared.renderFishtailPreview(spec: spec, banxinWidth: 22, dividerStrokeWidth: 0.8),
                   let img = FishtailSVGImageBuilder.makeImage(from: geom, flipped: false, width: 22) {
                    self.shapeThumbnailImages[meta.id] = img
                }
            }
        }
    }

    func ensureLoaded() async -> ([String: NSImage], FishtailPreviewGeometry?) {
        preloadIfNeeded()
        await preloadTask?.value
        return (shapeThumbnailImages, defaultPreview)
    }
}

// MARK: - Native AppKit Helper Views

private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

private final class FishtailDocumentNSView: NSView {
    static let colW: CGFloat = 34
    static let colH: CGFloat = colW * 4.0 // 136pt = 4 × banxin.width
    static let colGap: CGFloat = 20
    static let naturalSize = NSSize(width: colW * 2 + colGap + 40, height: colH + 22)

    var geometry: FishtailPreviewGeometry? {
        didSet { if geometry != oldValue { needsDisplay = true } }
    }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.saveGState()
        defer { ctx.restoreGState() }

        let colW = Self.colW, colH = Self.colH, colGap = Self.colGap
        let leftX = (bounds.width - (colW * 2 + colGap)) / 2
        let rightX = leftX + colW + colGap
        let railTop: CGFloat = 4, railBot: CGFloat = railTop + colH

        ctx.setStrokeColor(NSColor.labelColor.withAlphaComponent(0.32).cgColor)
        ctx.setLineWidth(1.0)
        for colX in [leftX, rightX] {
            ctx.move(to: CGPoint(x: colX, y: railTop))
            ctx.addLine(to: CGPoint(x: colX, y: railBot))
            ctx.move(to: CGPoint(x: colX + colW, y: railTop))
            ctx.addLine(to: CGPoint(x: colX + colW, y: railBot))
        }
        ctx.strokePath()

        if let geom = geometry {
            let tailH = CGFloat(geom.viewHeight) * (colW / 6.0)
            let pad: CGFloat = 6
            for (x, y, flipped) in [(leftX, railTop + pad, false), (rightX, railBot - pad - tailH, true)] {
                FishtailSVGImageBuilder.makeImage(from: geom, flipped: flipped, width: colW, color: .labelColor)?
                    .draw(in: NSRect(x: x, y: y, width: colW, height: tailH), from: .zero, operation: .sourceOver, fraction: 1.0, respectFlipped: true, hints: nil)
            }
        }

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 9.5),
            .foregroundColor: NSColor.secondaryLabelColor,
        ]
        for (title, centerX) in [("Top", leftX + colW / 2), ("Bottom", rightX + colW / 2)] {
            let str = NSAttributedString(string: title, attributes: attrs)
            str.draw(at: NSPoint(x: centerX - str.size().width / 2, y: railBot + 4))
        }
    }
}

@MainActor
private final class NumericSliderControl: NSView, NSTextFieldDelegate {
    private let sliderRange: ClosedRange<Double>
    private let validRange: ClosedRange<Double>
    private let step: Double
    private let onChange: (Double) -> Void

    private let textField = NSTextField()
    private let slider = NSSlider()
    private var isEditingText = false

    var value: Double = 0 {
        didSet { syncUI() }
    }

    init(
        label: String,
        initialValue: Double,
        sliderRange: ClosedRange<Double>,
        validRange: ClosedRange<Double>,
        step: Double,
        decimals: Int,
        showsZeroButton: Bool = false,
        onChange: @escaping (Double) -> Void
    ) {
        self.sliderRange = sliderRange
        self.validRange = validRange
        self.step = step
        self.onChange = onChange
        self.value = initialValue
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        let labelField = NSTextField(labelWithString: label)
        labelField.font = .systemFont(ofSize: 11)
        labelField.textColor = .secondaryLabelColor
        labelField.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.usesGroupingSeparator = false
        formatter.minimum = NSNumber(value: validRange.lowerBound)
        formatter.maximum = NSNumber(value: validRange.upperBound)
        formatter.minimumFractionDigits = decimals
        formatter.maximumFractionDigits = decimals

        textField.formatter = formatter
        textField.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        textField.alignment = .right
        textField.bezelStyle = .roundedBezel
        textField.controlSize = .mini
        textField.delegate = self
        textField.translatesAutoresizingMaskIntoConstraints = false
        textField.widthAnchor.constraint(equalToConstant: 50).isActive = true

        var topViews: [NSView] = [labelField]
        if showsZeroButton {
            let zeroBtn = NSButton(title: "0", target: self, action: #selector(handleZeroClick))
            zeroBtn.bezelStyle = .rounded
            zeroBtn.controlSize = .mini
            zeroBtn.toolTip = "Set low = 0 (split)"
            topViews.append(zeroBtn)
        }
        topViews.append(textField)

        slider.minValue = sliderRange.lowerBound
        slider.maxValue = sliderRange.upperBound
        slider.controlSize = .mini
        slider.target = self
        slider.action = #selector(handleSliderChanged)
        slider.isContinuous = true

        pinEdges(vStack([hStack(topViews, spacing: 4), slider], spacing: 3), to: self)
        syncUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    private func clamp(_ v: Double) -> Double {
        min(validRange.upperBound, max(validRange.lowerBound, v))
    }

    private func syncUI() {
        slider.doubleValue = min(sliderRange.upperBound, max(sliderRange.lowerBound, value))
        if !isEditingText { textField.doubleValue = value }
    }

    @objc private func handleSliderChanged() {
        let clamped = clamp((slider.doubleValue / step).rounded() * step)
        value = clamped
        textField.doubleValue = clamped
        onChange(clamped)
    }

    @objc private func handleZeroClick() {
        value = 0
        textField.doubleValue = 0
        onChange(0)
    }

    func controlTextDidBeginEditing(_ obj: Notification) { isEditingText = true }

    func controlTextDidChange(_ obj: Notification) {
        if let parsed = Double(textField.stringValue.trimmingCharacters(in: .whitespaces)) {
            let clamped = clamp(parsed)
            if abs(clamped - value) > 1e-6 {
                value = clamped
                onChange(clamped)
            }
        }
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        isEditingText = false
        let clamped = clamp(textField.doubleValue)
        value = clamped
        textField.doubleValue = clamped
        onChange(clamped)
    }
}

// MARK: - Pure AppKit Fishtail Setup Popover Controller

@MainActor
final class FishtailSetupPopoverController: NSViewController, NSTextFieldDelegate {
    static let popoverWidth: CGFloat = 392

    private let targetFileNameProvider: @MainActor @Sendable () async -> String?
    private let onAddFishtail: (FishtailSetupEntryRequest) -> Void
    private let onPreferredHeightChange: (CGFloat, Bool) -> Void
    private let onDismiss: () -> Void

    // Model state
    private var shape = "flower"
    private var fill = "solid"
    private var cutout = "petal"
    private var topLine = true
    private var bottomLine = true
    private var topCircle = false
    private var topGap = 1.0
    private var bottomGap = 1.0
    private var high = 2.5605 / 6.0
    private var low = 0.558 / 6.0
    private var mid = 1.4225 / 6.0
    private var tcRadius = defaultTopCircleRadius
    private var tcHeight = defaultTopCircleHeight
    private var tailName = "my-flower"
    private var isFineTuneExpanded = false

    private var previewGeometry: FishtailPreviewGeometry?
    private var previewTask: Task<Void, Never>?
    private var initTask: Task<Void, Never>?
    nonisolated(unsafe) private var magnifyObserver: NSObjectProtocol?

    // UI references
    private let headerHeight: CGFloat = 34
    private let footerHeight: CGFloat = 38
    private var contentStack: NSStackView!
    private var zoomOutButton: NSButton!
    private var zoomResetButton: NSButton!
    private var zoomInButton: NSButton!
    private var previewScrollView: NSScrollView!
    private var previewDocView: FishtailDocumentNSView!
    private var shapeValueLabel: NSTextField!
    private var shapeButtons: [String: NSButton] = [:]
    private var fillSegment: NSSegmentedControl!
    private var decorationsSegment: NSSegmentedControl!
    private var cutoutHintLabel: NSTextField!
    private var cutoutButtons: [String: NSButton] = [:]
    private var fineTuneDisclosure: NSButton!
    private var fineTuneBodyStack: NSStackView!
    private var fineTuneGrid: NSGridView!
    private var sliderBindings: [(NumericSliderControl, KeyPath<FishtailSetupPopoverController, Double>)] = []
    private var nameField: NSTextField!
    private var codePreviewLabel: NSTextField!
    private var targetFileLabel: NSTextField!

    init(
        targetFileNameProvider: @escaping @MainActor @Sendable () async -> String?,
        onAddFishtail: @escaping (FishtailSetupEntryRequest) -> Void,
        onPreferredHeightChange: @escaping (CGFloat, Bool) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.targetFileNameProvider = targetFileNameProvider
        self.onAddFishtail = onAddFishtail
        self.onPreferredHeightChange = onPreferredHeightChange
        self.onDismiss = onDismiss
        self.previewGeometry = FishtailPreviewCache.shared.defaultPreview
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    deinit {
        if let magnifyObserver { NotificationCenter.default.removeObserver(magnifyObserver) }
    }

    private var currentShapeMeta: FishtailShapeMeta {
        fishtailShapes.first(where: { $0.id == shape }) ?? fishtailShapes[0]
    }

    private var currentSpec: FishtailSetupSpec {
        let meta = currentShapeMeta
        let effCutout = (!meta.supportsDecorations || (fill == "solid" && (cutout == "corner-arc" || cutout == "arc"))) ? "none" : cutout
        let tcSpec = (topCircle && meta.supportsDecorations) ? FishtailTopCircleSpec(radius: tcRadius, height: tcHeight) : nil
        return FishtailSetupSpec(
            shape: shape, fill: fill, cutout: effCutout,
            topLine: topLine, bottomLine: bottomLine, topGap: topGap, bottomGap: bottomGap,
            high: high, low: low, mid: meta.mid != nil ? mid : nil, topCircle: tcSpec
        )
    }

    private var formattedCtexPreview: String {
        let props = previewGeometry?.ctexProps ?? ["shape:.\(shape);"]
        let raw = tailName.trimmingCharacters(in: .whitespacesAndNewlines)
        let safeName = raw.isEmpty ? "custom" : raw.replacingOccurrences(of: " ", with: "-")
        let body = props.map { "    \($0)" }.joined(separator: "\n")
        return "\\setup[fishtail][\n  \(safeName)[\n\(body)\n  ];\n]"
    }

    // MARK: - View Hierarchy

    override func loadView() {
        let root = FlippedView(frame: NSRect(x: 0, y: 0, width: Self.popoverWidth, height: 500))
        root.translatesAutoresizingMaskIntoConstraints = false
        self.view = root

        let header = buildHeaderView()
        let scroll = buildBodyScrollView()
        let footerSep = makeHorizontalSeparator()
        let footer = buildFooterView()
        [header, scroll, footerSep, footer].forEach { root.addSubview($0) }

        NSLayoutConstraint.activate([
            root.widthAnchor.constraint(equalToConstant: Self.popoverWidth),
            header.topAnchor.constraint(equalTo: root.topAnchor),
            header.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: headerHeight),

            scroll.topAnchor.constraint(equalTo: header.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: footerSep.topAnchor),

            footerSep.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            footerSep.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            footerSep.heightAnchor.constraint(equalToConstant: 1),
            footerSep.bottomAnchor.constraint(equalTo: footer.topAnchor),

            footer.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            footer.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            footer.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            footer.heightAnchor.constraint(equalToConstant: footerHeight),
        ])

        syncAllControls(notifyHeight: false)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        initTask = Task { @MainActor [weak self] in
            guard let self else { return }
            if let fileName = await targetFileNameProvider(), !fileName.isEmpty {
                targetFileLabel.stringValue = "Target: \(fileName)"
            }
            if FishtailPreviewCache.shared.shapeThumbnailImages.count < fishtailShapes.count || previewGeometry == nil {
                let (thumbs, defPrev) = await FishtailPreviewCache.shared.ensureLoaded()
                for (id, img) in thumbs { shapeButtons[id]?.image = img }
                if previewGeometry == nil, let defPrev {
                    previewGeometry = defPrev
                    previewDocView.geometry = defPrev
                    updateCodePreview(animated: false)
                }
            }
        }
    }

    override func viewWillDisappear() {
        super.viewWillDisappear()
        previewTask?.cancel()
        initTask?.cancel()
    }

    func computeNaturalHeight() -> CGFloat {
        view.layoutSubtreeIfNeeded()
        contentStack.layoutSubtreeIfNeeded()
        return ceil(headerHeight + contentStack.fittingSize.height + 1 + footerHeight)
    }

    // MARK: - Section Builders

    private func buildHeaderView() -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = NSTextField(labelWithString: "Fishtail Setup")
        titleLabel.font = .systemFont(ofSize: 12, weight: .semibold)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        zoomOutButton = makeZoomIconButton(symbol: "minus.magnifyingglass", toolTip: "Zoom out preview", tag: -1)
        zoomResetButton = NSButton(title: "100%", target: self, action: #selector(handleZoomAction(_:)))
        zoomResetButton.tag = 0
        zoomResetButton.isBordered = false
        zoomResetButton.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
        zoomResetButton.contentTintColor = .secondaryLabelColor
        zoomResetButton.toolTip = "Reset preview zoom to 100%"
        zoomResetButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 34).isActive = true
        zoomInButton = makeZoomIconButton(symbol: "plus.magnifyingglass", toolTip: "Zoom in preview", tag: 1)

        let zoomStack = hStack([zoomOutButton, zoomResetButton, zoomInButton], spacing: 2)
        container.addSubview(titleLabel)
        container.addSubview(zoomStack)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            titleLabel.centerYAnchor.constraint(equalTo: container.centerYAnchor, constant: 1),
            zoomStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10),
            zoomStack.centerYAnchor.constraint(equalTo: container.centerYAnchor, constant: 1),
        ])
        return container
    }

    private func makeZoomIconButton(symbol: String, toolTip: String, tag: Int) -> NSButton {
        let img = NSImage(systemSymbolName: symbol, accessibilityDescription: toolTip)?
            .withSymbolConfiguration(.init(pointSize: 10.5, weight: .regular))
        let btn = NSButton(image: img ?? NSImage(), target: self, action: #selector(handleZoomAction(_:)))
        btn.tag = tag
        btn.isBordered = false
        btn.toolTip = toolTip
        btn.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([btn.widthAnchor.constraint(equalToConstant: 20), btn.heightAnchor.constraint(equalToConstant: 20)])
        return btn
    }

    private func buildBodyScrollView() -> NSScrollView {
        let scroll = NSScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.drawsBackground = false
        scroll.borderType = .noBorder
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = false
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay

        let docContainer = FlippedView()
        docContainer.translatesAutoresizingMaskIntoConstraints = false
        contentStack = vStack([
            buildPreviewStageSection(),
            buildShapeSelectorSection(),
            buildFillAndDecorationsSection(),
            buildCutoutSelectorSection(),
            buildFineTuneSection(),
            buildNameAndCodeSection(),
        ], spacing: 10, edgeInsets: NSEdgeInsets(top: 0, left: 12, bottom: 10, right: 12))

        pinEdges(contentStack, to: docContainer)
        docContainer.widthAnchor.constraint(equalToConstant: Self.popoverWidth).isActive = true
        scroll.documentView = docContainer
        return scroll
    }

    private func buildPreviewStageSection() -> NSView {
        let card = makeCardBox(fillColor: .textBackgroundColor, cornerRadius: 8, margins: NSSize(width: 10, height: 10))
        let natural = FishtailDocumentNSView.naturalSize

        let zoomScroll = NSScrollView()
        zoomScroll.translatesAutoresizingMaskIntoConstraints = false
        zoomScroll.drawsBackground = false
        zoomScroll.borderType = .noBorder
        zoomScroll.allowsMagnification = true
        zoomScroll.minMagnification = 1.0
        zoomScroll.maxMagnification = 3.0
        zoomScroll.magnification = 1.0
        zoomScroll.hasVerticalScroller = true
        zoomScroll.hasHorizontalScroller = true
        zoomScroll.autohidesScrollers = true
        zoomScroll.scrollerStyle = .overlay

        let docView = FishtailDocumentNSView(frame: NSRect(origin: .zero, size: natural))
        docView.geometry = previewGeometry
        zoomScroll.documentView = docView
        previewScrollView = zoomScroll
        previewDocView = docView

        magnifyObserver = NotificationCenter.default.addObserver(
            forName: NSScrollView.didEndLiveMagnifyNotification, object: zoomScroll, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateZoomButtons() }
        }

        let divider = makeHorizontalSeparator()
        let presetsTitle = NSTextField(labelWithString: "Quick Presets")
        presetsTitle.font = .systemFont(ofSize: 10.5, weight: .medium)
        presetsTitle.textColor = .secondaryLabelColor

        let presetRows: [[NSView]] = stride(from: 0, to: fishtailPresets.count, by: 2).map { idx in
            fishtailPresets[idx..<min(idx + 2, fishtailPresets.count)].map { preset in
                let btn = NSButton(title: preset.label, target: self, action: #selector(handlePresetClick(_:)))
                btn.bezelStyle = .rounded
                btn.controlSize = .small
                btn.font = .systemFont(ofSize: 10.5)
                btn.identifier = NSUserInterfaceItemIdentifier(preset.id)
                return btn
            }
        }
        let presetsStack = vStack([presetsTitle, makeEqualGrid(presetRows, rowSpacing: 5, colSpacing: 5)], spacing: 6)

        guard let content = card.contentView else { return card }
        [zoomScroll, divider, presetsStack].forEach { content.addSubview($0) }
        NSLayoutConstraint.activate([
            zoomScroll.topAnchor.constraint(equalTo: content.topAnchor),
            zoomScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            zoomScroll.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            zoomScroll.heightAnchor.constraint(equalToConstant: natural.height),
            zoomScroll.trailingAnchor.constraint(equalTo: divider.leadingAnchor, constant: -10),

            divider.topAnchor.constraint(equalTo: content.topAnchor),
            divider.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            divider.widthAnchor.constraint(equalToConstant: 1),
            divider.trailingAnchor.constraint(equalTo: presetsStack.leadingAnchor, constant: -10),

            presetsStack.topAnchor.constraint(equalTo: content.topAnchor),
            presetsStack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            presetsStack.widthAnchor.constraint(equalToConstant: 136),
        ])
        return card
    }

    private func buildShapeSelectorSection() -> NSView {
        shapeValueLabel = NSTextField(labelWithString: shape)
        shapeValueLabel.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        let header = hStack([makeSectionLabel("Shape"), NSView(), shapeValueLabel])

        let cachedImages = FishtailPreviewCache.shared.shapeThumbnailImages
        let buttons: [NSButton] = fishtailShapes.map { meta in
            let btn = NSButton(image: cachedImages[meta.id] ?? NSImage(), target: self, action: #selector(handleShapeClick(_:)))
            btn.setButtonType(.pushOnPushOff)
            btn.bezelStyle = .recessed
            btn.imagePosition = .imageOnly
            btn.imageScaling = .scaleProportionallyDown
            btn.toolTip = meta.id
            btn.identifier = NSUserInterfaceItemIdentifier(meta.id)
            btn.heightAnchor.constraint(equalToConstant: 32).isActive = true
            shapeButtons[meta.id] = btn
            return btn
        }
        return vStack([header, makeEqualGrid([buttons], colSpacing: 4)], spacing: 5)
    }

    private func buildFillAndDecorationsSection() -> NSView {
        fillSegment = NSSegmentedControl(labels: ["Solid", "Hollow"], trackingMode: .selectOne, target: self, action: #selector(handleFillChanged))
        fillSegment.controlSize = .small
        fillSegment.font = .systemFont(ofSize: 11)
        fillSegment.segmentDistribution = .fillEqually

        decorationsSegment = NSSegmentedControl(labels: ["Top", "Bot", "○"], trackingMode: .selectAny, target: self, action: #selector(handleDecorationsChanged))
        decorationsSegment.controlSize = .small
        decorationsSegment.font = .systemFont(ofSize: 11)
        decorationsSegment.segmentDistribution = .fillEqually
        decorationsSegment.setToolTip("Top contour line (topline)", forSegment: 0)
        decorationsSegment.setToolTip("Bottom straight line (bottomline)", forSegment: 1)
        decorationsSegment.setToolTip("Top hollow circle (topcircle)", forSegment: 2)

        return makeEqualGrid([
            [vStack([makeSectionLabel("Fill"), fillSegment], spacing: 4),
             vStack([makeSectionLabel("Lines & Circle"), decorationsSegment], spacing: 4)]
        ], colSpacing: 10, yPlacement: .top)
    }

    private func buildCutoutSelectorSection() -> NSView {
        cutoutHintLabel = NSTextField(labelWithString: "")
        cutoutHintLabel.font = .systemFont(ofSize: 10)
        cutoutHintLabel.textColor = .secondaryLabelColor
        let header = hStack([makeSectionLabel("Cutout"), NSView(), cutoutHintLabel])

        let rows: [[NSView]] = stride(from: 0, to: fishtailCutouts.count, by: 3).map { idx in
            fishtailCutouts[idx..<min(idx + 3, fishtailCutouts.count)].map { item in
                let btn = NSButton(title: item.label, target: self, action: #selector(handleCutoutClick(_:)))
                btn.setButtonType(.pushOnPushOff)
                btn.bezelStyle = .recessed
                btn.controlSize = .small
                btn.font = .systemFont(ofSize: 11)
                btn.identifier = NSUserInterfaceItemIdentifier(item.id)
                cutoutButtons[item.id] = btn
                return btn
            }
        }
        return vStack([header, makeEqualGrid(rows, rowSpacing: 4, colSpacing: 4)], spacing: 4)
    }

    private func makeSlider(
        _ label: String,
        _ keyPath: ReferenceWritableKeyPath<FishtailSetupPopoverController, Double>,
        slider: ClosedRange<Double>,
        valid: ClosedRange<Double>,
        step: Double,
        decimals: Int,
        zero: Bool = false
    ) -> NumericSliderControl {
        let control = NumericSliderControl(
            label: label,
            initialValue: self[keyPath: keyPath],
            sliderRange: slider,
            validRange: valid,
            step: step,
            decimals: decimals,
            showsZeroButton: zero
        ) { [weak self] newValue in
            self?[keyPath: keyPath] = newValue
            self?.schedulePreviewRefresh()
        }
        sliderBindings.append((control, keyPath))
        return control
    }

    private func buildFineTuneSection() -> NSView {
        let card = makeCardBox(fillColor: .controlBackgroundColor, cornerRadius: 6, margins: NSSize(width: 8, height: 6))

        fineTuneDisclosure = NSButton(title: "", target: self, action: #selector(handleToggleFineTune(_:)))
        fineTuneDisclosure.bezelStyle = .disclosure
        fineTuneDisclosure.setButtonType(.pushOnPushOff)
        fineTuneDisclosure.controlSize = .small
        fineTuneDisclosure.state = isFineTuneExpanded ? .on : .off

        let titleBtn = NSButton(title: "Fine-tune Geometry & Gaps", target: self, action: #selector(handleToggleFineTune(_:)))
        titleBtn.isBordered = false
        titleBtn.font = .systemFont(ofSize: 11, weight: .medium)
        titleBtn.alignment = .left

        fineTuneGrid = makeEqualGrid([
            [makeSlider("topgap", \.topGap, slider: 0.0...3.0, valid: 0.0...10.0, step: 0.1, decimals: 1),
             makeSlider("bottomgap", \.bottomGap, slider: 0.0...3.0, valid: 0.0...10.0, step: 0.1, decimals: 1)],
            [makeSlider("high", \.high, slider: 0.10...3.00, valid: 0.05...3.00, step: 0.01, decimals: 2),
             makeSlider("low", \.low, slider: 0.00...1.50, valid: 0.00...2.50, step: 0.01, decimals: 2, zero: true)],
            [makeSlider("mid", \.mid, slider: 0.05...2.50, valid: 0.02...2.80, step: 0.01, decimals: 2),
             NSGridCell.emptyContentView],
            [makeSlider("circle radius", \.tcRadius, slider: 0.04...0.25, valid: 0.02...1.00, step: 0.01, decimals: 2),
             makeSlider("circle height", \.tcHeight, slider: 0.00...0.50, valid: 0.00...2.00, step: 0.01, decimals: 2)],
        ], rowSpacing: 8, colSpacing: 10, yPlacement: .top)

        let resetBtn = NSButton(title: "Reset defaults", target: self, action: #selector(handleResetDefaults))
        resetBtn.isBordered = false
        resetBtn.font = .systemFont(ofSize: 11)
        resetBtn.contentTintColor = .linkColor

        fineTuneBodyStack = vStack([fineTuneGrid, hStack([NSView(), resetBtn])], spacing: 6)
        fineTuneBodyStack.isHidden = !isFineTuneExpanded

        if let content = card.contentView {
            pinEdges(vStack([hStack([fineTuneDisclosure, titleBtn, NSView()], spacing: 4), fineTuneBodyStack], spacing: 6), to: content)
        }
        return card
    }

    private func buildNameAndCodeSection() -> NSView {
        let nameLabel = makeSectionLabel("Name")
        nameLabel.setContentHuggingPriority(.required, for: .horizontal)

        nameField = NSTextField(string: tailName)
        nameField.placeholderString = "custom-fishtail"
        nameField.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        nameField.bezelStyle = .roundedBezel
        nameField.controlSize = .small
        nameField.delegate = self

        let codeCard = makeCardBox(fillColor: .textBackgroundColor, cornerRadius: 6, margins: NSSize(width: 8, height: 7))
        codePreviewLabel = NSTextField(wrappingLabelWithString: formattedCtexPreview)
        codePreviewLabel.font = .monospacedSystemFont(ofSize: 10.5, weight: .regular)
        codePreviewLabel.textColor = .secondaryLabelColor
        codePreviewLabel.isSelectable = true
        if let content = codeCard.contentView { pinEdges(codePreviewLabel, to: content) }

        return vStack([hStack([nameLabel, nameField], spacing: 6), codeCard], spacing: 6)
    }

    private func buildFooterView() -> NSView {
        let container = NSView()
        container.translatesAutoresizingMaskIntoConstraints = false

        targetFileLabel = NSTextField(labelWithString: "")
        targetFileLabel.font = .systemFont(ofSize: 10.5)
        targetFileLabel.textColor = .secondaryLabelColor
        targetFileLabel.lineBreakMode = .byTruncatingMiddle
        targetFileLabel.translatesAutoresizingMaskIntoConstraints = false

        let addBtn = NSButton(title: "Add to \\setup[fishtail]", target: self, action: #selector(handleAddClick))
        addBtn.bezelStyle = .rounded
        addBtn.controlSize = .small
        addBtn.keyEquivalent = "\r"
        addBtn.keyEquivalentModifierMask = .command
        addBtn.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(targetFileLabel)
        container.addSubview(addBtn)
        NSLayoutConstraint.activate([
            targetFileLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            targetFileLabel.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            targetFileLabel.trailingAnchor.constraint(lessThanOrEqualTo: addBtn.leadingAnchor, constant: -8),
            addBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            addBtn.centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])
        return container
    }

    // MARK: - AppKit Utilities

    private func makeCardBox(fillColor: NSColor, cornerRadius: CGFloat, margins: NSSize) -> NSBox {
        let box = NSBox()
        box.boxType = .custom
        box.titlePosition = .noTitle
        box.fillColor = fillColor
        box.borderColor = .separatorColor
        box.borderWidth = 0.75
        box.cornerRadius = cornerRadius
        box.contentViewMargins = margins
        box.translatesAutoresizingMaskIntoConstraints = false
        return box
    }

    private func makeSectionLabel(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 11, weight: .medium)
        label.textColor = .secondaryLabelColor
        return label
    }

    private func makeHorizontalSeparator() -> NSBox {
        let box = NSBox()
        box.boxType = .separator
        box.translatesAutoresizingMaskIntoConstraints = false
        return box
    }

    // MARK: - State Synchronization & Engine Refresh

    private func syncAllControls(notifyHeight: Bool) {
        let meta = currentShapeMeta
        let noDecorations = !meta.supportsDecorations

        shapeValueLabel.stringValue = shape
        for (id, btn) in shapeButtons { btn.state = (id == shape) ? .on : .off }

        fillSegment.selectedSegment = (fill == "solid") ? 0 : 1
        decorationsSegment.setSelected(topLine, forSegment: 0)
        decorationsSegment.setSelected(bottomLine, forSegment: 1)
        decorationsSegment.setEnabled(!noDecorations, forSegment: 2)
        decorationsSegment.setSelected(topCircle && !noDecorations, forSegment: 2)

        cutoutHintLabel.stringValue = noDecorations ? "N/A for \(shape)" : (fill == "solid" ? "Arcs: hollow only" : "")
        for item in fishtailCutouts {
            guard let btn = cutoutButtons[item.id] else { continue }
            let enabled = !noDecorations && !(item.hollowOnly && fill == "solid")
            btn.isEnabled = enabled
            btn.state = (enabled && cutout == item.id) ? .on : .off
        }

        fineTuneDisclosure.state = isFineTuneExpanded ? .on : .off
        fineTuneBodyStack.isHidden = !isFineTuneExpanded
        for (control, keyPath) in sliderBindings { control.value = self[keyPath: keyPath] }

        fineTuneGrid.row(at: 2).isHidden = (meta.mid == nil)
        fineTuneGrid.row(at: 3).isHidden = !(topCircle && !noDecorations)

        updateZoomButtons()
        updateCodePreview(animated: notifyHeight)
    }

    private func updateCodePreview(animated: Bool) {
        let nextCode = formattedCtexPreview
        let changed = codePreviewLabel.stringValue != nextCode
        codePreviewLabel.stringValue = nextCode
        if animated || changed {
            onPreferredHeightChange(computeNaturalHeight(), animated)
        }
    }

    private func schedulePreviewRefresh() {
        previewTask?.cancel()
        let spec = currentSpec
        previewTask = Task { @MainActor [weak self] in
            guard let self,
                  let geom = try? await WoodblockJSEngine.shared.renderFishtailPreview(spec: spec),
                  !Task.isCancelled else { return }
            self.previewGeometry = geom
            self.previewDocView.geometry = geom
            self.updateCodePreview(animated: true)
        }
    }

    private func updateZoomButtons() {
        let mag = previewScrollView?.magnification ?? 1.0
        zoomResetButton?.title = "\(Int((mag * 100).rounded()))%"
        zoomOutButton?.isEnabled = mag > 1.01
        zoomResetButton?.isEnabled = mag > 1.01
        zoomInButton?.isEnabled = mag < 2.99
    }

    private func setPreviewMagnification(_ target: CGFloat) {
        let clamped = min(3.0, max(1.0, target))
        let center = NSPoint(x: FishtailDocumentNSView.naturalSize.width / 2, y: FishtailDocumentNSView.naturalSize.height / 2)
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.16
                ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                previewScrollView.animator().setMagnification(clamped, centeredAt: center)
            } completionHandler: { [weak self] in
                Task { @MainActor [weak self] in self?.updateZoomButtons() }
            }
        } else {
            previewScrollView.setMagnification(clamped, centeredAt: center)
            updateZoomButtons()
        }
    }

    private func resetGeometry(for meta: FishtailShapeMeta, lowOverride: Double? = nil, resetGapsAndCircle: Bool = true) {
        high = meta.high
        low = lowOverride ?? meta.low
        if let m = meta.mid { mid = m }
        if resetGapsAndCircle {
            topGap = 1.0
            bottomGap = 1.0
            tcRadius = defaultTopCircleRadius
            tcHeight = defaultTopCircleHeight
        }
    }

    // MARK: - Actions

    @objc private func handleShapeClick(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue,
              let meta = fishtailShapes.first(where: { $0.id == id }) else { return }
        shape = meta.id
        resetGeometry(for: meta, resetGapsAndCircle: false)
        if !meta.supportsDecorations {
            cutout = "none"
            topCircle = false
        }
        syncAllControls(notifyHeight: true)
        schedulePreviewRefresh()
    }

    @objc private func handleFillChanged() {
        fill = (fillSegment.selectedSegment == 0) ? "solid" : "none"
        if fill == "solid" && (cutout == "corner-arc" || cutout == "arc") { cutout = "none" }
        syncAllControls(notifyHeight: true)
        schedulePreviewRefresh()
    }

    @objc private func handleDecorationsChanged() {
        topLine = decorationsSegment.isSelected(forSegment: 0)
        bottomLine = decorationsSegment.isSelected(forSegment: 1)
        if currentShapeMeta.supportsDecorations { topCircle = decorationsSegment.isSelected(forSegment: 2) }
        syncAllControls(notifyHeight: true)
        schedulePreviewRefresh()
    }

    @objc private func handleCutoutClick(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue else { return }
        cutout = id
        syncAllControls(notifyHeight: true)
        schedulePreviewRefresh()
    }

    @objc private func handlePresetClick(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue,
              let preset = fishtailPresets.first(where: { $0.id == id }) else { return }
        let meta = fishtailShapes.first(where: { $0.id == preset.shape }) ?? fishtailShapes[0]
        shape = preset.shape
        fill = preset.fill
        cutout = preset.cutout
        topLine = preset.topLine
        bottomLine = preset.bottomLine
        topCircle = false
        resetGeometry(for: meta, lowOverride: preset.lowOverride)
        tailName = preset.defaultName
        nameField.stringValue = tailName
        syncAllControls(notifyHeight: true)
        schedulePreviewRefresh()
    }

    @objc private func handleToggleFineTune(_ sender: NSButton) {
        isFineTuneExpanded = (sender === fineTuneDisclosure) ? (sender.state == .on) : !isFineTuneExpanded
        syncAllControls(notifyHeight: true)
    }

    @objc private func handleResetDefaults() {
        resetGeometry(for: currentShapeMeta)
        syncAllControls(notifyHeight: true)
        schedulePreviewRefresh()
    }

    @objc private func handleZoomAction(_ sender: NSButton) {
        switch sender.tag {
        case -1: setPreviewMagnification(((previewScrollView.magnification - 0.5) * 2).rounded() / 2)
        case 1: setPreviewMagnification(((previewScrollView.magnification + 0.5) * 2).rounded() / 2)
        default: setPreviewMagnification(1.0)
        }
    }

    @objc private func handleAddClick() {
        onAddFishtail(FishtailSetupEntryRequest(name: tailName.trimmingCharacters(in: .whitespacesAndNewlines), spec: currentSpec))
        onDismiss()
    }

    func controlTextDidChange(_ obj: Notification) {
        if let field = obj.object as? NSTextField, field === nameField {
            tailName = field.stringValue
            updateCodePreview(animated: false)
        }
    }
}
