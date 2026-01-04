//
//  WaveformView.swift
//  Hyasynth
//
//  Real-time scrolling waveform visualization
//

import SwiftUI

struct WaveformView: View {
    let samples: [Float]
    let scrollTime: TimeInterval

    private let scrollSpeed: CGFloat = 10 // pixels per second

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: HyaLayout.cornerRadius)
                    .fill(HyaTheme.bgTertiary)

                // Waveform path
                waveformPath(in: geo)
                    .stroke(HyaTheme.accent, lineWidth: 1.5)
            }
        }
    }

    private func waveformPath(in geometry: GeometryProxy) -> Path {
        Path { path in
            guard !samples.isEmpty else { return }

            let width = geometry.size.width
            let height = geometry.size.height
            let midY = height / 2
            let sampleCount = samples.count
            guard sampleCount > 0 else { return }

            // Calculate scroll offset (continuous left scroll, no wrapping)
            let totalOffset = CGFloat(scrollTime) * scrollSpeed

            // Number of samples to display
            // Higher resolution: show more samples per pixel
            let samplesPerPixel = max(1.0, CGFloat(sampleCount) / width)

            var hasMovedToStart = false

            // Draw waveform - right edge always shows the newest available data
            for pixelX in 0..<Int(width) {
                // Calculate which sample to read for this pixel
                // Right edge (pixelX = width-1) should map to the newest sample
                // Left edge (pixelX = 0) should map to older samples

                // Distance from right edge
                let pixelsFromRight = width - 1 - CGFloat(pixelX)

                // Calculate sample index (newest samples are at the end of the array)
                // Add scroll offset to shift the view window
                let sampleOffset = pixelsFromRight * samplesPerPixel - totalOffset
                let sampleIndex = Int(CGFloat(sampleCount - 1) - sampleOffset)

                // Only draw if sample is valid (no wrapping)
                guard sampleIndex >= 0 && sampleIndex < sampleCount else { continue }

                // Get sample value and map to Y coordinate
                let sample = samples[sampleIndex]
                let clampedSample = max(-1.0, min(1.0, sample))

                // Map sample to Y position (inverted: -1.0 at bottom, +1.0 at top)
                let y = midY - (CGFloat(clampedSample) * midY * 0.9)

                let point = CGPoint(x: CGFloat(pixelX), y: y)

                if !hasMovedToStart {
                    path.move(to: point)
                    hasMovedToStart = true
                } else {
                    path.addLine(to: point)
                }
            }
        }
    }
}

#Preview {
    VStack {
        // Preview with test data
        WaveformView(
            samples: (0..<12000).map { i in
                sin(Float(i) * 0.05) * 0.5
            },
            scrollTime: 0.0
        )
        .frame(height: 70)
        .padding()
    }
    .background(HyaTheme.bgPrimary)
    .preferredColorScheme(.dark)
}
