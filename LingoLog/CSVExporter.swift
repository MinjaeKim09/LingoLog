import Foundation

enum CSVExporter {
    static func vocabularyExport(_ words: [WordEntry]) -> String {
        let header = ["Word", "Translation", "Language", "Context", "Date Added", "Mastery Level", "Review Count", "Is Mastered"]
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let rows = words.map { word in
            [
                safeSpreadsheetText(word.word ?? ""),
                safeSpreadsheetText(word.translation ?? ""),
                safeSpreadsheetText(word.language ?? ""),
                safeSpreadsheetText(word.context ?? ""),
                word.dateAdded.map(formatter.string(from:)) ?? "",
                String(word.masteryLevel), String(word.reviewCount), String(word.isMastered)
            ]
        }
        return ([header] + rows).map { $0.map(escape).joined(separator: ",") }.joined(separator: "\r\n") + "\r\n"
    }

    private static func safeSpreadsheetText(_ value: String) -> String {
        guard let first = value.first, "=+-@".contains(first) else { return value }
        return "'" + value
    }

    private static func escape(_ value: String) -> String {
        "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
