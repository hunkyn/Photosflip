import SwiftUI

struct CardPalette {
    let back: Color
    let accent: Color
}

/// Colors, fonts, and small helpers for the black photo-theatre look.
enum Theme {
    static let tile = Color(white: 0.13)
    static let paper = Color(red: 0.97, green: 0.95, blue: 0.91)
    static let paperShade = Color(red: 0.86, green: 0.83, blue: 0.77)
    static let ink = Color(red: 0.12, green: 0.11, blue: 0.10)
    static let inkDim = Color(red: 0.12, green: 0.11, blue: 0.10).opacity(0.58)

    static let palettes: [CardPalette] = [
        CardPalette(back: Color(red: 0.20, green: 0.45, blue: 0.96), accent: Color(red: 0.46, green: 0.65, blue: 1.0)),
        CardPalette(back: Color(red: 0.96, green: 0.56, blue: 0.20), accent: Color(red: 1.0, green: 0.72, blue: 0.42)),
        CardPalette(back: Color(red: 0.12, green: 0.68, blue: 0.72), accent: Color(red: 0.39, green: 0.84, blue: 0.86)),
        CardPalette(back: Color(red: 0.93, green: 0.35, blue: 0.55), accent: Color(red: 1.0, green: 0.58, blue: 0.72)),
        CardPalette(back: Color(red: 0.48, green: 0.38, blue: 0.92), accent: Color(red: 0.68, green: 0.60, blue: 1.0)),
        CardPalette(back: Color(red: 0.92, green: 0.74, blue: 0.20), accent: Color(red: 1.0, green: 0.85, blue: 0.45))
    ]

    static func palette(for year: Int) -> CardPalette {
        let count = palettes.count
        return palettes[((year % count) + count) % count]
    }

    static func monthName(_ month: Int) -> String {
        let names = Calendar.current.monthSymbols
        let index = min(max(month - 1, 0), names.count - 1)
        return names[index]
    }

    static func weekdayShort(_ date: Date) -> String {
        let calendar = Calendar.current
        let index = calendar.component(.weekday, from: date) - 1
        let symbols = calendar.shortStandaloneWeekdaySymbols
        guard symbols.indices.contains(index) else { return "" }
        return symbols[index]
    }
}
