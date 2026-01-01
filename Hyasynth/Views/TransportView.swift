//
//  TransportView.swift
//  Hyasynth
//
//  Transport controls bar - play, stop, record, tempo, position
//

import SwiftUI

struct TransportView: View {
    @ObservedObject var manager: SessionManager
    
    var body: some View {
        HStack(spacing: HyaSpacing.md) {
            // Position display
            positionDisplay
            
            Spacer()
            
            // Transport buttons
            transportButtons
            
            Spacer()
            
            // Tempo
            tempoControl
            
            // Meters
            meterView
        }
        .padding(.horizontal, HyaSpacing.lg)
        .frame(height: HyaLayout.transportHeight)
        .background(HyaTheme.bgPrimary)
    }
    
    // MARK: - Position Display
    
    private var positionDisplay: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("POSITION")
                .font(.hyaLabel)
                .foregroundColor(HyaTheme.textMuted)
            
            Text(formatBeatPosition(manager.beatPosition))
                .font(.hyaMonoLarge)
                .foregroundColor(HyaTheme.textPrimary)
                .monospacedDigit()
        }
        .frame(width: 100, alignment: .leading)
    }
    
    private func formatBeatPosition(_ beats: Double) -> String {
        let bar = Int(beats / 4) + 1
        let beat = Int(beats.truncatingRemainder(dividingBy: 4)) + 1
        return String(format: "%d.%d", bar, beat)
    }
    
    // MARK: - Transport Buttons
    
    private var transportButtons: some View {
        HStack(spacing: HyaSpacing.sm) {
            // Stop
            Button(action: { manager.stop(); manager.seek(to: 0) }) {
                Image(systemName: "stop.fill")
                    .font(.system(size: 14))
            }
            .buttonStyle(TransportButtonStyle())
            
            // Play/Pause
            Button(action: manager.togglePlayback) {
                Image(systemName: manager.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 16))
            }
            .buttonStyle(TransportButtonStyle(isActive: manager.isPlaying, activeColor: HyaTheme.playing))
            
            // Record
            Button(action: manager.toggleRecording) {
                Circle()
                    .fill(manager.isRecording ? HyaTheme.recording : HyaTheme.textMuted)
                    .frame(width: 12, height: 12)
            }
            .buttonStyle(TransportButtonStyle(isActive: manager.isRecording, activeColor: HyaTheme.recording))
        }
    }
    
    // MARK: - Tempo Control
    
    private var tempoControl: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text("BPM")
                .font(.hyaLabel)
                .foregroundColor(HyaTheme.textMuted)
            
            HStack(spacing: 4) {
                Button(action: { manager.setTempo(manager.tempo - 1) }) {
                    Image(systemName: "minus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(HyaTheme.textSecondary)
                }
                
                Text(String(format: "%.0f", manager.tempo))
                    .font(.hyaMonoLarge)
                    .foregroundColor(HyaTheme.accent)
                    .frame(width: 50)
                    .monospacedDigit()
                
                Button(action: { manager.setTempo(manager.tempo + 1) }) {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(HyaTheme.textSecondary)
                }
            }
        }
    }
    
    // MARK: - Meters
    
    private var meterView: some View {
        HStack(spacing: 3) {
            MeterBar(level: manager.peakLeft)
            MeterBar(level: manager.peakRight)
        }
        .frame(width: 24)
    }
}

// MARK: - Transport Button Style

struct TransportButtonStyle: ButtonStyle {
    var isActive: Bool = false
    var activeColor: Color = HyaTheme.accent
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(isActive ? HyaTheme.bgDeep : HyaTheme.textPrimary)
            .frame(width: 36, height: 28)
            .background(isActive ? activeColor : HyaTheme.bgTertiary)
            .cornerRadius(HyaLayout.cornerRadius)
            .opacity(configuration.isPressed ? 0.7 : 1.0)
    }
}

// MARK: - Meter Bar

struct MeterBar: View {
    let level: Float
    
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // Background
                Rectangle()
                    .fill(HyaTheme.bgTertiary)
                
                // Level
                Rectangle()
                    .fill(meterGradient)
                    .frame(height: geo.size.height * CGFloat(min(1, level)))
            }
        }
        .frame(width: 8)
        .cornerRadius(2)
    }
    
    private var meterGradient: LinearGradient {
        LinearGradient(
            colors: [HyaTheme.playing, HyaTheme.accent, HyaTheme.recording],
            startPoint: .bottom,
            endPoint: .top
        )
    }
}

#Preview {
    TransportView(manager: SessionManager())
        .preferredColorScheme(.dark)
}

