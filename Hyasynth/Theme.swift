//
//  Theme.swift
//  Hyasynth
//
//  Minimal, Ableton-inspired design system
//

import SwiftUI

// MARK: - Color Palette

struct HyaTheme {
    // Background layers (darkest to lightest)
    static let bgDeep = Color(hex: 0x0D0D0D)
    static let bgPrimary = Color(hex: 0x1A1A1A)
    static let bgSecondary = Color(hex: 0x252525)
    static let bgTertiary = Color(hex: 0x333333)
    static let bgElevated = Color(hex: 0x404040)
    
    // Text
    static let textPrimary = Color(hex: 0xE6E6E6)
    static let textSecondary = Color(hex: 0x999999)
    static let textMuted = Color(hex: 0x666666)
    
    // Accent - warm amber/orange like Ableton
    static let accent = Color(hex: 0xE8A045)
    static let accentDim = Color(hex: 0xB37830)
    static let accentBright = Color(hex: 0xFFBF60)
    
    // Functional colors
    static let playing = Color(hex: 0x8CD468)  // green
    static let recording = Color(hex: 0xE85C4A) // red
    static let selected = Color(hex: 0x4A90D9)  // blue
    static let muted = Color(hex: 0x5C5C5C)
    
    // Track colors (for clips)
    static let trackColors: [Color] = [
        Color(hex: 0xE8A045),  // amber
        Color(hex: 0x5CA8DC),  // blue
        Color(hex: 0xD45D79),  // rose
        Color(hex: 0x8CD468),  // green
        Color(hex: 0xA77DC2),  // purple
        Color(hex: 0x5DC2B5),  // teal
        Color(hex: 0xDC8C5C),  // orange
        Color(hex: 0xC2C25D),  // lime
    ]
    
    // Keyboard
    static let keyWhite = Color(hex: 0x4C4C4C)
    static let keyWhitePressed = accentDim// Color(hex: 0xCFCFC0)
    static let keyBlack = Color(hex: 0x393939)
    static let keyBlackPressed = accentDim// Color(hex: 0x404040)
}

// MARK: - Typography

extension Font {
    static let hyaMono = Font.system(.body, design: .monospaced)
    static let hyaMonoSmall = Font.system(.caption, design: .monospaced)
    static let hyaMonoLarge = Font.system(.title2, design: .monospaced)
    
    static let hyaLabel = Font.system(size: 10, weight: .medium, design: .monospaced)
    static let hyaValue = Font.system(size: 12, weight: .regular, design: .monospaced)
    static let hyaTitle = Font.system(size: 14, weight: .semibold, design: .monospaced)
}

// MARK: - Spacing

struct HyaSpacing {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

// MARK: - Layout Constants

struct HyaLayout {
    static let cornerRadius: CGFloat = 4
    static let buttonHeight: CGFloat = 32
    static let trackHeight: CGFloat = 64
    static let clipHeight: CGFloat = 56
    static let keyWidth: CGFloat = 44
    static let keyHeight: CGFloat = 140
    static let blackKeyHeight: CGFloat = 77
    static let transportHeight: CGFloat = 48
}

// MARK: - Color Hex Extension

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

// MARK: - View Modifiers

struct HyaPanelStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(HyaTheme.bgSecondary)
            .cornerRadius(HyaLayout.cornerRadius)
    }
}

struct HyaButtonStyle: ButtonStyle {
    var isActive: Bool = false
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.hyaLabel)
            .foregroundColor(isActive ? HyaTheme.bgDeep : HyaTheme.textPrimary)
            .padding(.horizontal, HyaSpacing.md)
            .padding(.vertical, HyaSpacing.sm)
            .background(isActive ? HyaTheme.accent : HyaTheme.bgTertiary)
            .cornerRadius(HyaLayout.cornerRadius)
            .opacity(configuration.isPressed ? 0.7 : 1.0)
    }
}

extension View {
    func hyaPanel() -> some View {
        modifier(HyaPanelStyle())
    }
}

