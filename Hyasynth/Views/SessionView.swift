//
//  SessionView.swift
//  Hyasynth
//
//  Session/Clip Launcher view (Ableton-style grid)
//

import SwiftUI

struct SessionView: View {
    @ObservedObject var manager: SessionManager
    
    let scenesCount = 8  // Number of scene rows
    
    var body: some View {
        VStack(spacing: 0) {
            // Track headers
            trackHeaders
            
            // Clip grid
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 1) {
                    ForEach(0..<scenesCount, id: \.self) { sceneIndex in
                        SceneRow(
                            sceneIndex: sceneIndex,
                            tracks: manager.tracks,
                            onLaunchClip: { trackId, clipIndex in
                                launchClip(trackId: trackId, clipIndex: clipIndex)
                            },
                            onLaunchScene: {
                                launchScene(sceneIndex)
                            }
                        )
                    }
                }
            }
            
            // Master section
            masterSection
        }
        .background(HyaTheme.bgDeep)
    }
    
    // MARK: - Track Headers
    
    private var trackHeaders: some View {
        HStack(spacing: 1) {
            ForEach(manager.tracks) { track in
                TrackHeader(
                    track: track,
                    isSelected: track.id == manager.selectedTrackId,
                    onSelect: { manager.selectedTrackId = track.id }
                )
            }
            
            // Add track
            Button(action: manager.addTrack) {
                Image(systemName: "plus")
                    .font(.system(size: 16))
                    .foregroundColor(HyaTheme.textMuted)
                    .frame(width: 60, height: 48)
                    .background(HyaTheme.bgSecondary)
            }
            
            Spacer()
            
            // Scene launch header
            Text("SCENE")
                .font(.hyaLabel)
                .foregroundColor(HyaTheme.textMuted)
                .frame(width: 60, height: 48)
                .background(HyaTheme.bgSecondary)
        }
    }
    
    // MARK: - Master Section
    
    private var masterSection: some View {
        HStack(spacing: 1) {
            ForEach(manager.tracks) { track in
                TrackMixer(track: track)
            }
            
            Spacer()
        }
        .padding(.top, 1)
        .background(HyaTheme.bgSecondary)
    }
    
    // MARK: - Actions
    
    private func launchClip(trackId: UUID, clipIndex: Int) {
        // TODO: Implement clip playback when engine supports it
        print("Launch clip \(clipIndex) on track \(trackId)")
    }
    
    private func launchScene(_ index: Int) {
        // TODO: Implement scene launch when engine supports it
        print("Launch scene \(index)")
    }
}

// MARK: - Track Header

struct TrackHeader: View {
    let track: Track
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        VStack(spacing: 4) {
            Rectangle()
                .fill(track.color)
                .frame(height: 3)
            
            Text(track.name)
                .font(.hyaLabel)
                .foregroundColor(HyaTheme.textPrimary)
                .lineLimit(1)
            
            Spacer()
        }
        .frame(width: 80, height: 48)
        .background(isSelected ? HyaTheme.bgTertiary : HyaTheme.bgSecondary)
        .onTapGesture(perform: onSelect)
    }
}

// MARK: - Scene Row

struct SceneRow: View {
    let sceneIndex: Int
    let tracks: [Track]
    let onLaunchClip: (UUID, Int) -> Void
    let onLaunchScene: () -> Void
    
    var body: some View {
        HStack(spacing: 1) {
            // Clip slots for each track
            ForEach(tracks) { track in
                ClipSlot(
                    clip: track.sessionClips.indices.contains(sceneIndex) ? track.sessionClips[sceneIndex] : nil,
                    trackColor: track.color,
                    onLaunch: { onLaunchClip(track.id, sceneIndex) }
                )
            }
            
            Spacer()
            
            // Scene launch button
            Button(action: onLaunchScene) {
                Image(systemName: "play.fill")
                    .font(.system(size: 12))
                    .foregroundColor(HyaTheme.textMuted)
                    .frame(width: 60, height: HyaLayout.clipHeight)
                    .background(HyaTheme.bgSecondary)
            }
        }
    }
}

