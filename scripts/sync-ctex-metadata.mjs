#!/usr/bin/env node
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

const [, , engineRootArg, outFileArg] = process.argv;
if (!engineRootArg || !outFileArg) {
  console.error("Usage: node scripts/sync-ctex-metadata.mjs <engine-root> <output-swift-file>");
  process.exit(1);
}

const engineRoot = path.resolve(engineRootArg);
const outFile = path.resolve(outFileArg);

// 1. Read engine/language/commands.json
const commandsPath = path.join(engineRoot, "engine", "language", "commands.json");
const commands = JSON.parse(fs.readFileSync(commandsPath, "utf8"));

const HEADING_COMMANDS = ["juan", "section", "subsection"];
const INLINE_NON_TEXT_COMMANDS = new Set(["meta", "nuotai", "newline", "lastcol", "pushup"]);
const BARE_ENV_NAMES = new Set(["document", "juanopening", "attributions"]);

const keywordCommands = [];
const nonTextCommands = [];
const nonBodyDirectiveCommands = [];

for (const [name, spec] of Object.entries(commands)) {
  const type = spec?.type;
  const isBareEnv = type === "environment" && BARE_ENV_NAMES.has(name);

  if (type === "preamble" || type === "block" || (type === "environment" && !isBareEnv)) {
    keywordCommands.push(name);
  }

  if (type === "preamble" || name === "begin" || name === "end") {
    nonTextCommands.push(name);
    nonBodyDirectiveCommands.push(name);
  } else if (type === "block" && !HEADING_COMMANDS.includes(name)) {
    nonTextCommands.push(name);
    nonBodyDirectiveCommands.push(name);
  } else if (type === "inline" && INLINE_NON_TEXT_COMMANDS.has(name)) {
    nonTextCommands.push(name);
  }
}

const namedTargets = Array.isArray(commands.setup?.namedTargets)
  ? commands.setup.namedTargets
  : [];
const refTakingKeys = Array.from(new Set(["font", ...namedTargets, "preset"]));
const namedColors = ["black", "red", "blue", "green", "amber", "purple", "gray", "grey"];

// 2. Parse fishtail_geometry.js constants without requiring node_modules (clipper-lib)
const fishtailPath = path.join(engineRoot, "engine", "scene", "decorations", "fishtail_geometry.js");
const fishtailSource = fs.readFileSync(fishtailPath, "utf8");

function extractFishtailMetadata(source) {
  const startIdx = source.indexOf("export const CANONICAL_WIDTH");
  const endIdx = source.indexOf("export const CUTOUT_NAMES");
  if (startIdx === -1 || endIdx === -1 || endIdx <= startIdx) {
    throw new Error("Could not locate SHAPE_DEFAULTS / CUTOUT_REGISTRY in fishtail_geometry.js");
  }
  const snippet = source
    .slice(startIdx, endIdx)
    .replaceAll(/\bexport\s+/g, "");
  const sandbox = {};
  vm.runInNewContext(
    `${snippet}\nglobalThis.__out = { SHAPE_DEFAULTS, DEFAULT_TOPCIRCLE_RADIUS, DEFAULT_TOPCIRCLE_HEIGHT, CUTOUT_REGISTRY };`,
    sandbox
  );
  const { SHAPE_DEFAULTS, DEFAULT_TOPCIRCLE_RADIUS, DEFAULT_TOPCIRCLE_HEIGHT, CUTOUT_REGISTRY } = sandbox.__out;

  const shapes = Object.entries(SHAPE_DEFAULTS).map(([id, def]) => ({
    id,
    high: Number(def.high),
    low: Number(def.low),
    mid: def.mid == null ? null : Number(def.mid),
    supportsDecorations: id !== "crown" && id !== "vase",
  }));

  const CUTOUT_LABELS = {
    none: "None",
    petal: "Petal",
    circles: "3 Circles",
    circle: "Circle",
    "corner-arc": "Corner Arc",
    arc: "Arc",
  };

  const cutouts = Object.entries(CUTOUT_REGISTRY).map(([id, def]) => ({
    id,
    label:
      CUTOUT_LABELS[id] ??
      id
        .split("-")
        .map((w) => w.charAt(0).toUpperCase() + w.slice(1))
        .join(" "),
    hollowOnly: Boolean(def.hollowOnly),
    allowedShapes: Array.isArray(def.allowedShapes) ? [...def.allowedShapes] : shapes.map((s) => s.id),
  }));

  return {
    shapes,
    cutouts,
    defaultTopCircleRadius: Number(DEFAULT_TOPCIRCLE_RADIUS),
    defaultTopCircleHeight: Number(DEFAULT_TOPCIRCLE_HEIGHT),
  };
}

const fishtail = extractFishtailMetadata(fishtailSource);

// 2b. Read assets/annotations/*.svg so Release bundles never miss picker SVGs
const annotationsDir = path.join(engineRoot, "assets", "annotations");
const annotationSVGs = fs
  .readdirSync(annotationsDir)
  .filter((f) => f.endsWith(".svg"))
  .sort()
  .map((f) => ({
    name: f.slice(0, -4),
    svg: fs.readFileSync(path.join(annotationsDir, f), "utf8").trim(),
  }));

