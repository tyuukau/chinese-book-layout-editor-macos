//
//  NSTextView+FindSupport.swift
//  Adapted from CotEditor (Apache License 2.0, © 2014-2026 1024jp)
//

import AppKit

extension NSTextView {
    var selectedString: String {
        let range = selectedRange()
        let ns = string as NSString
        guard range.location != NSNotFound, NSMaxRange(range) <= ns.length else { return "" }
        return ns.substring(with: range)
    }

    // MARK: - Temporary Highlighting (TextKit 1)

    @objc func unhighlight(_ sender: Any?) {
        guard let textStorage else { return }
        let fullRange = NSRange(location: 0, length: textStorage.length)
        for layoutManager in textStorage.layoutManagers {
            layoutManager.removeTemporaryAttribute(.backgroundColor, forCharacterRange: fullRange)
        }
    }

    func updateBackgroundColor(_ color: NSColor, ranges: [NSRange]) {
        guard let textStorage else { return }
        let fullRange = NSRange(location: 0, length: textStorage.length)
        for layoutManager in textStorage.layoutManagers {
            layoutManager.removeTemporaryAttribute(.backgroundColor, forCharacterRange: fullRange)
            for range in ranges where range.location != NSNotFound && NSMaxRange(range) <= fullRange.length {
                layoutManager.addTemporaryAttribute(.backgroundColor, value: color, forCharacterRange: range)
            }
        }
    }

    func updateBackgroundColors(_ colors: [ValueRange<NSColor>]) {
        guard let textStorage else { return }
        let fullRange = NSRange(location: 0, length: textStorage.length)
        for layoutManager in textStorage.layoutManagers {
            layoutManager.removeTemporaryAttribute(.backgroundColor, forCharacterRange: fullRange)
            for item in colors where item.range.location != NSNotFound && NSMaxRange(item.range) <= fullRange.length {
                layoutManager.addTemporaryAttribute(.backgroundColor, value: item.value, forCharacterRange: item.range)
            }
        }
    }

    // MARK: - Safe Undoable Replacements

    @discardableResult
    func replace(
        with string: String,
        range: NSRange,
        selectedRange: NSRange?,
        actionName: String? = nil
    ) -> Bool {
        let selectedRanges = selectedRange.map { [$0] }
        return replace(with: [string], ranges: [range], selectedRanges: selectedRanges, actionName: actionName)
    }

    @discardableResult
    func replace(
        with strings: [String],
        ranges: [NSRange],
        selectedRanges: [NSRange]?,
        actionName: String? = nil
    ) -> Bool {
        assert(Thread.isMainThread)
        assert(strings.count == ranges.count)

        guard isEditable, !strings.isEmpty, let textStorage else { return false }

        let undoRanges = (rangesForUserTextChange ?? self.selectedRanges).map(\.rangeValue)
        setSelectedRangesWithUndo(undoRanges)

        guard shouldChangeText(inRanges: ranges as [NSValue], replacementStrings: strings) else {
            return false
        }

        if let actionName {
            undoManager?.setActionName(actionName)
        }

        textStorage.beginEditing()
        for (replacement, range) in zip(strings, ranges).reversed() {
            guard range.location != NSNotFound, NSMaxRange(range) <= textStorage.length else { continue }
            let attrString = NSAttributedString(string: replacement, attributes: typingAttributes)
            textStorage.replaceCharacters(in: range, with: attrString)
        }
        textStorage.endEditing()

        didChangeText()

        let finalRanges = selectedRanges ?? self.selectedRanges.map(\.rangeValue)
        let maxLen = textStorage.length
        let clamped = finalRanges.map { range -> NSRange in
            let loc = max(0, min(range.location, maxLen))
            let len = max(0, min(range.length, maxLen - loc))
            return NSRange(location: loc, length: len)
        }
        if !clamped.isEmpty {
            setSelectedRangesWithUndo(clamped)
        }

        return true
    }

    func setSelectedRangesWithUndo(_ ranges: [NSRange]) {
        let undoRanges = (rangesForUserTextChange ?? selectedRanges).map(\.rangeValue)
        undoManager?.registerUndo(withTarget: self) { target in
            target.setSelectedRangesWithUndo(undoRanges)
        }
        selectedRanges = ranges as [NSValue]
    }
}
