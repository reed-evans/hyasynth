//
//  ArrangementView.swift
//  Hyasynth
//
//  Linear timeline arrangement view (DAW-style)
//

import SwiftUI

struct ArrangementView: View {
    @ObservedObject var manager: SessionManager
    
    @State private var horizontalZoom: CGFloat = 40  // pixels per beat
    @State private var scrollOffset: CGFloat = 0
    
    let visibleBars = 16
    
    var body: some View {
        VStack(spacing: 0) {
            // Timeline ruler
            timelineRuler
            
            // Track list with clips
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 1) {
                    ForEach(manager.tracks) { track in
                        TrackLane(
                            track: track,
                            isSelected: track.id == manager.selectedTrackId,
                            pixelsPerBeat: horizontalZoom,
                            playheadBeat: manager.beatPosition,
                            onSelect: { manager.selectedTrackId = track.id }
                        )
                    }
                    
                    // Add track button
                    addTrackButton
                }
            }
        }
        .background(HyaTheme.bgDeep)
    }
    
    // MARK: - Timeline Ruler
    
    private var timelineRuler: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                // Background
                Rectangle()
                    .fill(HyaTheme.bgSecondary)
                
                // Bar markers
                HStack(spacing: 0) {
                    ForEach(0..<visibleBars, id: \.self) { bar in
                        VStack(alignment: .leading) {
                            Text("\(bar + 1)")
                                .font(.hyaLabel)
                                .foregroundColor(HyaTheme.textMuted)
                                .padding(.leading, 4)
                            Spacer()
                        }
                        .frame(width: horizontalZoom * 4)  // 4 beats per bar
                        .overlay(
                            Rectangle()
                                .fill(HyaTheme.bgTertiary)
                                .frame(width: 1),
                            alignment: .leading
                        )
                    }
                }
                .padding(.leading, 100)  // Track header width
                
                // Playhead
                Rectangle()
                    .fill(HyaTheme.accent)
                    .frame(width: 2)
                    .offset(x: 100 + manager.beatPosition * Double(horizontalZoom))
            }
        }
        .frame(height: 24)
    }
    
    // MARK: - Add Track
    
    private var addTrackButton: some View {
        Button(action: manager.addTrack) {
            HStack {
                Image(systemName: "plus")
                Text("Add Track")
            }
            .font(.hyaLabel)
            .foregroundColor(HyaTheme.textMuted)
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .background(HyaTheme.bgSecondary.opacity(0.5))
        }
    }
}

// MARK: - Track Lane

struct TrackLane: View {
    let track: Track
    let isSelected: Bool
    let pixelsPerBeat: CGFloat
    let playheadBeat: Double
    let onSelect: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            // Track header
            trackHeader
            
            // Clip area
            clipArea
        }
        .frame(height: HyaLayout.trackHeight)
        .background(isSelected ? HyaTheme.bgSecondary : HyaTheme.bgPrimary)
        .onTapGesture(perform: onSelect)
    }
    
    private var trackHeader: some View {
        HStack(spacing: HyaSpacing.sm) {
            // Color indicator
            Rectangle()
                .fill(track.color)
                .frame(width: 4)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(track.name)
                    .font(.hyaTitle)
                    .foregroundColor(HyaTheme.textPrimary)
                
                HStack(spacing: HyaSpacing.xs) {
                    // Mute button
                    Button(action: {}) {
                        Text("M")
                            .font(.hyaLabel)
                            .foregroundColor(track.isMuted ? HyaTheme.bgDeep : HyaTheme.textMuted)
                            .frame(width: 20, height: 16)
                            .background(track.isMuted ? HyaTheme.accent : HyaTheme.bgTertiary)
                            .cornerRadius(2)
                    }
                    
                    // Solo button
                    Button(action: {}) {
                        Text("S")
                            .font(.hyaLabel)
                            .foregroundColor(track.isSolo ? HyaTheme.bgDeep : HyaTheme.textMuted)
                            .frame(width: 20, height: 16)
                            .background(track.isSolo ? HyaTheme.selected : HyaTheme.bgTertiary)
                            .cornerRadius(2)
                    }
                }
            }
            
            Spacer()
        }
        .frame(width: 100)
        .padding(.horizontal, HyaSpacing.sm)
        .background(HyaTheme.bgSecondary)
    }
    
    private var clipArea: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                // Grid lines (every bar)
                HStack(spacing: 0) {
                    ForEach(0..<16, id: \.self) { _ in
                        Rectangle()
                            .fill(HyaTheme.bgTertiary)
                            .frame(width: 1)
                            .frame(maxHeight: .infinity)
                        Spacer()
                            .frame(width: pixelsPerBeat * 4 - 1)
                    }
                }
                
                // Clips
                ForEach(track.clips) { clip in
                    ArrangementClipView(clip: clip, pixelsPerBeat: pixelsPerBeat, trackColor: track.color)
                }
                
                // Playhead line
                Rectangle()
                    .fill(HyaTheme.accent)
                    .frame(width: 2)
                    .offset(x: playheadBeat * Double(pixelsPerBeat))
                
                // Empty state
                if track.clips.isEmpty {
                    Text("Drop clips or record here")
                        .font(.hyaLabel)
                        .foregroundColor(HyaTheme.textMuted.opacity(0.5))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
    }
}

// MARK: - Arrangement Clip

struct ArrangementClipView: View {
    let clip: Clip
    let pixelsPerBeat: CGFloat
    let trackColor: Color
    
    var body: some View {
        let width = CGFloat(clip.lengthBeats) * pixelsPerBeat
        
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text(clip.name)
                    .font(.hyaLabel)
                    .foregroundColor(HyaTheme.bgDeep)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .background(trackColor)
            
            // Content area - mini piano roll visualization
            GeometryReader { geo in
                ZStack {
                    Rectangle()
                        .fill(trackColor.opacity(0.3))
                    
                    // Mini note visualization
                    ForEach(clip.notes) { note in
                        let noteHeight = geo.size.height / 24  // 2 octave range
                        let noteY = geo.size.height - CGFloat(note.pitch % 24) * noteHeight
                        let noteX = CGFloat(note.startBeat) * pixelsPerBeat
                        let noteW = CGFloat(note.durationBeats) * pixelsPerBeat
                        
                        Rectangle()
                            .fill(trackColor)
                            .frame(width: max(2, noteW), height: max(2, noteHeight - 1))
                            .offset(x: noteX, y: noteY - noteHeight)
                    }
                }
            }
        }
        .frame(width: width - 2)
        .cornerRadius(HyaLayout.cornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: HyaLayout.cornerRadius)
                .stroke(trackColor, lineWidth: 1)
        )
        .padding(.vertical, 4)
    }
}

#Preview {
    ArrangementView(manager: SessionManager())
        .preferredColorScheme(.dark)
}

