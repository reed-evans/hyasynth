//
//  ContentView.swift
//  Hyasynth
//
//  Main app container with view switching and transport
//

import SwiftUI

struct ContentView: View {
    @StateObject private var manager = SessionManager()
    
    var body: some View {
        VStack(spacing: 0) {
            // Top bar - view switcher
            topBar
            
            // Main content area
            mainContent
            
            // Transport bar
            TransportView(manager: manager)
        }
        .background(HyaTheme.bgDeep)
        .preferredColorScheme(.dark)
    }
    
    // MARK: - Top Bar
    
    private var topBar: some View {
        HStack(spacing: 0) {
            // Logo/Title
            Text("HYASYNTH")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(HyaTheme.accent)
                .padding(.horizontal, HyaSpacing.lg)
            
            Spacer()
            
            // View mode switcher
            viewSwitcher
            
            Spacer()
            
            // Status indicators
            statusIndicators
        }
        .frame(height: 44)
        .background(HyaTheme.bgPrimary)
        .overlay(
            Rectangle()
                .fill(HyaTheme.bgTertiary)
                .frame(height: 1),
            alignment: .bottom
        )
    }
    
    private var viewSwitcher: some View {
        HStack(spacing: 2) {
            ForEach(ViewMode.allCases, id: \.self) { mode in
                Button(action: { manager.viewMode = mode }) {
                    Text(mode.rawValue.uppercased())
                        .font(.hyaLabel)
                        .foregroundColor(manager.viewMode == mode ? HyaTheme.bgDeep : HyaTheme.textSecondary)
                        .padding(.horizontal, HyaSpacing.md)
                        .padding(.vertical, HyaSpacing.sm)
                        .background(manager.viewMode == mode ? HyaTheme.accent : HyaTheme.bgTertiary)
                        .cornerRadius(HyaLayout.cornerRadius)
                }
            }
        }
    }
    
    private var statusIndicators: some View {
        HStack(spacing: HyaSpacing.md) {
            // CPU load
            HStack(spacing: 4) {
                Text("CPU")
                    .font(.hyaLabel)
                    .foregroundColor(HyaTheme.textMuted)
                Text(String(format: "%.0f%%", manager.cpuLoad * 100))
                    .font(.hyaLabel)
                    .foregroundColor(manager.cpuLoad > 0.8 ? HyaTheme.recording : HyaTheme.textSecondary)
                    .monospacedDigit()
            }
            
            // Active voices
            HStack(spacing: 4) {
                Text("VOICES")
                    .font(.hyaLabel)
                    .foregroundColor(HyaTheme.textMuted)
                Text("\(manager.activeVoices)")
                    .font(.hyaLabel)
                    .foregroundColor(HyaTheme.textSecondary)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, HyaSpacing.lg)
    }
    
    // MARK: - Main Content
    
    @ViewBuilder
    private var mainContent: some View {
        switch manager.viewMode {
        case .session:
            SessionView(manager: manager)
        case .arrangement:
            ArrangementView(manager: manager)
        case .keyboard:
            KeyboardView(manager: manager)
        }
    }
}

#Preview {
    ContentView()
}
