import SwiftUI
import UIKit

/// The palette of Asabunko. It follows the iOS system colours, so the app looks like a native Apple app:
/// a lavender-grey grouped background, white cards, and the pink accent of Aidoku.
/// Each colour has a dark form and a light form.
enum Palette {
    static let background = dynamic(dark: 0x000000, light: 0xF2F2F7)
    static let surface = dynamic(dark: 0x1C1C1E, light: 0xFFFFFF)
    static let surfaceHigh = dynamic(dark: 0x2C2C2E, light: 0xFFFFFF)
    static let outline = dynamic(dark: 0x38383A, light: 0xC6C6C8)
    static let accent = dynamic(dark: 0xFF375F, light: 0xFF2D55)
    static let onAccent = dynamic(dark: 0xFFFFFF, light: 0xFFFFFF)
    static let textPrimary = dynamic(dark: 0xFFFFFF, light: 0x000000)
    static let textSecondary = dynamic(dark: 0xAEAEB2, light: 0x6C6C70)
    static let danger = dynamic(dark: 0xFF453A, light: 0xFF3B30)
    /// The space around a page in the reader. It is darker than the background, so that the page stands out.
    static let readerBackground = dynamic(dark: readerDark, light: readerLight)
    static let readerDark: UInt32 = 0x000000, readerLight: UInt32 = 0xF2F2F7

    static func uiColor(dark: UInt32, light: UInt32) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) }
    }

    private static func dynamic(dark: UInt32, light: UInt32) -> Color {
        Color(uiColor: uiColor(dark: dark, light: light))
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// The corner radius of every card, button, and cover. It is rounder than the 8 points of the system,
/// so cards feel soft and native, like the grouped cards of the iOS Settings app.
let corner: CGFloat = 20

/// The space at the left and the right of the content of a screen.
let gutter: CGFloat = 20

/// The system font, so the app reads like a native iOS app. Karla is no longer used.
/// The function keeps its old name and shape, so every call site works unchanged.
enum Karla {
    /// The size follows Dynamic Type: SwiftUI scales it with `style` each time the setting changes.
    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        Font.system(size: size, weight: weight)
    }

    static func uiFont(_ size: CGFloat, _ weight: Font.Weight) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: weight.uiKitWeight)
    }
}

private extension Font.Weight {
    var uiKitWeight: UIFont.Weight {
        switch self {
        case .ultraLight: .ultraLight
        case .thin: .thin
        case .light: .light
        case .medium: .medium
        case .semibold: .semibold
        case .bold: .bold
        case .heavy: .heavy
        case .black: .black
        default: .regular
        }
    }
}

/// A coloured rounded-square icon in the style of the iOS Settings app:
/// a white SF Symbol on a solid colour square.
struct SettingsIcon: View {
    var systemImage: String
    var color: Color

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(color, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

/// The look that the user chooses in Settings.
enum Appearance: String, CaseIterable, Identifiable {
    case system, dark, paper

    var id: String { rawValue }

    var name: String {
        switch self {
        case .system: String(localized: "Device")
        case .dark: String(localized: "Warm dark")
        case .paper: String(localized: "Paper")
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .dark: .dark
        case .paper: .light
        }
    }

    static let key = "appearance"
}

/// The look of every screen and every sheet: the grouped background and the chosen appearance.
private struct AsaScreen: ViewModifier {
    @AppStorage(Appearance.key) private var appearance = Appearance.system

    func body(content: Content) -> some View {
        content
            .background(Palette.background.ignoresSafeArea())
            .foregroundStyle(Palette.textPrimary)
            .tint(Palette.accent)
            .preferredColorScheme(appearance.colorScheme)
    }
}

extension View {
    func asaScreen() -> some View {
        modifier(AsaScreen())
    }

    /// A card with a soft fill and a thin outline.
    func card() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: corner, style: .continuous).stroke(Palette.outline, lineWidth: 0.5))
    }

    /// A form with the colours of the app in place of the grey of the system.
    func asaForm() -> some View {
        scrollContentBackground(.hidden)
            .background(Palette.background.ignoresSafeArea())
            .font(Karla.font(16))
            .listRowBackground(Palette.surface)
    }
}

/// The main button: a soft pill in the accent colour.
struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Karla.font(16, .bold))
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .foregroundStyle(Palette.onAccent)
            .background(Palette.accent, in: Capsule())
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
