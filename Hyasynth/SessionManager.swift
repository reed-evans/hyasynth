//
//  SessionManager.swift
//  Hyasynth
//
//  ObservableObject wrapper for HyasynthSession, bridging engine to SwiftUI
//

import SwiftUI
import Combine
import AVFAudio

// MARK: - Clip Data Model (UI-side, pending engine support)

struct MidiNote: Identifiable, Equatable {
    let id = UUID()
    var pitch: UInt8
    var velocity: Float
    var startBeat: Double
    var durationBeats: Double
}

struct Clip: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var lengthBeats: Double
    var notes: [MidiNote]
    var color: Color
    
    static func empty(length: Double = 4.0, color: Color = HyaTheme.accent) -> Clip {
        Clip(name: "Clip", lengthBeats: length, notes: [], color: color)
    }
}

struct Track: Identifiable {
    let id = UUID()
    var name: String
    var color: Color
    var clips: [Clip]  // For arrangement, indexed by position
    var sessionClips: [Clip]  // For session view (slot-based)
    var isMuted: Bool = false
    var isSolo: Bool = false
    var volume: Float = 1.0
    var pan: Float = 0.0
}

// MARK: - View Mode

enum ViewMode: String, CaseIterable {
    case session = "Session"
    case arrangement = "Arrange"
    case keyboard = "Keys"
}

// MARK: - Session Manager

@MainActor
final class SessionManager: ObservableObject {
    // Engine
    let session: HyasynthSession
    private let registry: HyasynthRegistry
    private let audioHost: HyasynthAudioHost
    
    // Transport state
    @Published var isPlaying: Bool = false
    @Published var isRecording: Bool = false
    @Published var tempo: Double = 120.0
    @Published var beatPosition: Double = 0.0
    
    // Metering
    @Published var peakLeft: Float = 0.0
    @Published var peakRight: Float = 0.0
    @Published var cpuLoad: Float = 0.0
    @Published var activeVoices: UInt32 = 0
    
    // View state
    @Published var viewMode: ViewMode = .keyboard
    @Published var tracks: [Track] = []
    @Published var selectedTrackId: UUID?
    
    // Recording buffer (UI-side until engine supports)
    @Published var recordingNotes: [MidiNote] = []
    private var recordingStartBeat: Double = 0.0
    private var activeNotes: [UInt8: Double] = [:]  // pitch -> startBeat
    
    // Synth nodes
    private var oscNode: UInt32 = 0
    private var envNode: UInt32 = 0
    private var outNode: UInt32 = 0
    
    // Update timer
    private var displayLink: Timer?
    
