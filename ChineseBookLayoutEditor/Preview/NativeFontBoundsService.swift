import CoreText
import Foundation

struct FontBoundsQuery: Decodable, Sendable {
    let font: String
    let chars: String?
    let runs: [String]?
}

struct GlyphInkBounds: Encodable, Sendable {
    let yMin: Double
    let yMax: Double
}

struct FontBoundsEntry: Encodable, Sendable {
    let unitsPerEm: Int
    let glyphs: [String: GlyphInkBounds?]
    let runs: [String: [Int]]
}

struct FontBoundsResponse: Encodable, Sendable {
    let fonts: [String: FontBoundsEntry]
    let warnings: [FontCatalogWarning]
}

/// Pure-Swift CoreText replacement for `server/render_service.py`'s `font_bounds`.
/// Computes tight glyph `yMin`/`yMax` ink bounds and vertical run advances for `spacing:.bounds`.
final class NativeFontBoundsService: @unchecked Sendable {
    static let shared = NativeFontBoundsService()

    private struct CachedFontMetrics {
        let unitsPerEm: Int
        var glyphs: [String: GlyphInkBounds?] = [:]
        var runs: [String: [Int]] = [:]
    }

    private static let maxCachedFonts = 64
    private static let maxCachedRunsPerFont = 8192

    private let lock = NSLock()
    private var cache: [String: CachedFontMetrics] = [:]

    func clearCache() {
        lock.lock()
        cache.removeAll()
        lock.unlock()
    }

