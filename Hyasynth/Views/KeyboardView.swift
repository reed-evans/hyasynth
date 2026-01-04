//
//  KeyboardView.swift
//  Hyasynth
//
//  Piano keyboard for playing notes + basic synth controls
//

import SwiftUI

struct KeyboardView: View {
    @ObservedObject var manager: SessionManager
    
    // Keyboard state
    @State private var activeNotes: Set<UInt8> = []
    @State private var octave: Int = 4
    
    // Envelope controls
    @State private var attack: Float = 0.01
    @State private var decay: Float = 0.2
    @State private var sustain: Float = 0.5
    @State private var release: Float = 0.3
    
    // Oscillator selection
    @State private var selectedOsc: NodeType = .sawOsc
    
    let keyboardRange = 0..<24  // 2 octaves
    
    var body: some View {
        VStack(spacing: 0) {
            // Synth controls
            synthControls
                .padding(HyaSpacing.lg)

            Spacer()

            // Waveform display
            WaveformView(samples: manager.waveformSamples, scrollTime: manager.waveformScrollTime)
                .frame(height: 70)
                .padding(.horizontal, HyaSpacing.lg)
                .padding(.bottom, HyaSpacing.md)

            // Keyboard
            keyboard
        }
        .background(HyaTheme.bgPrimary)
    }
    
    // MARK: - Synth Controls
    
    private var synthControls: some View {
        VStack(spacing: HyaSpacing.lg) {
            // Oscillator selection
            HStack(spacing: HyaSpacing.sm) {
                Text("OSC")
                    .font(.hyaLabel)
                    .foregroundColor(HyaTheme.textMuted)
                
                ForEach([NodeType.sineOsc, .sawOsc, .squareOsc, .triangleOsc], id: \.rawValue) { osc in
                    Button(action: {
                        selectedOsc = osc
                        manager.setOscillatorType(osc)
                    }) {
                        Text(oscName(osc))
                            .font(.hyaLabel)
                    }
                    .buttonStyle(HyaButtonStyle(isActive: selectedOsc == osc))
                }
                
                Spacer()
                
                // Octave selector
                octaveSelector
            }
            
            // ADSR envelope
            envelopeControls
        }
        .hyaPanel()
        .padding(HyaSpacing.md)
    }
    
    private func oscName(_ type: NodeType) -> String {
        switch type {
        case .sineOsc: return "SIN"
        case .sawOsc: return "SAW"
        case .squareOsc: return "SQR"
        case .triangleOsc: return "TRI"
        default: return "?"
        }
    }
    
