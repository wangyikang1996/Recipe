//
//  RecipeTextParser.swift
//  Recipe
//
//  Created by Yikang Wang on 3/27/26.
//

import Foundation

struct RecipeTextParser {

    struct ParsedRecipe {
        var title: String
        var description: String
        var ingredients: String
        var steps: [String]
        var tips: [String]
    }

    /// Parses pasted recipe text into structured parts.
    ///
    /// Handles common formats including Xiaohongshu-style Chinese recipes:
    /// - Numbered steps: "1. Do this", "1) Do this", "Step 1: Do this"
    /// - Bulleted steps: "- Do this", "• Do this", "* Do this"
    /// - Emoji keycap numbers: 1⃣️ through 🔟
    /// - Circled numbers: ①②③...
    /// - Section headers: 🍱所需食材, ⭕做法步骤, ♨️注意事项, etc.
    static func parse(_ text: String) -> ParsedRecipe {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ParsedRecipe(title: "", description: "", ingredients: "", steps: [], tips: [])
        }

        let lines = trimmed.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !isIgnoredLine($0) }

        guard !lines.isEmpty else {
            return ParsedRecipe(title: "", description: "", ingredients: "", steps: [], tips: [])
        }

        // Parse into sections
        var title = ""
        var descriptionParts: [String] = []
        var ingredients = ""
        var steps: [String] = []
        var tips: [String] = []
        var currentSection: Section = .header

        for line in lines {
            // Check if this line is a section header
            if let newSection = detectSectionHeader(line) {
                currentSection = newSection
                continue
            }

            // Try to extract a numbered/bulleted item
            let stepText = extractNumberedItem(from: line)

            switch currentSection {
            case .header:
                if title.isEmpty {
                    title = line
                } else {
                    descriptionParts.append(line)
                }
            case .ingredients:
                if ingredients.isEmpty {
                    ingredients = line
                } else {
                    ingredients += "\n" + line
                }
            case .steps:
                let content = stepText ?? line
                steps.append(content)
            case .tips:
                let content = stepText ?? line
                tips.append(content)
            }
        }

        // If no explicit steps section was found, try to extract steps from all lines
        if steps.isEmpty {
            var foundSteps: [String] = []
            var prefix: [String] = []
            var foundFirst = false

            for line in lines {
                if let stepText = extractNumberedItem(from: line) {
                    foundFirst = true
                    foundSteps.append(stepText)
                } else if !foundFirst {
                    prefix.append(line)
                } else {
                    // Continuation of previous step
                    if !foundSteps.isEmpty {
                        foundSteps[foundSteps.count - 1] += "\n" + line
                    }
                }
            }

            if !foundSteps.isEmpty {
                steps = foundSteps
                if title.isEmpty {
                    title = prefix.first ?? ""
                    descriptionParts = Array(prefix.dropFirst())
                }
            } else {
                // No structure detected at all — treat each line as a step
                steps = lines
                title = ""
                descriptionParts = []
            }
        }

        return ParsedRecipe(
            title: title,
            description: descriptionParts.joined(separator: "\n"),
            ingredients: ingredients,
            steps: steps,
            tips: tips
        )
    }

    // MARK: - Section Detection

    private enum Section {
        case header, ingredients, steps, tips
    }

    /// Detects if a line is a section header and returns the section type.
    /// Section headers are short lines (typically under 20 chars of actual text)
    /// that label a section, often prefixed with emoji.
    private static func detectSectionHeader(_ line: String) -> Section? {
        // Strip leading emoji/symbols to get the text content
        let textContent = line.unicodeScalars
            .drop(while: { $0.properties.isEmoji || $0.properties.isEmojiPresentation || $0 == " " })
            .map { Character($0) }
        let textStr = String(textContent).trimmingCharacters(in: .whitespaces)

        // Section headers are typically short labels, not full sentences.
        // If the text portion is long (>15 chars without the emoji prefix), it's probably content.
        let isShortLabel = textStr.count <= 15

        guard isShortLabel else { return nil }

        let lower = line.lowercased()

        // Ingredients section markers
        let ingredientMarkers = ["所需食材", "食材", "材料", "用料", "ingredients", "配料"]
        for marker in ingredientMarkers {
            if lower.contains(marker) { return .ingredients }
        }

        // Steps section markers
        let stepMarkers = ["做法步骤", "做法", "步骤", "制作方法", "制作步骤", "instructions", "directions", "steps", "method"]
        for marker in stepMarkers {
            if lower.contains(marker) { return .steps }
        }

        // Tips section markers
        let tipMarkers = ["注意事项", "小贴士", "小提示", "tips", "notes", "温馨提示"]
        for marker in tipMarkers {
            if lower.contains(marker) { return .tips }
        }

        return nil
    }

    // MARK: - Line Classification

    /// Returns true for lines that should be skipped entirely.
    private static func isIgnoredLine(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)

        // Separator lines (just dashes, dots, etc.)
        if trimmed.allSatisfy({ $0 == "-" || $0 == "—" || $0 == "." || $0 == "=" || $0 == " " }) {
            return true
        }

        // Social media mentions lines (starts with @mentions or ⭐@)
        let stripped = trimmed.unicodeScalars.filter { !$0.properties.isEmojiPresentation }.map { Character($0) }
        let strippedStr = String(stripped).trimmingCharacters(in: .whitespaces)
        if strippedStr.hasPrefix("@") && !strippedStr.contains(where: { $0 == ":" || $0 == "：" }) {
            return true
        }

        return false
    }

    // MARK: - Numbered Item Extraction

    /// Keycap emoji number sequences: 1⃣️ through 9️⃣ and 🔟
    /// Note: The order of VS16 (U+FE0F) and combining enclosing keycap (U+20E3)
    /// varies depending on the source — some texts use digit+20E3+FE0F, others
    /// use digit+FE0F+20E3. We handle all variants.
    private static let keycapNumbers: [String] = {
        var result: [String] = []
        for digit in 0...9 {
            // Standard: digit + VS16 + keycap
            result.append("\(digit)\u{FE0F}\u{20E3}")
            // Variant: digit + keycap + VS16
            result.append("\(digit)\u{20E3}\u{FE0F}")
            // Minimal: digit + keycap only
            result.append("\(digit)\u{20E3}")
        }
        result.append("🔟") // Keycap 10
        return result
    }()

    private static let circledNumbers: [Character] = [
        "①", "②", "③", "④", "⑤", "⑥", "⑦", "⑧", "⑨", "⑩",
        "⑪", "⑫", "⑬", "⑭", "⑮", "⑯", "⑰", "⑱", "⑲", "⑳"
    ]

    /// Tries to extract item text from a line by stripping common prefixes.
    static func extractNumberedItem(from line: String) -> String? {
        // Check keycap emoji numbers (1⃣️, 2⃣️, ..., 🔟)
        for keycap in keycapNumbers {
            if line.hasPrefix(keycap) {
                let rest = String(line.dropFirst(keycap.count)).trimmingCharacters(in: .whitespaces)
                if !rest.isEmpty { return rest }
            }
        }

        // Check circled numbers (①, ②, ...)
        if let first = line.first, circledNumbers.contains(first) {
            let rest = String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
            if !rest.isEmpty { return rest }
        }

        // Regex-based patterns
        let patterns: [String] = [
            // "1. text", "12. text"
            #"^\d+\.\s+"#,
            // "1) text", "12) text"
            #"^\d+\)\s+"#,
            // "1、text" (Chinese enumeration comma)
            #"^\d+、\s*"#,
            // "Step 1: text", "Step 1. text", "step 1 - text"
            #"^[Ss]tep\s*\d+[.:：\-]\s*"#,
            // "- text", "* text", "• text" (with actual content after)
            #"^[-\*•]\s+"#,
        ]

        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern),
               let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) {
                let afterPrefix = String(line[Range(match.range, in: line)!.upperBound...])
                    .trimmingCharacters(in: .whitespaces)
                if !afterPrefix.isEmpty {
                    return afterPrefix
                }
            }
        }

        return nil
    }
}
