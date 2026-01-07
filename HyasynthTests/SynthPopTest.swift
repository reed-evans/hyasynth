//
//  SynthPopTest.swift
//  HyasynthTests
//
//  Created by Reed Evans on 1/5/26.
//

import Testing
import os.log
import Foundation
@testable import Hyasynth

struct SynthPopTest {
    
    @Test func testNoteOnWithAudioData() async throws {
        let logger = Logger(subsystem: "com.hyasynth.tests", category: "synth-pop-test")
        // Initialize HyasynthSession and SessionManager
        let session = HyasynthSession(name: "TestSession")
        let registry = HyasynthRegistry()
        let audioEngine = HyasynthAudioEngine(session: session, registry: registry)
        
        // Setup a simple synth graph
        let synth = session.createSimpleSynth(oscillator: .sineOsc)
        
        // Set some envelope parameters for a quick response
        session.setEnvelopeParam(synth.env, .attack, value: 0.01)
        session.setEnvelopeParam(synth.env, .decay, value: 0.1)
        session.setEnvelopeParam(synth.env, .sustain, value: 0.8)
        session.setEnvelopeParam(synth.env, .release, value: 0.1)
        
        // Compile the graph
        let compiled = audioEngine.compileGraph(sampleRate: 48000.0)
        #expect(compiled == true, "Graph compilation should succeed")
        
        // Trigger a note
        session.noteOn(60, velocity: 0.8)  // Middle C
        
        // Process commands to apply the noteOn
        _ = audioEngine.processCommands()
        
        // Allocate buffers for audio data (512 frames per block)
        let frameCount: UInt32 = 512
        var blockLeftBuffer = [Float](repeating: 0, count: Int(frameCount))
        var blockRightBuffer = [Float](repeating: 0, count: Int(frameCount))
        let blocks = 10

        // Accumulated output for all blocks
        var allLeftSamples: [Float] = []

        // Render audio data - accumulate samples from each block
        for block in 0..<blocks {
            blockLeftBuffer.withUnsafeMutableBufferPointer { leftPtr in
                blockRightBuffer.withUnsafeMutableBufferPointer { rightPtr in
                    audioEngine.render(
                        frames: frameCount,
                        left: leftPtr.baseAddress!,
                        right: rightPtr.baseAddress!
                    )
                }
            }
            allLeftSamples.append(contentsOf: blockLeftBuffer)
            
            if block > 1{
                session.noteOn(63, velocity: 0.8)
                _ = audioEngine.processCommands()
            }
        }

        // Build output string
        var output = "["
        for i in 0..<allLeftSamples.count {
            output += String(format: "%.6f,", allLeftSamples[i])
        }
        
        //        for i in 0..<min(32, rightBuffer.count) {
        //            output += String(format: "  [%3d] %.6f\n", i, rightBuffer[i])
        //        }
        output.removeLast()
        output.append("]")

        // Write to project directory
        let projectPath = "/Users/reed/workspace/temp/test_audio_output.json"
        try? output.write(toFile: projectPath, atomically: true, encoding: .utf8)

        // Release the note
        session.noteOff(60)
        session.noteOff(63)
    }

}