    init() {
        session = HyasynthSession(name: "Hyasynth")
        registry = HyasynthRegistry()
        audioHost = HyasynthAudioHost(session: session, registry: registry)

        print("[Hyasynth] Session created, registry count: \(registry.count)")

        setupDefaultGraph()
        print("[Hyasynth] Graph setup complete - osc:\(oscNode) env:\(envNode) out:\(outNode)")
        print("[Hyasynth] Node count: \(session.nodeCount), output node: \(String(describing: session.outputNode))")

        setupDefaultTracks()

        // Configure audio session for iOS
        #if os(iOS)
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .default, options: [])
            try audioSession.setActive(true)
            print("[Hyasynth] iOS audio session configured")
        } catch {
            print("[Hyasynth] Failed to configure audio session: \(error)")
        }
        #endif

        // Compile graph and start audio
        let compiled = audioHost.compileGraph()
        print("[Hyasynth] Graph compiled: \(compiled)")

        do {
            try audioHost.start()
            print("[Hyasynth] Audio host started, isRunning: \(audioHost.isRunning)")
        } catch {
            print("[Hyasynth] Failed to start audio: \(error)")
        }

        startDisplayLink()
    }
    
    deinit {
        displayLink?.invalidate()
        audioHost.stop()
    }
    
    // MARK: - Setup
    
    private func setupDefaultGraph() {
        let synth = session.createSimpleSynth(oscillator: .sawOsc)
        oscNode = synth.osc
        envNode = synth.env
        outNode = synth.out
        
        // Set envelope to something snappy
        session.setEnvelopeParam(envNode, .attack, value: 0.01)
        session.setEnvelopeParam(envNode, .decay, value: 0.2)
        session.setEnvelopeParam(envNode, .sustain, value: 0.5)
        session.setEnvelopeParam(envNode, .release, value: 0.3)
    }
    
    private func setupDefaultTracks() {
        // Create some default tracks for session/arrangement views
        tracks = (0..<4).map { i in
            Track(
                name: "Track \(i + 1)",
                color: HyaTheme.trackColors[i % HyaTheme.trackColors.count],
                clips: [],
                sessionClips: []
            )
        }
        selectedTrackId = tracks.first?.id
    }
    
    private func startDisplayLink() {
        displayLink = Timer.scheduledTimer(withTimeInterval: 1.0/30.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateFromEngine()
            }
        }
    }
    
    private var debugPrintCounter = 0
    private func updateFromEngine() {
        let state = session.engineState
        isPlaying = session.isPlaying
        beatPosition = state.beatPosition
        peakLeft = state.peakLeft
        peakRight = state.peakRight
        cpuLoad = state.cpuLoad
        activeVoices = state.activeVoices

        // Periodic debug output (every ~2 seconds)
        debugPrintCounter += 1
        if debugPrintCounter % 60 == 0 {
            print("[Hyasynth] Engine state - voices:\(activeVoices) peak:(\(peakLeft),\(peakRight)) cpu:\(cpuLoad) running:\(state.isRunning)")
        }
    }
    
    // MARK: - Transport
    
    func play() {
        session.play()
        isPlaying = true
    }
    
    func stop() {
        session.stop()
        isPlaying = false
        
        // If recording, finalize
        if isRecording {
            stopRecording()
        }
    }
    
    func togglePlayback() {
        if isPlaying {
            stop()
        } else {
            play()
        }
    }
    
    func setTempo(_ newTempo: Double) {
        tempo = max(20, min(999, newTempo))
        session.tempo = tempo
    }
    
    func seek(to beat: Double) {
        session.seek(toBeat: beat)
        beatPosition = beat
    }
    
    // MARK: - Recording (UI-side buffer, needs engine support for real implementation)
    
    func startRecording() {
        isRecording = true
        recordingStartBeat = beatPosition
        recordingNotes = []
        activeNotes = [:]
        
        if !isPlaying {
            play()
        }
    }
    
    func stopRecording() {
        // Finalize any held notes
        for (pitch, startBeat) in activeNotes {
            let duration = beatPosition - startBeat
            recordingNotes.append(MidiNote(
                pitch: pitch,
                velocity: 0.8,
                startBeat: startBeat - recordingStartBeat,
                durationBeats: max(0.1, duration)
            ))
        }
        activeNotes = [:]
        
        // Create clip from recorded notes if we have any
        if !recordingNotes.isEmpty, let trackId = selectedTrackId,
           let trackIndex = tracks.firstIndex(where: { $0.id == trackId }) {
            let clipLength = ceil(beatPosition - recordingStartBeat)
            let newClip = Clip(
                name: "Clip \(tracks[trackIndex].sessionClips.count + 1)",
                lengthBeats: max(4, clipLength),
                notes: recordingNotes,
                color: tracks[trackIndex].color
            )
            tracks[trackIndex].sessionClips.append(newClip)
        }
        
        isRecording = false
        recordingNotes = []
    }
    
    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }
    
    // MARK: - MIDI Input (Keyboard)
    
    func noteOn(_ note: UInt8, velocity: Float = 0.8) {
        print("[Hyasynth] noteOn(\(note), velocity: \(velocity)) - host running: \(audioHost.isRunning)")
        session.noteOn(note, velocity: velocity)

        // If recording, track note start
        if isRecording {
            activeNotes[note] = beatPosition
        }
    }

    func noteOff(_ note: UInt8) {
        print("[Hyasynth] noteOff(\(note))")
        session.noteOff(note)
        
        // If recording, finalize note
        if isRecording, let startBeat = activeNotes.removeValue(forKey: note) {
            let duration = beatPosition - startBeat
            recordingNotes.append(MidiNote(
                pitch: note,
                velocity: 0.8,
                startBeat: startBeat - recordingStartBeat,
                durationBeats: max(0.1, duration)
            ))
        }
    }
    
    // MARK: - Sound Design Parameters
    
    func setOscillatorType(_ type: NodeType) {
        guard [.sineOsc, .sawOsc, .squareOsc, .triangleOsc].contains(type) else { return }

        print("[Hyasynth] Changing oscillator to \(type)")

        // Remove old osc, create new one
        session.disconnect(from: oscNode, to: envNode)
        session.removeNode(oscNode)

        oscNode = session.addNode(type)
        session.connect(from: oscNode, to: envNode)

        // Recompile graph after structural change
        let compiled = audioHost.compileGraph()
        print("[Hyasynth] Graph recompiled: \(compiled), node count: \(session.nodeCount)")
    }
    
    func setAttack(_ value: Float) {
        session.setEnvelopeParam(envNode, .attack, value: value)
    }
    
    func setDecay(_ value: Float) {
        session.setEnvelopeParam(envNode, .decay, value: value)
    }
    
    func setSustain(_ value: Float) {
        session.setEnvelopeParam(envNode, .sustain, value: value)
    }
    
    func setRelease(_ value: Float) {
        session.setEnvelopeParam(envNode, .release, value: value)
    }
    
    // MARK: - Tracks
    
    func addTrack() {
        let index = tracks.count
        let track = Track(
            name: "Track \(index + 1)",
            color: HyaTheme.trackColors[index % HyaTheme.trackColors.count],
            clips: [],
            sessionClips: []
        )
        tracks.append(track)
    }
    
    func deleteTrack(_ id: UUID) {
        tracks.removeAll { $0.id == id }
        if selectedTrackId == id {
            selectedTrackId = tracks.first?.id
        }
    }
}

