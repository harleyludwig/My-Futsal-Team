import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

extension Color {
    /// Parse a hex string like "#RRGGBB" or "#RRGGBBAA". Returns nil on invalid input.
    init?(hex: String) {
        var trimmed = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if trimmed.hasPrefix("#") { trimmed.removeFirst() }

        var value: UInt64 = 0
        guard Scanner(string: trimmed).scanHexInt64(&value) else { return nil }

        let r, g, b, a: Double
        switch trimmed.count {
        case 6:
            r = Double((value >> 16) & 0xFF) / 255.0
            g = Double((value >>  8) & 0xFF) / 255.0
            b = Double( value        & 0xFF) / 255.0
            a = 1.0
        case 8:
            r = Double((value >> 24) & 0xFF) / 255.0
            g = Double((value >> 16) & 0xFF) / 255.0
            b = Double((value >>  8) & 0xFF) / 255.0
            a = Double( value        & 0xFF) / 255.0
        default:
            return nil
        }

        self = Color(.sRGB, red: r, green: g, blue: b, opacity: a)
    }

    /// Convert this Color to a "#RRGGBB" string. Falls back to black on failure.
    /// Channels are clamped to [0,255] — modern iOS ColorPickers can return
    /// wide-gamut (Display P3) values slightly outside [0,1], which without
    /// clamping would produce 3-char hex segments and a malformed string.
    func toHex() -> String {
        #if canImport(UIKit)
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return "#000000" }
        let ri = max(0, min(255, Int(round(r * 255))))
        let gi = max(0, min(255, Int(round(g * 255))))
        let bi = max(0, min(255, Int(round(b * 255))))
        return String(format: "#%02X%02X%02X", ri, gi, bi)
        #else
        return "#000000"
        #endif
    }

    // MARK: - Contrast adjustment

    /// Perceptual luminance (Rec. 709), 0.0 = black, 1.0 = white.
    /// Used by `adjustedForContrast(against:)` to decide whether to nudge.
    var luminance: Double {
        #if canImport(UIKit)
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return Double(0.2126 * r + 0.7152 * g + 0.0722 * b)
        #else
        return 0.5
        #endif
    }

    /// Linearly interpolate this color toward another. fraction=0 returns self,
    /// fraction=1 returns the other color.
    func blended(with other: Color, fraction: Double) -> Color {
        #if canImport(UIKit)
        let a = UIColor(self)
        let b = UIColor(other)
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let f = CGFloat(max(0, min(1, fraction)))
        return Color(
            .sRGB,
            red:   Double(r1 + (r2 - r1) * f),
            green: Double(g1 + (g2 - g1) * f),
            blue:  Double(b1 + (b2 - b1) * f),
            opacity: 1
        )
        #else
        return self
        #endif
    }

    /// Returns a variant of this color guaranteed to be visible against the
    /// current color scheme's background. Black-ish colors get lightened in
    /// dark mode; white-ish colors get darkened in light mode. Everything in
    /// the readable middle returns unchanged.
    func adjustedForContrast(against scheme: ColorScheme) -> Color {
        let l = luminance
        switch scheme {
        case .dark where l < 0.18:
            // Too dark on a dark background — lift it toward white.
            return blended(with: .white, fraction: 0.55)
        case .light where l > 0.82:
            // Too light on a light background — push it toward black.
            return blended(with: .black, fraction: 0.45)
        default:
            return self
        }
    }
}
