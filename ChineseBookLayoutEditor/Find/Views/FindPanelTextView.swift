//
//  FindPanelTextView.swift
//  Adapted from CotEditor (Apache License 2.0, © 2015-2026 1024jp)
//

import AppKit
import SwiftUI

// MARK: - FindPanelTextView

@MainActor
final class FindPanelTextView: NSTextView {
    var action: (() -> Void)?

    var parseMode: RegexParseMode = .search {
        didSet {
            guard parseMode != oldValue else { return }
            invalidateRegularExpression()
        }
    }

    var isRegularExpressionMode: Bool = false {
        didSet {
            guard isRegularExpressionMode != oldValue else { return }
            invalidateRegularExpression()
        }
    }

    var placeholderText: String = "" {
        didSet {
            guard placeholderText != oldValue else { return }
            needsDisplay = true
        }
    }

    private let regexTheme = RegexTheme.default

    init() {
        let layoutManager = NSLayoutManager()
        let textStorage = NSTextStorage()
        textStorage.addLayoutManager(layoutManager)
        let textContainer = NSTextContainer()
        layoutManager.addTextContainer(textContainer)

        super.init(frame: NSRect(x: 0, y: 0, width: 200, height: 26), textContainer: textContainer)

        isRichText = false
        drawsBackground = true
        backgroundColor = .textBackgroundColor
        textColor = .labelColor
        insertionPointColor = .labelColor
        font = .systemFont(ofSize: NSFont.systemFontSize)
        typingAttributes[.font] = font
        typingAttributes[.foregroundColor] = NSColor.labelColor
        textContainerInset = NSSize(width: 0, height: 5)
        baseWritingDirection = (userInterfaceLayoutDirection == .rightToLeft) ? .rightToLeft : .natural

        minSize = NSSize(width: 0, height: 26)
        maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: 26)
        autoresizingMask = [.width, .height]
        isHorizontallyResizable = true
        isVerticallyResizable = false
        textContainer.widthTracksTextView = false
        textContainer.heightTracksTextView = false
        textContainer.maximumNumberOfLines = 1
        textContainer.lineBreakMode = .byClipping
        textContainer.size = NSSize(width: CGFloat.greatestFiniteMagnitude, height: 26)

        isFieldEditor = true
        allowsUndo = true
        isAutomaticQuoteSubstitutionEnabled = false
        isAutomaticDashSubstitutionEnabled = false
        isAutomaticTextReplacementEnabled = false
        isAutomaticSpellingCorrectionEnabled = false
        smartInsertDeleteEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func becomeFirstResponder() -> Bool {
        setSelectedRange(string.utf16Range)
        return super.becomeFirstResponder()
    }

    override func resignFirstResponder() -> Bool {
        setSelectedRange(NSRange(location: 0, length: 0))
        return super.resignFirstResponder()
    }

    override func insertNewline(_ sender: Any?) {
        if let action {
            action()
        }
    }

    override func insertNewlineIgnoringFieldEditor(_ sender: Any?) {
        // Single-line field: ignore line breaks
    }

    override func didChangeText() {
        invalidateRegularExpression()
        needsDisplay = true
        super.didChangeText()
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        if string.isEmpty, !placeholderText.isEmpty {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font ?? NSFont.systemFont(ofSize: NSFont.systemFontSize),
                .foregroundColor: NSColor.placeholderTextColor,
            ]
            let padding = textContainer?.lineFragmentPadding ?? 5
            let point = NSPoint(
                x: textContainerOrigin.x + padding,
                y: textContainerOrigin.y
            )
            (placeholderText as NSString).draw(at: point, withAttributes: attrs)
        }
    }

    override func responds(to aSelector: Selector!) -> Bool {
        if aSelector == #selector(performTextFinderAction(_:)) {
            return false
        }
        return super.responds(to: aSelector)
    }

    func invalidateRegularExpression() {
        highlightAsRegularExpressionPattern(
            mode: parseMode,
            theme: regexTheme,
            enabled: isRegularExpressionMode
        )
    }
}

// MARK: - FindPanelTextClipView

final class FindPanelTextClipView: NSClipView {
    var leadingPadding: CGFloat = 28 {
        didSet {
            guard leadingPadding != oldValue else { return }
            enclosingScrollView?.tile()
        }
    }

    var trailingPadding: CGFloat = 24 {
        didSet {
            guard trailingPadding != oldValue else { return }
            enclosingScrollView?.tile()
        }
    }

    override var frame: NSRect {
        didSet {
            let leftPadding = (userInterfaceLayoutDirection == .leftToRight) ? leadingPadding : trailingPadding
            if frame.minX < leftPadding, frame.origin.x >= 0 {
                frame.origin.x += leftPadding
                frame.size.width = max(20, frame.size.width - leadingPadding - trailingPadding)
            }
            if let textView = documentView as? NSTextView {
                let targetHeight = max(20, bounds.height)
                let targetWidth = max(20, bounds.width)
                textView.minSize = NSSize(width: targetWidth, height: targetHeight)
                textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: targetHeight)
                if abs(textView.frame.height - targetHeight) > 0.5 || textView.frame.width < targetWidth {
                    textView.frame.size = NSSize(
                        width: max(textView.frame.width, targetWidth),
                        height: targetHeight
                    )
                }
            }
        }
    }
}

