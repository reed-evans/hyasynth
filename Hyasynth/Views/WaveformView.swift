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

            // Pre-compute: samples per pixel column (constant for this render)
            let samplesPerPixel = max(1, Int(ceil(CGFloat(sampleCount) / width)))

            // Draw DAW-style waveform: min/max vertical bars per pixel column
            for pixelX in 0..<Int(width) {
                // Distance from right edge
                let pixelsFromRight = width - 1 - CGFloat(pixelX)

                // Calculate sample range for this pixel column
                // Right edge shows newest samples
                let baseSampleOffset = pixelsFromRight * CGFloat(samplesPerPixel) - totalOffset
                let endSampleIndex = Int(CGFloat(sampleCount - 1) - baseSampleOffset)
                let startSampleIndex = max(0, endSampleIndex - samplesPerPixel + 1)

                // Only draw if we have valid samples
                guard endSampleIndex >= 0 && startSampleIndex < sampleCount else { continue }

                // Find min and max sample values in this pixel column's range
                var minSample: Float = 0.0
                var maxSample: Float = 0.0

                for sampleIndex in startSampleIndex...min(endSampleIndex, sampleCount - 1) {
                    let sample = samples[sampleIndex]
                    minSample = min(minSample, sample)
                    maxSample = max(maxSample, sample)
                }

                // Clamp to valid range
                minSample = max(-1.0, min(1.0, minSample))
                maxSample = max(-1.0, min(1.0, maxSample))

                // Map min/max to Y coordinates (inverted: -1.0 at bottom, +1.0 at top)
                let minY = midY - (CGFloat(minSample) * midY * 0.9)
                let maxY = midY - (CGFloat(maxSample) * midY * 0.9)

                // Draw vertical line from max to min (top to bottom)
                let x = CGFloat(pixelX)
                path.move(to: CGPoint(x: x, y: maxY))
                path.addLine(to: CGPoint(x: x, y: minY))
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