    private var octaveSelector: some View {
        HStack(spacing: HyaSpacing.sm) {
            Text("OCT")
                .font(.hyaLabel)
                .foregroundColor(HyaTheme.textMuted)
            
            Button(action: { octave = max(0, octave - 1) }) {
                Image(systemName: "minus")
                    .font(.system(size: 12, weight: .bold))
            }
            .buttonStyle(HyaButtonStyle())
            
            Text("\(octave)")
                .font(.hyaValue)
                .foregroundColor(HyaTheme.textPrimary)
                .frame(width: 24)
            
            Button(action: { octave = min(8, octave + 1) }) {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .bold))
            }
            .buttonStyle(HyaButtonStyle())
        }
    }
    
    private var envelopeControls: some View {
        HStack(spacing: HyaSpacing.xl) {
            EnvelopeKnob(label: "ATK", value: $attack, range: 0.001...2.0) {
                manager.setAttack($0)
            }
            EnvelopeKnob(label: "DEC", value: $decay, range: 0.01...2.0) {
                manager.setDecay($0)
            }
            EnvelopeKnob(label: "SUS", value: $sustain, range: 0...1.0) {
                manager.setSustain($0)
            }
            EnvelopeKnob(label: "REL", value: $release, range: 0.01...4.0) {
                manager.setRelease($0)
            }
            
            Spacer()
            
            // Visual ADSR curve
            ADSRCurveView(attack: attack, decay: decay, sustain: sustain, release: release)
                .frame(width: 120, height: 50)
        }
    }
    
    // MARK: - Keyboard
    
    private var keyboard: some View {
        GeometryReader { geo in
            let whiteKeyWidth = geo.size.width / 7  // 2 octaves = 14 white keys
            let blackKeyWidth = whiteKeyWidth * 0.7 // 0.6 for realistic piano
            
            VStack(alignment: .center, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    // White keys
                    HStack(spacing: 0) {
                        ForEach(whiteKeyIndices[..<7], id: \.self) { index in
                            let note = whiteKeyNote(index)
                            WhiteKey(
                                isPressed: activeNotes.contains(note),
                                onPress: { noteOn(note) },
                                onRelease: { noteOff(note) }
                            )
                            .frame(width: whiteKeyWidth)
                        }
                    }
                    
                    // Black keys
                    let blackKeyOffsets = getBlackKeyOffsets(numWhiteKeys: whiteKeyIndices.count, whiteKeyWidth: whiteKeyWidth, blackKeyWidth: blackKeyWidth)
                    ForEach(0..<7, id: \.self) { i in
                        if hasBlackKey(at: i) {
                            let note = blackKeyNote(at: i)
                            BlackKey(
                                isPressed: activeNotes.contains(note),
                                onPress: { noteOn(note) },
                                onRelease: { noteOff(note) }
                            )
                            .frame(width: blackKeyWidth, height: HyaLayout.blackKeyHeight)
                            .offset(x: blackKeyOffsets[i])
                        } else {
                            Color.clear
                                .frame(width: blackKeyWidth)
                        }
                    }
                }
                .frame(height: HyaLayout.keyHeight, alignment: .top)
                //-------------
                ZStack(alignment: .topLeading) {
                    // White keys
                    HStack(spacing: 0) {
                        ForEach(whiteKeyIndices[7..<14], id: \.self) { index in
                            let note = whiteKeyNote(index)
                            WhiteKey(
                                isPressed: activeNotes.contains(note),
                                onPress: { noteOn(note) },
                                onRelease: { noteOff(note) }
                            )
                            .frame(width: whiteKeyWidth)
                        }
                    }
                    
                    // Black keys
                    let blackKeyOffsets = getBlackKeyOffsets(numWhiteKeys: whiteKeyIndices.count, whiteKeyWidth: whiteKeyWidth, blackKeyWidth: blackKeyWidth)
                    ForEach(7..<14, id: \.self) { i in
                        if hasBlackKey(at: i) {
                            let note = blackKeyNote(at: i)
                            BlackKey(
                                isPressed: activeNotes.contains(note),
                                onPress: { noteOn(note) },
                                onRelease: { noteOff(note) }
                            )
                            .frame(width: blackKeyWidth, height: HyaLayout.blackKeyHeight)
                            .offset(x: blackKeyOffsets[i])
                        } else {
                            Color.clear
                                .frame(width: blackKeyWidth)
                        }
                    }
                }
                .frame(height: HyaLayout.keyHeight, alignment: .top)
            }
        }
        .frame(height: 2*HyaLayout.keyHeight)
    }
    
    // MARK: - Keyboard Helpers
    
    private var whiteKeyIndices: [Int] {
        Array(0..<14)
    }
    
    private func whiteKeyNote(_ index: Int) -> UInt8 {
        // White key pattern per octave: C, D, E, F, G, A, B
        let noteInOctave = [0, 2, 4, 5, 7, 9, 11][index % 7]
        let octaveOffset = index / 7
        return UInt8((octave + octaveOffset) * 12 + noteInOctave)
    }
    
    private func hasBlackKey(at whiteIndex: Int) -> Bool {
        // No black key after E and B
        let position = whiteIndex % 7
        return position != 2 && position != 6
    }
    
    private func blackKeyNote(at whiteIndex: Int) -> UInt8 {
        let position = whiteIndex % 7
        let blackNoteInOctave = [1, 3, -1, 6, 8, 10, -1][position]
        let octaveOffset = whiteIndex / 7
        return UInt8((octave + octaveOffset) * 12 + blackNoteInOctave)
    }
    
    private func getBlackKeyOffsets(numWhiteKeys: Int, whiteKeyWidth: CGFloat, blackKeyWidth: CGFloat) -> [CGFloat] {
        let split = 0.6
        var blackKeyOffsets: [CGFloat] = Array(repeating: 0.0, count: numWhiteKeys)
        
        for i in 0..<numWhiteKeys {
            let position = i % 7
            
            let octaveOffset: CGFloat = switch position {
            case 0:
                whiteKeyWidth - split * blackKeyWidth
            case 1:
                2 * whiteKeyWidth - (1 - split) * blackKeyWidth
            case 3:
                4 * whiteKeyWidth - split * blackKeyWidth
            case 4:
                5 * whiteKeyWidth - blackKeyWidth / 2
            case 5:
                6 * whiteKeyWidth - (1 - split) * blackKeyWidth
            default:
                0.0
            }
            blackKeyOffsets[i] = octaveOffset
        }
        return blackKeyOffsets
    }
    
    private func blackKeyOffset(at index: Int, whiteKeyWidth: CGFloat, blackKeyWidth: CGFloat) -> CGFloat {
        // 0  // Simplified - actual positioning handled by HStack
        whiteKeyWidth * CGFloat(index) + (whiteKeyWidth - blackKeyWidth / 2)
    }
    
    // MARK: - Note Handling
    
    private func noteOn(_ note: UInt8) {
        activeNotes.insert(note)
        manager.noteOn(note, velocity: 0.8)
    }
    
    private func noteOff(_ note: UInt8) {
        activeNotes.remove(note)
        manager.noteOff(note)
    }
}

