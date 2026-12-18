import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: 1.0
        )
    }
}

enum Theme {
    static let bg = Color(hex: 0x0A0B0E)
    static let s1 = Color(hex: 0x13151B)
    static let s2 = Color(hex: 0x1A1D26)
    static let line = Color(hex: 0x242938)
    static let tx = Color(hex: 0xE8EBF2)
    static let mu = Color(hex: 0x7C859A)
    static let ac = Color(hex: 0x2DD4BF)
    static let ink = Color(hex: 0x04211D)

    static func shift(_ v: String) -> Color {
        switch v {
        case "早班", "白班": return Color(hex: 0xFBBF24)
        case "中班": return Color(hex: 0x38BDF8)
        case "晚班": return Color(hex: 0xC084FC)
        case "夜班": return Color(hex: 0x818CF8)
        case "休": return Color(hex: 0x6B7280)
        case "年假": return Color(hex: 0x34D399)
        case "病假": return Color(hex: 0xF87171)
        case "调休": return Color(hex: 0x2DD4BF)
        default:
            var h: UInt32 = 0
            for u in v.unicodeScalars {
                h = (h &* 31 &+ UInt32(u.value)) % 360
            }
            return Color(hue: Double(h) / 360.0, saturation: 0.7, brightness: 0.68)
        }
    }
}