// 3. Emit deterministic Swift source
const swiftStr = (s) => JSON.stringify(String(s));
const swiftStringArray = (arr, indent = "        ") =>
  arr.map((s) => `${indent}${swiftStr(s)},`).join("\n");
const swiftNum = (n) => (Number.isInteger(n) ? `${n}.0` : String(n));

const shapesSwift = fishtail.shapes
  .map((s) => {
    const midStr = s.mid === null ? "nil" : swiftNum(s.mid);
    return `        FishtailShapeSpec(id: ${swiftStr(s.id)}, high: ${swiftNum(s.high)}, low: ${swiftNum(s.low)}, mid: ${midStr}, supportsDecorations: ${s.supportsDecorations}),`;
  })
  .join("\n");

const cutoutsSwift = fishtail.cutouts
  .map((c) => {
    const allowed = c.allowedShapes.map(swiftStr).join(", ");
    return `        FishtailCutoutSpec(id: ${swiftStr(c.id)}, label: ${swiftStr(c.label)}, hollowOnly: ${c.hollowOnly}, allowedShapes: [${allowed}]),`;
  })
  .join("\n");

const annotationSVGsSwift = annotationSVGs
  .map((a) => `        ${swiftStr(a.name)}: ${swiftStr(a.svg)},`)
  .join("\n");

const output = `// AUTO-GENERATED by scripts/sync-ctex-metadata.mjs — DO NOT EDIT MANUALLY.
// Source: chinese-book-layout-editor/engine/language/commands.json
//         chinese-book-layout-editor/engine/scene/decorations/fishtail_geometry.js

import Foundation

struct FishtailShapeSpec: Hashable, Sendable {
    let id: String
    let high: Double
    let low: Double
    let mid: Double?
    let supportsDecorations: Bool
}

struct FishtailCutoutSpec: Hashable, Sendable {
    let id: String
    let label: String
    let hollowOnly: Bool
    let allowedShapes: [String]
}

enum CtexLanguageMetadata {
    /// Preamble, block, and environment delimiter commands from \`commands.json\`.
    static let keywordCommands: [String] = [
${swiftStringArray(keywordCommands)}
    ]

    /// Backslash-prefixed structural keywords for hover code-block highlighting.
    static let structuralKeywordTokens: Set<String> = Set(keywordCommands.map { "\\\\\\($0)" })

    /// Directive keys whose dotted values reference named definitions (e.g. \`font:.song\`, \`fishtail:.myTail\`).
    static let refTakingKeys: [String] = [
${swiftStringArray(refTakingKeys)}
    ]

    /// Commands whose arguments are non-body directives (excluded from static glyph scanning).
    static let nonTextCommands: Set<String> = [
${swiftStringArray(nonTextCommands)}
    ]

    /// Commands excluded from CJKV body character counts.
    static let nonBodyDirectiveCommands: Set<String> = [
${swiftStringArray(nonBodyDirectiveCommands)}
    ]

    /// Heading command hierarchy for outline extraction and code folding.
    static let headingLevels: [String: Int] = [
        "juan": 1,
        "section": 2,
        "subsection": 3,
    ]

    /// Built-in named color values.
    static let namedColors: [String] = [
${swiftStringArray(namedColors)}
    ]

    /// Parametric fishtail shape definitions synced from \`fishtail_geometry.js\`.
    static let fishtailShapes: [FishtailShapeSpec] = [
${shapesSwift}
    ]

    /// Parametric fishtail cutout definitions synced from \`fishtail_geometry.js\`.
    static let fishtailCutouts: [FishtailCutoutSpec] = [
${cutoutsSwift}
    ]

    static let defaultTopCircleRadius: Double = ${swiftNum(fishtail.defaultTopCircleRadius)}
    static let defaultTopCircleHeight: Double = ${swiftNum(fishtail.defaultTopCircleHeight)}

    /// Annotation mark SVGs synced from \`assets/annotations/*.svg\`.
    static let annotationSVGs: [String: String] = [
${annotationSVGsSwift}
    ]

    /// Escaped regex alternation helper (longest-first to avoid prefix shadowing).
    static func regexAlternation(_ items: [String]) -> String {
        items
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0 < $1 }
            .map { NSRegularExpression.escapedPattern(for: $0) }
            .joined(separator: "|")
    }
}
`;

fs.mkdirSync(path.dirname(outFile), { recursive: true });
fs.writeFileSync(outFile, output, "utf8");
console.log(
  `Synced CTEX metadata -> ${path.relative(process.cwd(), outFile)} ` +
    `(${keywordCommands.length} keywords, ${refTakingKeys.length} ref keys, ${fishtail.shapes.length} fishtail shapes, ${fishtail.cutouts.length} cutouts, ${annotationSVGs.length} annotation SVGs)`
);