// MARK: - Clip Slot

struct ClipSlot: View {
    let clip: Clip?
    let trackColor: Color
    let onLaunch: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        ZStack {
            if let clip = clip {
                // Filled clip
                VStack(alignment: .leading, spacing: 2) {
                    Text(clip.name)
                        .font(.hyaLabel)
                        .foregroundColor(HyaTheme.textPrimary)
                        .lineLimit(1)
                    
                    // Mini waveform/note visualization
                    ClipPreview(clip: clip, color: trackColor)
                }
                .padding(HyaSpacing.xs)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(trackColor.opacity(0.3))
                .overlay(
                    RoundedRectangle(cornerRadius: HyaLayout.cornerRadius)
                        .stroke(trackColor, lineWidth: 1)
                )
            } else {
                // Empty slot
                RoundedRectangle(cornerRadius: HyaLayout.cornerRadius)
                    .fill(HyaTheme.bgPrimary)
                    .overlay(
                        RoundedRectangle(cornerRadius: HyaLayout.cornerRadius)
                            .stroke(HyaTheme.bgTertiary, lineWidth: 1)
                    )
            }
            
            // Launch button overlay
            if clip != nil || isHovered {
                Button(action: onLaunch) {
                    Image(systemName: clip != nil ? "play.fill" : "plus")
                        .font(.system(size: clip != nil ? 16 : 12))
                        .foregroundColor(clip != nil ? HyaTheme.playing : HyaTheme.textMuted)
                }
                .opacity(isHovered ? 1 : 0.5)
            }
        }
        .frame(width: 80, height: HyaLayout.clipHeight)
        .cornerRadius(HyaLayout.cornerRadius)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Clip Preview

struct ClipPreview: View {
    let clip: Clip
    let color: Color
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(clip.notes.prefix(20)) { note in
                    let x = geo.size.width * CGFloat(note.startBeat / clip.lengthBeats)
                    let w = geo.size.width * CGFloat(note.durationBeats / clip.lengthBeats)
                    let y = geo.size.height * (1 - CGFloat(note.pitch % 24) / 24)
                    
                    Rectangle()
                        .fill(color)
                        .frame(width: max(2, w), height: 2)
                        .offset(x: x, y: y)
                }
            }
        }
        .frame(height: 24)
    }
}

// MARK: - Track Mixer

struct TrackMixer: View {
    let track: Track
    
    var body: some View {
        VStack(spacing: HyaSpacing.xs) {
            // Volume fader (simplified)
            VStack(spacing: 2) {
                Text(String(format: "%.1f", track.volume * 100 - 100))
                    .font(.hyaLabel)
                    .foregroundColor(HyaTheme.textMuted)
                    .monospacedDigit()
                
                ZStack(alignment: .bottom) {
                    Rectangle()
                        .fill(HyaTheme.bgTertiary)
                        .frame(width: 8, height: 60)
                    
                    Rectangle()
                        .fill(track.color)
                        .frame(width: 8, height: 60 * CGFloat(track.volume))
                }
                .cornerRadius(2)
            }
            
            // Mute/Solo
            HStack(spacing: 2) {
                Text("M")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(track.isMuted ? HyaTheme.bgDeep : HyaTheme.textMuted)
                    .frame(width: 16, height: 14)
                    .background(track.isMuted ? HyaTheme.accent : HyaTheme.bgTertiary)
                    .cornerRadius(2)
                
                Text("S")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundColor(track.isSolo ? HyaTheme.bgDeep : HyaTheme.textMuted)
                    .frame(width: 16, height: 14)
                    .background(track.isSolo ? HyaTheme.selected : HyaTheme.bgTertiary)
                    .cornerRadius(2)
            }
        }
        .frame(width: 80, height: 100)
        .padding(.vertical, HyaSpacing.sm)
    }
}

#Preview {
    SessionView(manager: SessionManager())
        .preferredColorScheme(.dark)
}

