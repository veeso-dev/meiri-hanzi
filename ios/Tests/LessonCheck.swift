import Foundation
@testable import Meiri_Hanzi

/// Content checks that keep unfinished lessons out of a release.
enum LessonCheck {
    static let maxMeaningLength = 24

    /// One message per problem, in lesson order. Empty means shippable.
    static func problems(in lessons: [Lesson], strokes: StrokeBook) -> [String] {
        var seen = Set<String>()
        var found: [String] = []
        for lesson in lessons {
            let c = lesson.character
            if !seen.insert(c).inserted {
                found.append("\(c): duplicate character")
            }
            let scalars = c.unicodeScalars
            if scalars.count != 1 || !scalars.allSatisfy(\.properties.isIdeographic) {
                found.append("\(c): character must be a single Hanzi")
            }
            if lesson.readings.isEmpty {
                found.append("\(c): missing readings")
            }
            for (index, reading) in lesson.readings.enumerated() {
                let n = index + 1
                if isBlank(reading.pinyin) || hasToneNumbers(reading.pinyin) {
                    found.append("\(c): reading \(n) pinyin must use tone marks")
                }
                if !hasValidMeanings(reading.meanings) {
                    found.append("\(c): reading \(n) needs one or two distinct short meanings")
                }
            }
            for (index, word) in lesson.words.enumerated() {
                let n = index + 1
                if isIncomplete(word) {
                    found.append("\(c): word \(n) is incomplete")
                }
                if !word.chinese.contains(c) {
                    found.append("\(c): word \(n) does not contain \(c)")
                }
            }
            if let sentence = lesson.sentence {
                if isIncomplete(sentence) {
                    found.append("\(c): sentence is incomplete")
                }
                if !sentence.chinese.contains(c) {
                    found.append("\(c): sentence does not contain \(c)")
                }
            }
            if strokes.strokes(for: c).isEmpty {
                found.append("\(c): stroke data is missing or broken")
            }
        }
        return found
    }

    private static func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private static func hasToneNumbers(_ pinyin: String) -> Bool {
        pinyin.contains(where: \.isNumber)
    }

    private static func isIncomplete(_ example: Lesson.Example) -> Bool {
        isBlank(example.chinese) || isBlank(example.pinyin) || isBlank(example.english)
            || hasToneNumbers(example.pinyin)
    }

    private static func hasValidMeanings(_ meanings: [String]) -> Bool {
        guard (1 ... 2).contains(meanings.count),
              meanings.allSatisfy({ !isBlank($0) && $0.count <= maxMeaningLength })
        else { return false }
        return Set(meanings.map { $0.lowercased() }).count == meanings.count
    }
}
