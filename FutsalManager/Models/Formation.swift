import Foundation
import CoreGraphics

struct FormationPosition: Identifiable, Hashable {
    let key: String
    let label: String
    let unitX: CGFloat   // 0.0–1.0, origin top-left
    let unitY: CGFloat   // 0.0–1.0, origin top-left
    var id: String { key }
}

struct Formation: Identifiable, Hashable {
    let name: String
    let positions: [FormationPosition]
    var id: String { name }

    static let balanced = Formation(name: "2-2 Balanced", positions: [
        .init(key: "GK",  label: "GK",    unitX: 0.50, unitY: 0.85),
        .init(key: "LB",  label: "LB",    unitX: 0.28, unitY: 0.62),
        .init(key: "RB",  label: "RB",    unitX: 0.72, unitY: 0.62),
        .init(key: "LW",  label: "LW",    unitX: 0.28, unitY: 0.28),
        .init(key: "RW",  label: "RW",    unitX: 0.72, unitY: 0.28),
    ])

    static let pivot = Formation(name: "3-1 Pivot", positions: [
        .init(key: "GK",    label: "GK",    unitX: 0.50, unitY: 0.85),
        .init(key: "L",     label: "L",     unitX: 0.20, unitY: 0.60),
        .init(key: "C",     label: "C",     unitX: 0.50, unitY: 0.58),
        .init(key: "R",     label: "R",     unitX: 0.80, unitY: 0.60),
        .init(key: "PIVOT", label: "Pivot", unitX: 0.50, unitY: 0.22),
    ])

    static let diamond = Formation(name: "1-2-1 Diamond", positions: [
        .init(key: "GK",    label: "GK",    unitX: 0.50, unitY: 0.85),
        .init(key: "DEF",   label: "Def",   unitX: 0.50, unitY: 0.65),
        .init(key: "LM",    label: "LM",    unitX: 0.25, unitY: 0.48),
        .init(key: "RM",    label: "RM",    unitX: 0.75, unitY: 0.48),
        .init(key: "PIVOT", label: "Pivot", unitX: 0.50, unitY: 0.25),
    ])

    static let all: [Formation] = [.balanced, .pivot, .diamond]

    static func named(_ name: String) -> Formation {
        all.first { $0.name == name } ?? .balanced
    }
}
