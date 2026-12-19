import Foundation
@testable import Meiri_Hanzi
import Testing

private let xing = Lesson.Reading(pinyin: "xíng", meanings: ["go", "okay"])
private let hang = Lesson.Reading(pinyin: "háng", meanings: ["row", "profession"])
private let bank = Lesson.Example(chinese: "银行", pinyin: "yínháng", english: "bank")
private let okay = Lesson.Example(chinese: "行吗？", pinyin: "Xíng ma?", english: "Okay?")

private func walk(
    _ character: String = "行",
    readings: [Lesson.Reading] = [xing, hang],
    words: [Lesson.Example] = [bank],
    sentence: Lesson.Example? = okay
) -> Lesson {
    Lesson(character: character, readings: readings, words: words, sentence: sentence)
}

struct LessonTests {
    @Test func decodesReadingsWordsAndSentence() throws {
        let json = """
        [
          {
            "character": "行",
            "readings": [
              { "pinyin": "xíng", "meanings": ["go", "okay"] },
              { "pinyin": "háng", "meanings": ["row", "profession"] }
            ],
            "words": [
              { "chinese": "银行", "pinyin": "yínháng", "english": "bank" },
              { "chinese": "行人", "pinyin": "xíngrén", "english": "pedestrian" }
            ],
            "sentence": { "chinese": "我们走吧，行吗？", "pinyin": "Wǒmen zǒu ba, xíng ma?", "english": "Shall we go, okay?" }
          },
          { "character": "山", "readings": [{ "pinyin": "shān", "meanings": ["mountain"] }], "words": [] }
        ]
        """
        let lessons = try JSONDecoder().decode([Lesson].self, from: Data(json.utf8))
        #expect(lessons[0].pinyin == "xíng")
        #expect(lessons[0].gloss == "go; okay")
        #expect(lessons[0].readings[1] == Lesson.Reading(pinyin: "háng", meanings: ["row", "profession"]))
        #expect(lessons[0].words.map(\.chinese) == ["银行", "行人"])
        #expect(lessons[0].sentence?.english == "Shall we go, okay?")
        #expect(lessons[1].gloss == "mountain")
        #expect(lessons[1].sentence == nil)
    }

    @Test func lessonWithoutReadingsShowsEmptyGlance() {
        let lesson = Lesson(character: "山", readings: [], words: [], sentence: nil)
        #expect(lesson.pinyin.isEmpty)
        #expect(lesson.gloss.isEmpty)
    }

    @Test(arguments: [
        walk(),
        walk(words: [], sentence: nil),
        walk(readings: [Lesson.Reading(pinyin: "xíng", meanings: [String(repeating: "a", count: 24)])]),
    ])
    func acceptedLessonsHaveNoProblems(lesson: Lesson) throws {
        let book = try #require(StrokeBook.shared)
        #expect(LessonCheck.problems(in: [lesson], strokes: book) == [])
    }

    @Test(arguments: [
        (walk(readings: []), ["行: missing readings"]),
        (walk(readings: [Lesson.Reading(pinyin: "xing2", meanings: ["go"])]), ["行: reading 1 pinyin must use tone marks"]),
        (walk(readings: [xing, Lesson.Reading(pinyin: "háng", meanings: ["row", "line", "trade"])]), ["行: reading 2 needs one or two distinct short meanings"]),
        (walk(readings: [xing, Lesson.Reading(pinyin: "háng", meanings: ["Row", "row"])]), ["行: reading 2 needs one or two distinct short meanings"]),
        (walk(readings: [Lesson.Reading(pinyin: "xíng", meanings: ["go", " "])]), ["行: reading 1 needs one or two distinct short meanings"]),
        (walk(readings: [Lesson.Reading(pinyin: "xíng", meanings: [String(repeating: "a", count: 25)])]), ["行: reading 1 needs one or two distinct short meanings"]),
        (walk(words: [bank, Lesson.Example(chinese: "行人", pinyin: "", english: "pedestrian")]), ["行: word 2 is incomplete"]),
        (walk(words: [Lesson.Example(chinese: "银行", pinyin: "yínháng２", english: "bank")]), ["行: word 1 is incomplete"]),
        (walk(words: [bank, Lesson.Example(chinese: "走路", pinyin: "zǒulù", english: "walk")]), ["行: word 2 does not contain 行"]),
        (walk(sentence: Lesson.Example(chinese: "行吗？", pinyin: "Xíng ma?", english: "")), ["行: sentence is incomplete"]),
        (walk(sentence: Lesson.Example(chinese: "我们走吧。", pinyin: "Wǒmen zǒu ba.", english: "Let's go.")), ["行: sentence does not contain 行"]),
        (walk("A", words: [], sentence: nil), ["A: character must be a single Hanzi", "A: stroke data is missing or broken"]),
        (walk("龘", words: [], sentence: nil), ["龘: stroke data is missing or broken"]),
    ])
    func contentChecksFlag(lesson: Lesson, expected: [String]) throws {
        let book = try #require(StrokeBook.shared)
        #expect(LessonCheck.problems(in: [lesson], strokes: book) == expected)
    }

    @Test func duplicatesAreFlaggedPerExtraCopy() throws {
        let book = try #require(StrokeBook.shared)
        #expect(LessonCheck.problems(in: [walk(), walk(), walk()], strokes: book) == ["行: duplicate character", "行: duplicate character"])
    }

    @Test func brokenStrokeDataIsFlagged() {
        let book = StrokeBook(notice: "", strokes: ["行": ["M 0 0 X 1 1"]], medians: ["行": [[[0, 0], [1, 1]]]])
        #expect(LessonCheck.problems(in: [walk()], strokes: book) == ["行: stroke data is missing or broken"])
    }
}