// MARK: - White Key

struct WhiteKey: View {
    let isPressed: Bool
    let onPress: () -> Void
    let onRelease: () -> Void
    
    var body: some View {
        Rectangle()
            .fill(isPressed ? HyaTheme.keyWhitePressed : HyaTheme.keyWhite)
            .overlay(
                Rectangle()
                    .stroke(HyaTheme.bgTertiary, lineWidth: 0.5)
            )
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed { onPress() }
                    }
                    .onEnded { _ in
                        onRelease()
                    }
            )
    }
}

// MARK: - Black Key

struct BlackKey: View {
    let isPressed: Bool
    let onPress: () -> Void
    let onRelease: () -> Void
    
    var body: some View {
        Rectangle()
            .fill(isPressed ? HyaTheme.keyBlackPressed : HyaTheme.keyBlack)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed { onPress() }
                    }
                    .onEnded { _ in
                        onRelease()
                    }
            )
    }
}

// MARK: - Envelope Knob

struct EnvelopeKnob: View {
    let label: String
    @Binding var value: Float
    let range: ClosedRange<Float>
    let onChange: (Float) -> Void
    
    var body: some View {
        VStack(spacing: HyaSpacing.xs) {
            Text(label)
                .font(.hyaLabel)
                .foregroundColor(HyaTheme.textMuted)
            
            // Simple vertical slider
            GeometryReader { geo in
                ZStack(alignment: .bottom) {
                    // Track
                    RoundedRectangle(cornerRadius: 2)
                        .fill(HyaTheme.bgTertiary)
                    
                    // Fill
                    RoundedRectangle(cornerRadius: 2)
                        .fill(HyaTheme.accent)
                        .frame(height: geo.size.height * CGFloat(normalizedValue))
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            let normalized = 1 - Float(gesture.location.y / geo.size.height)
                            let clamped = max(0, min(1, normalized))
                            value = range.lowerBound + clamped * (range.upperBound - range.lowerBound)
                            onChange(value)
                        }
                )
            }
            .frame(width: 24, height: 60)
            
            Text(formatValue)
                .font(.hyaLabel)
                .foregroundColor(HyaTheme.textSecondary)
                .monospacedDigit()
        }
    }
    
    private var normalizedValue: Float {
        (value - range.lowerBound) / (range.upperBound - range.lowerBound)
    }
    
    private var formatValue: String {
        if value < 0.1 {
            return String(format: "%.0fms", value * 1000)
        } else if value < 1 {
            return String(format: "%.2f", value)
        } else {
            return String(format: "%.1fs", value)
        }
    }
}

// MARK: - ADSR Curve Visualization

struct ADSRCurveView: View {
    let attack: Float
    let decay: Float
    let sustain: Float
    let release: Float
    
    var body: some View {
        GeometryReader { geo in
            Path { path in
                let w = geo.size.width
                let h = geo.size.height
                
                // Normalize times (assume max 2 sec each for visualization)
                let attackX = CGFloat(min(attack / 2, 0.3)) * w
                let decayX = attackX + CGFloat(min(decay / 2, 0.3)) * w
                let sustainY = h * CGFloat(1 - sustain)
                let releaseStart = w * 0.7
                
                path.move(to: CGPoint(x: 0, y: h))
                path.addLine(to: CGPoint(x: attackX, y: 0))  // Attack peak
                path.addLine(to: CGPoint(x: decayX, y: sustainY))  // Decay to sustain
                path.addLine(to: CGPoint(x: releaseStart, y: sustainY))  // Sustain hold
                path.addLine(to: CGPoint(x: w, y: h))  // Release to zero
            }
            .stroke(HyaTheme.accent, lineWidth: 2)
        }
        .background(HyaTheme.bgTertiary.cornerRadius(4))
    }
}

#Preview {
    KeyboardView(manager: SessionManager())
        .preferredColorScheme(.dark)
}

