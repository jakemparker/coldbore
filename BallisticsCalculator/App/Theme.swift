import CoreText
import SwiftUI
import UIKit

/// Elite Ballistics visual language: condensed uppercase headers (Barlow Condensed),
/// monospaced data (IBM Plex Mono), system text for body, blaze-orange accent on a
/// warm light background with a charcoal header band.
enum Brand {
    /// Blaze orange accent (#FF6B1A).
    static let blaze = Color(red: 1.0, green: 107 / 255, blue: 26 / 255)
    /// Header band / dark surfaces (#1C1F21).
    static let charcoal = Color(red: 28 / 255, green: 31 / 255, blue: 33 / 255)
    /// Screen background: warm off-white, near-black in dark mode.
    static let background = Color(light: .init(red: 0.949, green: 0.945, blue: 0.925, alpha: 1),
                                  dark: .init(red: 0.043, green: 0.047, blue: 0.051, alpha: 1))
    /// Card surface.
    static let surface = Color(light: .white, dark: .init(red: 0.090, green: 0.098, blue: 0.106, alpha: 1))
    /// Hairline borders.
    static let hairline = Color.primary.opacity(0.09)
}

extension Color {
    init(light: UIColor, dark: UIColor) {
        self.init(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

extension Font {
    enum DisplayWeight: String { case medium = "Medium", semibold = "SemiBold", bold = "Bold" }
    enum MonoWeight: String { case regular = "Regular", medium = "Medium", semibold = "SemiBold" }

    /// Condensed display face for headers and big numbers. Scales with Dynamic Type.
    static func display(_ size: CGFloat, _ weight: DisplayWeight = .bold, relativeTo style: TextStyle = .title) -> Font {
        .custom("BarlowCondensed-\(weight.rawValue)", size: size, relativeTo: style)
    }

    /// Monospaced face for data labels and readouts.
    static func mono(_ size: CGFloat, _ weight: MonoWeight = .medium, relativeTo style: TextStyle = .caption) -> Font {
        .custom("IBMPlexMono-\(weight.rawValue)", size: size, relativeTo: style)
    }
}

enum Theme {
    /// Registers bundled fonts (Resources/Fonts) so `Font.custom` can find them.
    static func registerFonts() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    /// Navigation titles in the display face.
    static func applyAppearance() {
        let large = UIFont(name: "BarlowCondensed-Bold", size: 40) ?? .boldSystemFont(ofSize: 34)
        let inline = UIFont(name: "BarlowCondensed-SemiBold", size: 21) ?? .boldSystemFont(ofSize: 17)
        let nav = UINavigationBar.appearance()
        nav.largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: large), .kern: 0.5]
        nav.titleTextAttributes = [.font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: inline), .kern: 0.4]
    }
}

/// Small uppercase section label ("TARGET RANGE").
struct SectionLabel: View {
    let text: String
    var color: Color = .secondary
    init(_ text: String, color: Color = .secondary) { self.text = text; self.color = color }

    var body: some View {
        Text(text.uppercased())
            .font(.display(15, .semibold, relativeTo: .caption))
            .tracking(1.1)
            .foregroundStyle(color)
    }
}
