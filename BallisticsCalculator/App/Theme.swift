import CoreText
import SwiftUI
import UIKit

/// Elite Ballistics visual language (option B, technical-outfitter style):
/// heavy uppercase Roboto Condensed headings, Libre Caslon italic for spec notes,
/// ink-black type and controls on white, olive accent, tan chips, near-square corners.
enum Brand {
    /// Olive accent for readouts and highlights (#56632F).
    static let accent = Color(light: .init(red: 86 / 255, green: 99 / 255, blue: 47 / 255, alpha: 1),
                              dark: .init(red: 160 / 255, green: 176 / 255, blue: 104 / 255, alpha: 1))
    /// Ink black for type, rules and primary buttons (#1E1E1E).
    static let ink = Color(light: .init(red: 30 / 255, green: 30 / 255, blue: 30 / 255, alpha: 1),
                           dark: .init(red: 0.94, green: 0.94, blue: 0.93, alpha: 1))
    /// Tan for chips and quiet fills (#D6CFBE).
    static let tan = Color(light: .init(red: 214 / 255, green: 207 / 255, blue: 190 / 255, alpha: 1),
                           dark: .init(red: 0.30, green: 0.28, blue: 0.24, alpha: 1))
    /// Screen background: cool light gray.
    static let background = Color(light: .init(red: 0.957, green: 0.957, blue: 0.949, alpha: 1),
                                  dark: .init(red: 0.067, green: 0.067, blue: 0.067, alpha: 1))
    /// Card surface.
    static let surface = Color(light: .white, dark: .init(red: 0.11, green: 0.11, blue: 0.11, alpha: 1))
    /// Hairline borders.
    static let hairline = Color.primary.opacity(0.12)
    /// Corner radius used everywhere: nearly square.
    static let radius: CGFloat = 4
}

extension Color {
    init(light: UIColor, dark: UIColor) {
        self.init(UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

extension Font {
    enum DisplayWeight { case medium, semibold, bold }
    enum MonoWeight { case regular, medium, semibold }

    /// Heavy condensed face for headers and big numbers (Roboto Condensed).
    static func display(_ size: CGFloat, _ weight: DisplayWeight = .bold, relativeTo style: TextStyle = .title) -> Font {
        let name = switch weight {
        case .medium: "RobotoCondensed-SemiBold"
        case .semibold: "RobotoCondensed-Bold"
        case .bold: "RobotoCondensed-ExtraBold"
        }
        return .custom(name, size: size, relativeTo: style)
    }

    /// Small condensed labels and readouts (the data voice in this theme).
    static func mono(_ size: CGFloat, _ weight: MonoWeight = .medium, relativeTo style: TextStyle = .caption) -> Font {
        let name = switch weight {
        case .regular: "RobotoCondensed-Regular"
        case .medium: "RobotoCondensed-Medium"
        case .semibold: "RobotoCondensed-SemiBold"
        }
        return .custom(name, size: size * 1.12, relativeTo: style)
    }

    /// Editorial serif italic for spec notes (Libre Caslon Text).
    static func serif(_ size: CGFloat, relativeTo style: TextStyle = .caption) -> Font {
        .custom("LibreCaslonText-Italic", size: size, relativeTo: style)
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

    /// Navigation titles: heavy condensed uppercase look.
    static func applyAppearance() {
        let large = UIFont(name: "RobotoCondensed-ExtraBold", size: 36) ?? .boldSystemFont(ofSize: 34)
        let inline = UIFont(name: "RobotoCondensed-Bold", size: 19) ?? .boldSystemFont(ofSize: 17)
        let nav = UINavigationBar.appearance()
        nav.largeTitleTextAttributes = [.font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: large), .kern: 0.6]
        nav.titleTextAttributes = [.font: UIFontMetrics(forTextStyle: .headline).scaledFont(for: inline), .kern: 0.8]
    }
}

/// Small uppercase section label ("TARGET RANGE").
struct SectionLabel: View {
    let text: String
    var color: Color = .secondary
    init(_ text: String, color: Color = .secondary) { self.text = text; self.color = color }

    var body: some View {
        Text(text.uppercased())
            .font(.display(13, .semibold, relativeTo: .caption))
            .tracking(1.2)
            .foregroundStyle(color)
    }
}

/// Secondary button: white with a thin ink outline, near-square corners.
struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, 11).padding(.horizontal, 14)
            .foregroundStyle(Brand.ink)
            .background(Brand.surface.opacity(configuration.isPressed ? 0.6 : 1))
            .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Brand.ink, lineWidth: 1.5))
            .clipShape(RoundedRectangle(cornerRadius: 3))
    }
}
