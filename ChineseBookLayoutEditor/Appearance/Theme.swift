import AppKit

struct Theme: Equatable, Sendable, Codable {
    struct Style: Equatable, Sendable, Codable {
        var colorHex: String

        enum CodingKeys: String, CodingKey {
            case colorHex = "color"
        }

        init(color: NSColor) {
            self.colorHex = color.hexStringWithOptionalAlpha
        }

        init(colorHex: String) {
            self.colorHex = colorHex
        }

        var color: NSColor {
            NSColor(hexString: colorHex) ?? .gray
        }

        static let invalid = Self(color: .gray)
    }

    struct SystemDefaultStyle: Equatable, Sendable, Codable {
        var colorHex: String
        var usesSystemSetting: Bool

        enum CodingKeys: String, CodingKey {
            case colorHex = "color"
            case usesSystemSetting
        }

        init(color: NSColor, usesSystemSetting: Bool) {
            self.colorHex = color.hexStringWithOptionalAlpha
            self.usesSystemSetting = usesSystemSetting
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.colorHex = try container.decode(String.self, forKey: .colorHex)
            self.usesSystemSetting = try container.decodeIfPresent(Bool.self, forKey: .usesSystemSetting) ?? false
        }

        var color: NSColor {
            NSColor(hexString: colorHex) ?? .gray
        }

        func resolvedColor(systemColor: NSColor, forDark: Bool) -> NSColor {
            guard usesSystemSetting else { return color }
            let appearance = NSAppearance(named: forDark ? .darkAqua : .aqua)
            var resolved = systemColor
            appearance?.performAsCurrentDrawingAppearance {
                resolved = systemColor.usingColorSpace(.sRGB) ?? systemColor
            }
            return resolved
        }

        static let invalid = Self(color: .gray, usesSystemSetting: true)
    }

    struct Metadata: Equatable, Sendable, Codable {
        var author: String?
        var distributionURL: String?
        var license: String?
        var description: String?
    }

    var name: String?

    var text: Style
    var background: Style
    var invisibles: Style
    var selection: SystemDefaultStyle
    var insertionPoint: SystemDefaultStyle
    var lineHighlight: Style
    var highlight: SystemDefaultStyle

    var keywords: Style
    var commands: Style
    var types: Style
    var attributes: Style
    var variables: Style
    var values: Style
    var numbers: Style
    var strings: Style
    var characters: Style
    var comments: Style

    var metadata: Metadata?

    init() {
        self.text = Style(color: .textColor)
        self.background = Style(color: .textBackgroundColor)
        self.invisibles = Style(color: NSColor(white: 0.7, alpha: 1))
        self.selection = SystemDefaultStyle(color: .selectedTextBackgroundColor, usesSystemSetting: true)
        self.insertionPoint = SystemDefaultStyle(color: .textColor, usesSystemSetting: true)
        self.lineHighlight = Style(color: NSColor(white: 0.95, alpha: 1))
        self.highlight = SystemDefaultStyle(color: .controlAccentColor, usesSystemSetting: true)

        self.keywords = Style(color: .systemBlue)
        self.commands = Style(color: .systemBrown)
        self.types = Style(color: .systemTeal)
        self.attributes = Style(color: .systemIndigo)
        self.variables = Style(color: .systemPurple)
        self.values = Style(color: .systemPink)
        self.numbers = Style(color: .systemBlue)
        self.strings = Style(color: .systemRed)
        self.characters = Style(color: .systemOrange)
        self.comments = Style(color: .systemGreen)
    }

    var isDarkTheme: Bool {
        guard
            let textColor = text.color.usingColorSpace(.genericRGB),
            let backgroundColor = background.color.usingColorSpace(.genericRGB)
        else { return false }

        return backgroundColor.brightnessComponent < textColor.brightnessComponent
    }

    var insertionPointColor: NSColor {
        insertionPoint.resolvedColor(systemColor: .textInsertionPointColor, forDark: isDarkTheme)
    }

    var selectionColor: NSColor {
        selection.resolvedColor(systemColor: .selectedTextBackgroundColor, forDark: isDarkTheme)
    }

    var highlightColor: NSColor {
        highlight.resolvedColor(systemColor: .controlAccentColor, forDark: isDarkTheme)
    }

    func style(for type: SyntaxType) -> Style {
        switch type {
        case .keywords: keywords
        case .commands: commands
        case .types: types
        case .attributes: attributes
        case .variables: variables
        case .values: values
        case .numbers: numbers
        case .strings: strings
        case .characters: characters
        case .comments: comments
        }
    }
}

extension NSColor {
    convenience init?(hexString: String) {
        var hex = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if hex.hasPrefix("#") {
            hex.removeFirst()
        }
        guard let value = UInt64(hex, radix: 16) else { return nil }

        let r, g, b, a: CGFloat
        switch hex.count {
        case 6:
            r = CGFloat((value & 0xFF0000) >> 16) / 255.0
            g = CGFloat((value & 0x00FF00) >> 8) / 255.0
            b = CGFloat(value & 0x0000FF) / 255.0
            a = 1.0
        case 8:
            r = CGFloat((value & 0xFF000000) >> 24) / 255.0
            g = CGFloat((value & 0x00FF0000) >> 16) / 255.0
            b = CGFloat((value & 0x0000FF00) >> 8) / 255.0
            a = CGFloat(value & 0x000000FF) / 255.0
        default:
            return nil
        }
        self.init(srgbRed: r, green: g, blue: b, alpha: a)
    }

    var hexStringWithOptionalAlpha: String {
        hexString(alwaysIncludeAlpha: false, uppercase: false)
    }

    func hexString(alwaysIncludeAlpha: Bool, uppercase: Bool) -> String {
        let converted = usingColorSpace(.sRGB)
            ?? NSColor(cgColor: cgColor)?.usingColorSpace(.sRGB)
        guard let converted else {
            return alwaysIncludeAlpha ? (uppercase ? "#000000FF" : "#000000ff") : "#000000"
        }
        let r = Int(round(max(0, min(1, converted.redComponent)) * 255))
        let g = Int(round(max(0, min(1, converted.greenComponent)) * 255))
        let b = Int(round(max(0, min(1, converted.blueComponent)) * 255))
        let a = Int(round(max(0, min(1, converted.alphaComponent)) * 255))
        let spec = uppercase ? "%02X" : "%02x"
        if alwaysIncludeAlpha || a < 255 {
            return String(format: "#\(spec)\(spec)\(spec)\(spec)", r, g, b, a)
        }
        return String(format: "#\(spec)\(spec)\(spec)", r, g, b)
    }
}
