//
//  WaveformBuffer.swift
//  Hyasynth
//
//  Thread-safe circular buffer for audio waveform visualization
//

import Foundation

/// Thread-safe circular buffer for storing downsampled audio samples for waveform display
public class WaveformBuffer {
    private let capacity: Int
    private var buffer: [Float]
    private var writeIndex: Int = 0
    private let queue = DispatchQueue(label: "com.hyasynth.waveformbuffer", qos: .userInteractive)

    /// Initialize with buffer size (number of samples to store)
    /// Default: 12000 samples = ~2 seconds at 6kHz downsampled rate
    public init(capacity: Int = 12000) {
        self.capacity = capacity
        self.buffer = Array(repeating: 0.0, count: capacity)
    }

    /// Add downsampled audio samples from stereo buffers
    /// Called from audio tap callback (background thread)
    /// - Parameters:
    ///   - left: Left channel samples
    ///   - right: Right channel samples
    ///   - frameCount: Number of frames
    ///   - downsampleFactor: Downsampling ratio (e.g., 8 means take 1 sample per 8 frames)
    public func addSamples(left: UnsafePointer<Float>, right: UnsafePointer<Float>, frameCount: Int, downsampleFactor: Int = 8) {
        queue.async { [weak self] in
            guard let self = self else { return }

            // Downsample and mix to mono
            let numDownsampled = frameCount / downsampleFactor
            var downsampledSamples: [Float] = []
            downsampledSamples.reserveCapacity(numDownsampled)

            for i in 0..<numDownsampled {
                let frameIndex = i * downsampleFactor
                if frameIndex < frameCount {
                    // Mono mix: average left and right
                    let monoSample = (left[frameIndex] + right[frameIndex]) * 0.5
                    downsampledSamples.append(monoSample)
                }
            }

            // Write to circular buffer
            for sample in downsampledSamples {
                self.buffer[self.writeIndex] = sample
                self.writeIndex = (self.writeIndex + 1) % self.capacity
            }
        }
    }

    /// Get a copy of the current buffer for UI rendering
    /// Called from main thread at 30 FPS
    /// - Returns: Array of samples in chronological order (oldest to newest)
    public func getSamples() -> [Float] {
        queue.sync {
            // Return samples in chronological order
            // writeIndex points to the next write position, so it's also the oldest sample
            var result: [Float] = []
            result.reserveCapacity(capacity)

            for i in 0..<capacity {
                let index = (writeIndex + i) % capacity
                result.append(buffer[index])
            }

            return result
        }
    }

    /// Clear the buffer
    public func clear() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.buffer = Array(repeating: 0.0, count: self.capacity)
            self.writeIndex = 0
        }
    }
}