    static func cacheKey(for spec: ResolvedFontSpec) -> String {
        guard !spec.substitutions.isEmpty else {
            return spec.identity
        }
        let sortedSubs = spec.substitutions
            .sorted { $0.key < $1.key }
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: ",")
        return "\(spec.identity)|subs:\(sortedSubs)"
    }

    func computeBounds(
        queries: [FontBoundsQuery],
        fontDefinitions: [String: FontDefinitionInput]?,
        projectRoot: URL?,
        engineRoot: URL?,
        catalog: NativeFontCatalog = .shared
    ) throws -> FontBoundsResponse {
        var orderedFonts: [String] = []
        var charsByFont: [String: [String]] = [:]
        var runsByFont: [String: [String]] = [:]

        for query in queries {
            let name = query.font
            if charsByFont[name] == nil {
                orderedFonts.append(name)
                charsByFont[name] = []
                runsByFont[name] = []
            }
            if let chars = query.chars {
                for ch in chars {
                    let s = String(ch)
                    if !(charsByFont[name]?.contains(s) ?? false) {
                        charsByFont[name]?.append(s)
                    }
                }
            }
            if let runs = query.runs {
                for run in runs where !run.isEmpty {
                    if !(runsByFont[name]?.contains(run) ?? false) {
                        runsByFont[name]?.append(run)
                    }
                }
            }
        }

        let (resolved, warnings) = try catalog.resolve(
            names: orderedFonts,
            definitions: fontDefinitions,
            projectRoot: projectRoot,
            engineRoot: engineRoot
        )

        var outputFonts: [String: FontBoundsEntry] = [:]

        for (name, spec) in resolved {
            let requestedChars = charsByFont[name] ?? []
            let requestedRuns = runsByFont[name] ?? []
            let key = Self.cacheKey(for: spec)

            lock.lock()
            var cached = cache[key]
            lock.unlock()

            let missingChars = requestedChars.filter { cached?.glyphs.keys.contains($0) != true }
            let missingRuns = requestedRuns.filter { cached?.runs.keys.contains($0) != true }

            if cached == nil || !missingChars.isEmpty || !missingRuns.isEmpty {
                let fontURL = URL(fileURLWithPath: spec.path)
                guard let baseFont = catalog.makeCTFont(at: fontURL, index: spec.index, size: 1000) else {
                    throw NativeFontCatalogError.fontNotFound("Could not load font \"\(name)\" at \(spec.path)")
                }
                let upm = Int(CTFontGetUnitsPerEm(baseFont))
                let metricsFont = catalog.makeCTFont(at: fontURL, index: spec.index, size: CGFloat(upm)) ?? baseFont

                var newlyComputedGlyphs: [String: GlyphInkBounds?] = [:]
                for ch in missingChars {
                    guard let scalar = ch.unicodeScalars.first else {
                        newlyComputedGlyphs[ch] = nil
                        continue
                    }
                    let targetCP = spec.substitutions[String(scalar.value)] ?? Int(scalar.value)
                    guard let targetScalar = UnicodeScalar(targetCP) else {
                        newlyComputedGlyphs[ch] = nil
                        continue
                    }
                    newlyComputedGlyphs[ch] = computeInkBounds(for: targetScalar, in: metricsFont)
                }

                var newlyComputedRuns: [String: [Int]] = [:]
                for run in missingRuns {
                    newlyComputedRuns[run] = computeVerticalAdvances(
                        for: run,
                        in: metricsFont,
                        substitutions: spec.substitutions,
                        unitsPerEm: upm
                    )
                }

                lock.lock()
                if cache.count >= Self.maxCachedFonts && cache[key] == nil {
                    cache.removeAll()
                }
                var merged = cache[key] ?? CachedFontMetrics(unitsPerEm: upm)
                for (ch, bounds) in newlyComputedGlyphs {
                    merged.glyphs[ch] = bounds
                }
                if merged.runs.count + newlyComputedRuns.count > Self.maxCachedRunsPerFont {
                    merged.runs.removeAll()
                }
                for (run, advances) in newlyComputedRuns {
                    merged.runs[run] = advances
                }
                cache[key] = merged
                cached = merged
                lock.unlock()
            }

            if let metrics = cached {
                var glyphsOut: [String: GlyphInkBounds?] = [:]
                for ch in requestedChars {
                    glyphsOut[ch] = metrics.glyphs[ch] ?? nil
                }
                var runsOut: [String: [Int]] = [:]
                for run in requestedRuns {
                    runsOut[run] = metrics.runs[run] ?? Array(repeating: metrics.unitsPerEm, count: run.count)
                }
                outputFonts[name] = FontBoundsEntry(
                    unitsPerEm: metrics.unitsPerEm,
                    glyphs: glyphsOut,
                    runs: runsOut
                )
            }
        }

        return FontBoundsResponse(fonts: outputFonts, warnings: warnings)
    }

    private func computeInkBounds(for scalar: UnicodeScalar, in font: CTFont) -> GlyphInkBounds? {
        var utf16 = Array(String(scalar).utf16)
        var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
        guard CTFontGetGlyphsForCharacters(font, &utf16, &glyphs, utf16.count),
              let glyph = glyphs.first,
              glyph != 0 else {
            return nil
        }

        var g = glyph
        var rect = CGRect.zero
        CTFontGetBoundingRectsForGlyphs(font, .default, &g, &rect, 1)
        if rect.isNull || rect.isEmpty {
            return nil
        }
        let yMin = (Double(rect.minY) * 10_000).rounded() / 10_000
        let yMax = (Double(rect.maxY) * 10_000).rounded() / 10_000
        return GlyphInkBounds(yMin: yMin, yMax: yMax)
    }

    private func computeVerticalAdvances(
        for run: String,
        in font: CTFont,
        substitutions: [String: Int],
        unitsPerEm: Int
    ) -> [Int] {
        var result: [Int] = []
        result.reserveCapacity(run.count)

        for ch in run {
            guard let scalar = ch.unicodeScalars.first else {
                result.append(unitsPerEm)
                continue
            }
            var utf16 = Array(String(scalar).utf16)
            var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
            var mapped = CTFontGetGlyphsForCharacters(font, &utf16, &glyphs, utf16.count) && (glyphs.first ?? 0) != 0

            if !mapped,
               let targetCP = substitutions[String(scalar.value)],
               let targetScalar = UnicodeScalar(targetCP) {
                utf16 = Array(String(targetScalar).utf16)
                glyphs = [CGGlyph](repeating: 0, count: utf16.count)
                mapped = CTFontGetGlyphsForCharacters(font, &utf16, &glyphs, utf16.count) && (glyphs.first ?? 0) != 0
            }

            guard mapped, var glyph = glyphs.first, glyph != 0 else {
                result.append(unitsPerEm)
                continue
            }

            var advance = CGSize.zero
            let total = CTFontGetAdvancesForGlyphs(font, .vertical, &glyph, &advance, 1)
            let verticalAdvance = Int(round(max(abs(Double(advance.height)), abs(Double(total)))))
            result.append(verticalAdvance > 0 ? verticalAdvance : unitsPerEm)
        }
        return result
    }
}
