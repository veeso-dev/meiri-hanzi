import SwiftUI

struct StrokeBook: Decodable {
    let notice: String
    let strokes: [String: [String]]

    static let shared: StrokeBook? = {
        guard let url = Bundle.main.url(forResource: "strokes", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(StrokeBook.self, from: data)
    }()

    func paths(for character: String) -> [Path] {
        guard let outlines = strokes[character] else { return [] }
        let paths = outlines.compactMap(Self.parse)
        return paths.count == outlines.count ? paths : []
    }

    /// Make Me a Hanzi uses absolute SVG commands with upward-positive Y.
    private static func parse(_ outline: String) -> Path? {
        var tokens = outline.split(separator: " ").makeIterator()
        func point() -> CGPoint? {
            guard let xToken = tokens.next(), let x = Double(xToken),
                  let yToken = tokens.next(), let y = Double(yToken) else { return nil }
            return CGPoint(x: x, y: 900 - y)
        }
        var path = Path()
        while let command = tokens.next() {
            switch command {
            case "M":
                guard let start = point() else { return nil }
                path.move(to: start)
            case "L":
                guard let end = point() else { return nil }
                path.addLine(to: end)
            case "Q":
                guard let control = point(), let end = point() else { return nil }
                path.addQuadCurve(to: end, control: control)
            case "C":
                guard let first = point(), let second = point(), let end = point() else { return nil }
                path.addCurve(to: end, control1: first, control2: second)
            case "Z":
                path.closeSubpath()
            default:
                return nil
            }
        }
        return path.isEmpty ? nil : path
    }
}
