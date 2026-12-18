import Foundation
@testable import Meiri_Hanzi
import Testing

struct ScheduleTests {
    let schedule = Schedule.shared
    let utc = TimeZone.gmt

    @Test func completeDeck() throws {
        let lessons = schedule.lessons
        #expect(lessons.count == 120)
        #expect(Set(lessons.map(\.character)).count == lessons.count)
        let book = try #require(StrokeBook.shared)
        #expect(Set(book.strokes.keys) == Set(lessons.map(\.character)))
        #expect(Set(book.medians.keys) == Set(lessons.map(\.character)))
        for lesson in lessons {
            #expect(lesson.character.count == 1)
            #expect(!lesson.pinyin.isEmpty)
            #expect(lesson.meanings.count == 2)
            #expect(lesson.meanings.allSatisfy { !$0.isEmpty })
            let strokes = book.strokes(for: lesson.character)
            #expect(!strokes.isEmpty)
            #expect(strokes.count == book.strokes[lesson.character]?.count)
        }
        #expect(book.strokes(for: "想").count == 13)
        #expect(Bundle.main.url(forResource: "ARPHICPL", withExtension: "TXT") != nil)
    }

    @Test func archiveAndRollover() throws {
        let epoch = try Date("2026-01-01T00:00:00Z", strategy: .iso8601)
        let days = schedule.recent(at: epoch, zone: utc)
        #expect(days.count == 30)
        #expect(Set(days.map { $0.lesson.character }).count == 30)
        #expect(days.first?.lesson == .sample)
        #expect(days[1].lesson == schedule.lessons.last)
        #expect(days.last?.date == epoch.addingTimeInterval(-29 * 86400))
        let cycle = schedule.days(from: epoch, offsets: [120], zone: utc)
        #expect(cycle.first?.lesson == days.first?.lesson)
    }

    @Test(arguments: ["2026-03-08T06:59:59Z", "2026-11-01T05:59:59Z"])
    func widgetMatchesHomeAcrossDST(instant: String) throws {
        let time = try Date(instant, strategy: .iso8601)
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        let timeline = schedule.upcoming(at: time, zone: zone)
        #expect(timeline.count == 8)
        #expect(timeline[1].date.timeIntervalSince(timeline[0].date) != 86400)
        for day in timeline {
            #expect(schedule.recent(at: day.date, zone: zone).first?.lesson == day.lesson)
            let before = schedule.recent(at: day.date.addingTimeInterval(-1), zone: zone)
            #expect(before.first?.lesson != day.lesson)
        }
    }

    @Test func sameLocalDate() throws {
        let instant = try Date("2026-01-01T04:30:00Z", strategy: .iso8601)
        let west = try #require(TimeZone(identifier: "America/New_York"))
        let east = try #require(TimeZone(identifier: "Asia/Shanghai"))
        #expect(schedule.recent(at: instant, zone: west).first?.lesson == schedule.lessons.last)
        #expect(schedule.recent(at: instant, zone: east).first?.lesson == .sample)
    }
}
