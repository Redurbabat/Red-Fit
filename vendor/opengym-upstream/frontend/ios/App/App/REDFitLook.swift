import SwiftUI
import UIKit

/// How the native screens look. `classic` keeps the card layout and colours from before the scenes.
enum RFLook: String, CaseIterable, Identifiable {
    case gorilla, black, classic
    static let key = "redfit.look"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .gorilla: "Gorilla-Grün"
        case .black: "Tiefschwarz"
        case .classic: "Bisher"
        }
    }
    static var current: RFLook {
        get { UserDefaults.standard.string(forKey: key).flatMap(RFLook.init) ?? .gorilla }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }
}

/// Colours follow the chosen look; light mode has its own darker green so text stays readable.
enum RFTheme {
    static var background: Color {
        switch RFLook.current {
        case .gorilla: dynamic(dark: 0x020A03, light: 0xF2F5F1)
        case .black: dynamic(dark: 0x000000, light: 0xF2F5F1)
        case .classic: Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.055, green: 0.067, blue: 0.086, alpha: 1) : .systemGroupedBackground })
        }
    }
    /// Home's cards and the rows of every grouped list share this colour.
    static var card: Color {
        switch RFLook.current {
        case .gorilla: dynamic(dark: 0x0B1D0E, light: 0xFFFFFF)
        case .black: dynamic(dark: 0x141416, light: 0xFFFFFF)
        case .classic: Color(uiColor: .secondarySystemGroupedBackground)
        }
    }
    static var accent: Color {
        RFLook.current == .classic ? Color(red: 0.12, green: 0.75, blue: 0.26) : dynamic(dark: 0x2BE24B, light: 0x0A7A1C)
    }
    /// Text on a filled accent button.
    static var onAccent: Color { dynamic(dark: 0x00140A, light: 0xFFFFFF) }
    static let water = Color(red: 0.16, green: 0.45, blue: 1.0)
    static let radius: CGFloat = 28

    static func dynamic(dark: UInt32, light: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let v = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }
}

/// The one big button of a scene.
struct RFMainButtonStyle: ButtonStyle {
    var fill: Color = RFTheme.accent
    var text: Color = RFTheme.onAccent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).foregroundStyle(text)
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(fill, in: .capsule)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(RFMotion.snappy, value: configuration.isPressed)
    }
}