// MARK: - SwiftUI Wrapper (FindTextField)

struct FindTextField: NSViewRepresentable {
    var prompt: String
    @Binding var text: String
    var mode: RegexParseMode = .search
    var isRegularExpression: Bool = false
    var leadingInset: CGFloat = 22
    var trailingInset: CGFloat = 22
    var fontSize: CGFloat = NSFont.systemFontSize
    var isInitialFirstResponder: Bool = false
    var focusTrigger: Int = 0
    var action: (@MainActor () -> Void)? = nil
    var onTextChange: (@MainActor (String) -> Void)? = nil

    func makeNSView(context: Context) -> NSScrollView {
        let textView = FindPanelTextView()
        textView.delegate = context.coordinator
        textView.placeholderText = prompt
        textView.setAccessibilityLabel(prompt)
        let resolvedFont = NSFont.systemFont(ofSize: fontSize)
        textView.font = resolvedFont
        textView.typingAttributes[.font] = resolvedFont
        let lineHeight = ceil(resolvedFont.ascender - resolvedFont.descender + resolvedFont.leading)
        let verticalInset = max(3, floor((26 - lineHeight) / 2))
        textView.textContainerInset = NSSize(width: 0, height: verticalInset)
        textView.action = action
        textView.parseMode = mode
        textView.isRegularExpressionMode = isRegularExpression
        textView.string = text
        textView.invalidateRegularExpression()

        let clipView = FindPanelTextClipView()
        clipView.leadingPadding = leadingInset
        clipView.trailingPadding = trailingInset
        clipView.drawsBackground = true
        clipView.backgroundColor = .textBackgroundColor

        let scrollView = NSScrollView()
        scrollView.contentView = clipView
        scrollView.documentView = textView
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .textBackgroundColor
        scrollView.hasVerticalScroller = false
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder

        context.coordinator.textView = textView
        context.coordinator.clipView = clipView
        context.coordinator.lastFocusTrigger = focusTrigger

        if isInitialFirstResponder {
            DispatchQueue.main.async { [weak textView] in
                guard let textView, let window = textView.window else { return }
                if window.initialFirstResponder == nil {
                    window.initialFirstResponder = textView
                }
            }
        }

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = context.coordinator.textView else { return }
        context.coordinator.parent = self

        if textView.string != text {
            let selected = textView.selectedRange()
            textView.string = text
            let maxLen = text.utf16Length
            let clampedLoc = min(selected.location, maxLen)
            let clampedLen = min(selected.length, maxLen - clampedLoc)
            textView.setSelectedRange(NSRange(location: clampedLoc, length: clampedLen))
            textView.invalidateRegularExpression()
            textView.needsDisplay = true
        }

        textView.placeholderText = prompt
        textView.parseMode = mode
        textView.isRegularExpressionMode = isRegularExpression
        textView.action = action

        if let clipView = context.coordinator.clipView {
            let desiredTrailing = max(20, trailingInset)
            if abs(clipView.leadingPadding - leadingInset) > 0.5 || abs(clipView.trailingPadding - desiredTrailing) > 0.5 {
                clipView.leadingPadding = leadingInset
                clipView.trailingPadding = desiredTrailing
                scrollView.tile()
            }
        }

        if isInitialFirstResponder, let window = textView.window, window.initialFirstResponder == nil {
            window.initialFirstResponder = textView
        }

        if focusTrigger != context.coordinator.lastFocusTrigger {
            context.coordinator.lastFocusTrigger = focusTrigger
            DispatchQueue.main.async { [weak textView] in
                guard let textView, let window = textView.window else { return }
                window.makeFirstResponder(textView)
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: FindTextField
        weak var textView: FindPanelTextView?
        weak var clipView: FindPanelTextClipView?
        var lastFocusTrigger: Int = 0

        init(parent: FindTextField) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView else { return }
            let newValue = textView.string
            if parent.text != newValue {
                parent.text = newValue
            }
            parent.onTextChange?(newValue)
        }
    }
}

// MARK: - Reusable History Menu

struct FindHistoryMenu: View {
    let title: String
    let defaultKey: String
    let systemImage: String
    let clearLabel: String
    @Binding var value: String

    private var settings: TextFinderSettings { .shared }

    var body: some View {
        let histories = settings.history(forKey: defaultKey)

        Menu {
            if !histories.isEmpty {
                Section(title) {
                    ForEach(histories, id: \.self) { string in
                        let label = (string.count <= 64) ? string : (String(string.prefix(64)) + "…")
                        Button(label) {
                            value = string
                        }
                        .help(string)
                    }
                }
            }
            Button(clearLabel, systemImage: "trash") {
                settings.clearHistory(forKey: defaultKey)
            }
            .disabled(histories.isEmpty)
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 18, height: 18)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .frame(width: 20, height: 20)
        .padding(.leading, 3)
        .help(title)
    }
}
