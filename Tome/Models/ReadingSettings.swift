import SwiftUI
import UIKit

// MARK: - Page Theme

enum PageTheme: String, CaseIterable, Sendable {
    case white
    case sepia
    case gray
    case black

    var displayName: String {
        rawValue.capitalized
    }

    var backgroundColor: Color {
        switch self {
        case .white: Color(red: 0.98, green: 0.98, blue: 0.97)
        case .sepia: Color(red: 0.96, green: 0.92, blue: 0.84)
        case .gray: Color(red: 0.22, green: 0.22, blue: 0.24)
        case .black: Color(red: 0.08, green: 0.08, blue: 0.08)
        }
    }

    var textColor: Color {
        switch self {
        case .white: Color(red: 0.15, green: 0.15, blue: 0.15)
        case .sepia: Color(red: 0.30, green: 0.22, blue: 0.12)
        case .gray: Color(red: 0.85, green: 0.85, blue: 0.83)
        case .black: Color(red: 0.82, green: 0.82, blue: 0.80)
        }
    }

    var secondaryTextColor: Color {
        switch self {
        case .white: Color(red: 0.45, green: 0.45, blue: 0.45)
        case .sepia: Color(red: 0.50, green: 0.42, blue: 0.32)
        case .gray: Color(red: 0.60, green: 0.60, blue: 0.58)
        case .black: Color(red: 0.55, green: 0.55, blue: 0.53)
        }
    }

    var uiTextColor: UIColor {
        switch self {
        case .white: UIColor(red: 0.15, green: 0.15, blue: 0.15, alpha: 1)
        case .sepia: UIColor(red: 0.30, green: 0.22, blue: 0.12, alpha: 1)
        case .gray: UIColor(red: 0.85, green: 0.85, blue: 0.83, alpha: 1)
        case .black: UIColor(red: 0.82, green: 0.82, blue: 0.80, alpha: 1)
        }
    }

    var uiSecondaryTextColor: UIColor {
        switch self {
        case .white: UIColor(red: 0.45, green: 0.45, blue: 0.45, alpha: 1)
        case .sepia: UIColor(red: 0.50, green: 0.42, blue: 0.32, alpha: 1)
        case .gray: UIColor(red: 0.60, green: 0.60, blue: 0.58, alpha: 1)
        case .black: UIColor(red: 0.55, green: 0.55, blue: 0.53, alpha: 1)
        }
    }

    var previewColor: Color {
        switch self {
        case .white: .white
        case .sepia: Color(red: 0.96, green: 0.92, blue: 0.84)
        case .gray: Color(red: 0.30, green: 0.30, blue: 0.32)
        case .black: .black
        }
    }

    var cssBackgroundColor: String {
        switch self {
        case .white: "rgb(250, 250, 247)"
        case .sepia: "rgb(245, 235, 214)"
        case .gray: "rgb(56, 56, 61)"
        case .black: "rgb(20, 20, 20)"
        }
    }

    var cssTextColor: String {
        switch self {
        case .white: "rgb(38, 38, 38)"
        case .sepia: "rgb(77, 56, 31)"
        case .gray: "rgb(217, 217, 212)"
        case .black: "rgb(209, 209, 204)"
        }
    }

    var cssSecondaryTextColor: String {
        switch self {
        case .white: "rgb(115, 115, 115)"
        case .sepia: "rgb(128, 107, 82)"
        case .gray: "rgb(153, 153, 148)"
        case .black: "rgb(140, 140, 135)"
        }
    }
}

// MARK: - Serif Font

enum SerifFont: String, CaseIterable, Sendable {
    case georgia = "Georgia"
    case palatino = "Palatino"
    case baskerville = "Baskerville"
    case iowanOldStyle = "IowanOldStyle-Roman"
    case charter = "Charter-Roman"
    case timesNewRoman = "TimesNewRomanPSMT"

    var displayName: String {
        switch self {
        case .georgia: "Georgia"
        case .palatino: "Palatino"
        case .baskerville: "Baskerville"
        case .iowanOldStyle: "Iowan Old Style"
        case .charter: "Charter"
        case .timesNewRoman: "Times New Roman"
        }
    }

    var uiFont: UIFont {
        UIFont(name: rawValue, size: 18) ?? .systemFont(ofSize: 18)
    }

    var cssName: String {
        switch self {
        case .georgia: "Georgia, serif"
        case .palatino: "Palatino, 'Palatino Linotype', serif"
        case .baskerville: "Baskerville, serif"
        case .iowanOldStyle: "'Iowan Old Style', serif"
        case .charter: "Charter, serif"
        case .timesNewRoman: "'Times New Roman', Times, serif"
        }
    }
}

// MARK: - Reading Settings

@Observable
class ReadingSettings {
    var fontSize: Double {
        didSet { UserDefaults.standard.set(fontSize, forKey: "tome_fontSize") }
    }

    var fontFamily: String {
        didSet { UserDefaults.standard.set(fontFamily, forKey: "tome_fontFamily") }
    }

    var pageThemeRaw: String {
        didSet { UserDefaults.standard.set(pageThemeRaw, forKey: "tome_pageTheme") }
    }

    var lineSpacing: Double {
        didSet { UserDefaults.standard.set(lineSpacing, forKey: "tome_lineSpacing") }
    }

    init() {
        let defaults = UserDefaults.standard
        let storedFontSize = defaults.double(forKey: "tome_fontSize")
        self.fontSize = storedFontSize > 0 ? storedFontSize : 19
        self.fontFamily = defaults.string(forKey: "tome_fontFamily") ?? SerifFont.georgia.rawValue
        self.pageThemeRaw = defaults.string(forKey: "tome_pageTheme") ?? PageTheme.sepia.rawValue
        let storedLineSpacing = defaults.double(forKey: "tome_lineSpacing")
        self.lineSpacing = storedLineSpacing > 0 ? storedLineSpacing : 7
    }

    var theme: PageTheme {
        get { PageTheme(rawValue: pageThemeRaw) ?? .sepia }
        set { pageThemeRaw = newValue.rawValue }
    }

    var serifFont: SerifFont {
        get { SerifFont(rawValue: fontFamily) ?? .georgia }
        set { fontFamily = newValue.rawValue }
    }

    var font: Font {
        .custom(fontFamily, size: fontSize)
    }

    var uiFont: UIFont {
        UIFont(name: fontFamily, size: fontSize) ?? .systemFont(ofSize: fontSize)
    }

    var titleFont: Font {
        .custom(fontFamily, size: fontSize * 1.6).bold()
    }

    var sectionFont: Font {
        .custom(fontFamily, size: fontSize * 1.25).bold()
    }
}
