import Foundation

enum CtexSyntax {
    static let rules: [SyntaxHighlightRule] = [
        // Unescaped % starts a line comment (respecting \%, \\%, etc.)
        SyntaxHighlightRule(
            type: .comments,
            pattern: #"(?<!\\)(?:\\\\)*(%.*$)"#
        ),

        // Escaped literal delimiters in CTEX: \%, \{, \}, \[, \], \;, \:, \\
        SyntaxHighlightRule(
            type: .characters,
            pattern: #"\\[%{}\[\];:\\]"#
        ),

        // File imports (\include{...}, \input{...})
        SyntaxHighlightRule(
            type: .strings,
            pattern: #"\\(?:include|input)\s*(\{[^}\\]*\})"#
        ),

        // Braced directive values without embedded commands (metadata, file, installed, short, label, etc.)
        SyntaxHighlightRule(
            type: .strings,
            pattern: #"(?<![\\.\w-])[A-Za-z][A-Za-z0-9-]*\s*:\s*(\{[^}\\]*\})"#
        ),

        // Structural, preamble, environment & block commands (synced with commands.json)
        SyntaxHighlightRule(
            type: .keywords,
            pattern: #"\\(?:begin|end|setup|fontsetup|geometry|layoutsetup|metadata|banxinsetup|titlepagesetup|sectionsetup|subsectionsetup|profilesetup|meipisetup|sidetextsetup|sidenotesetup|include|input|juan|section|subsection|titlepage|topbox|col|entry|useprofile|parlayout|image|newpage|newfolio)\b"#
        ),

        // Inline & remaining backslash commands
        SyntaxHighlightRule(
            type: .commands,
            pattern: #"\\[A-Za-z][A-Za-z0-9-]*"#
        ),

        // Dotted multi-segment property / unit references (e.g. .banxin.width, .text.full.size)
        SyntaxHighlightRule(
            type: .variables,
            pattern: #"(?<![\p{L}\p{N}_])(\.[\p{L}_][\p{L}\p{N}_-]*(?:\.[\p{L}_][\p{L}\p{N}_-]*)+)"#
        ),

        // Metadata & profile command references (\meta[.key], \useprofile[.name])
        SyntaxHighlightRule(
            type: .variables,
            pattern: #"\\(?:meta|useprofile)\s*\[\s*(\.[\p{L}_][\p{L}\p{N}_-]*)"#
        ),

        // Named definition references after ref-taking keys (font, layout, banxin, section, subsection, preset)
        SyntaxHighlightRule(
            type: .variables,
            pattern: #"(?<![\\.\w-])(?:font|layout|banxin|section|subsection|preset)\s*:\s*(\.[\p{L}_][\p{L}\p{N}_-]*)"#
        ),

        // Booleans and physical length units
        SyntaxHighlightRule(
            type: .values,
            pattern: #"\b(?:true|false)\b|(?<=\d)(?:pt|mm|cm|px)\b"#
        ),

        // Named color values
        SyntaxHighlightRule(
            type: .values,
            pattern: #"(?<![\p{L}\p{N}_])(\.(?:black|red|blue|green|amber|purple|gray|grey))(?![\p{L}\p{N}_-])"#
        ),

        // Hex color values (#RGB, #RRGGBB)
        SyntaxHighlightRule(
            type: .values,
            pattern: #"(?<![\p{L}\p{N}_])(#(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{3}))(?![0-9a-fA-F])"#
        ),

        // Color constructors (rgb[...], cmyk[...])
        SyntaxHighlightRule(
            type: .values,
            pattern: #"(?<![\\.\w-])(rgb|cmyk)(?=\s*\[)"#
        ),

        // Fixed dotted enum values (e.g. .folio, .center, .flower-solid)
        SyntaxHighlightRule(
            type: .types,
            pattern: #"(?<![\p{L}\p{N}_])(\.[\p{L}_][\p{L}\p{N}_-]*)"#
        ),

        // Environment names inside \begin{...} / \end{...}
        SyntaxHighlightRule(
            type: .types,
            pattern: #"\\(?:begin|end)\s*\{([A-Za-z][A-Za-z0-9-]*)\}"#
        ),

        // Setup/option keys and block names before ':' or '['
        SyntaxHighlightRule(
            type: .attributes,
            pattern: #"(?<![\\.\w-])([A-Za-z][A-Za-z0-9-]*)(?=\s*(?::|\[))"#
        ),

        // Numeric literals (signed/unsigned integers, decimals, leading-dot decimals, before units)
        SyntaxHighlightRule(
            type: .numbers,
            pattern: #"(?<![\p{L}\p{N}_.])(?:[+-]?(?:\d+(?:\.\d+)?|\.\d+))(?=(?:pt|mm|cm|px)\b|(?![\p{L}\p{N}_]))"#
        ),
    ]

    static let parser = RegexHighlightParser(rules: rules)
}
