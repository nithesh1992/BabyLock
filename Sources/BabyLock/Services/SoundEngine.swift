import AppKit
import AVFoundation
import BabyLockCore
import Foundation
import os

/// Ear-friendly audio engine supporting synthesized pentatonic chimes, cached system sounds, and optional phonics speech.
@MainActor
final class SoundEngine {
    private let logger = Logger(subsystem: "com.nithesh.babylock", category: "SoundEngine")

    private static let systemSoundNames = ["Pop", "Tink", "Bottle", "Purr", "Frog", "Submarine"]
    /// C-major pentatonic frequencies (C5 through E6) so random toddler key smashes always sound harmonious.
    private static let pentatonicFrequencies: [Double] = [
        523.25, 587.33, 659.25, 783.99, 880.00, 1046.50, 1174.66, 1318.51
    ]
    private static let sampleRate: Double = 44_100
    private static let voicePoolCount = 4

    private let minEffectInterval: TimeInterval = 0.13
    private let minSpeechInterval: TimeInterval = 0.45

    private var lastEffectTime = Date.distantPast
    private var lastSpeechTime = Date.distantPast

    // Cached system sounds
    private lazy var cachedSystemSounds: [NSSound] = {
        Self.systemSoundNames.compactMap { NSSound(named: NSSound.Name($0)) }
    }()

    // Synthesized pentatonic chimes (lazily started only during active sessions)
    private var audioEngine: AVAudioEngine?
    private var playerNodes: [AVAudioPlayerNode] = []
    private var chimeBuffers: [AVAudioPCMBuffer] = []
    private var nextVoiceIndex = 0

    // Optional speech synthesizer for ABC & 123 mode
    private lazy var speechSynthesizer = AVSpeechSynthesizer()

    /// Starts the audio graph lazily when entering a locked playground session.
    func prepareForSession(style: SoundStyle) {
        guard style == .chimes else { return }
        ensureChimeEngineRunning()
    }

    /// Stops audio hardware cleanly when unlocking so BabyLock consumes zero idle audio power.
    func endSession() {
        for node in playerNodes where node.isPlaying {
            node.stop()
        }
        if let engine = audioEngine, engine.isRunning {
            engine.stop()
        }
        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }
    }

    /// Plays feedback for a keypress or click using live settings (changes apply immediately while locked).
    func playFeedback(
        for character: String?,
        style: SoundStyle,
        volume: Double,
        speakLetters: Bool,
        bypassThrottle: Bool = false
    ) {
        let clampedVolume = Float(min(max(volume, AppSettings.volumeRange.lowerBound), AppSettings.volumeRange.upperBound))

        if style.isAudible {
            let now = Date()
            if bypassThrottle || now.timeIntervalSince(lastEffectTime) >= minEffectInterval {
                lastEffectTime = now
                switch style {
                case .chimes:
                    playChime(for: character, volume: clampedVolume)
                case .systemPops:
                    playSystemPop(volume: clampedVolume)
                case .silent:
                    break
                }
            }
        }

        if speakLetters, style.isAudible, let spoken = KeyEventParser.extractDisplayCharacter(from: character) {
            speak(character: spoken, volume: clampedVolume)
        }
    }

    // MARK: - Pentatonic chimes

    private func playChime(for character: String?, volume: Float) {
        guard ensureChimeEngineRunning(), !chimeBuffers.isEmpty, !playerNodes.isEmpty else {
            // Graceful fallback to system sound if CoreAudio output is temporarily unavailable.
            playSystemPop(volume: volume)
            return
        }

        let noteIndex: Int
        if let scalar = character?.unicodeScalars.first {
            noteIndex = Int(scalar.value) % chimeBuffers.count
        } else {
            noteIndex = Int.random(in: 0..<chimeBuffers.count)
        }

        let player = playerNodes[nextVoiceIndex % playerNodes.count]
        nextVoiceIndex += 1
        player.volume = volume
        player.scheduleBuffer(chimeBuffers[noteIndex], at: nil, options: .interrupts, completionHandler: nil)
        if !player.isPlaying {
            player.play()
        }
    }

    @discardableResult
    private func ensureChimeEngineRunning() -> Bool {
        if let engine = audioEngine {
            if !engine.isRunning {
                do {
                    try engine.start()
                } catch {
                    logger.warning("Failed to restart AVAudioEngine: \(error.localizedDescription)")
                    return false
                }
            }
            return true
        }

        guard let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: Self.sampleRate,
            channels: 1,
            interleaved: false
        ) else {
            return false
        }

        let buffers = Self.pentatonicFrequencies.compactMap { frequency in
            Self.synthesizeMarimbaBuffer(frequency: frequency, format: format)
        }
        guard !buffers.isEmpty else { return false }

        let engine = AVAudioEngine()
        var nodes: [AVAudioPlayerNode] = []
        for _ in 0..<Self.voicePoolCount {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            nodes.append(node)
        }

        do {
            try engine.start()
            self.audioEngine = engine
            self.playerNodes = nodes
            self.chimeBuffers = buffers
            return true
        } catch {
            logger.warning("Failed to start AVAudioEngine: \(error.localizedDescription)")
            return false
        }
    }

    /// Synthesizes a warm, click-free marimba/kalimba tone with soft overtones and exponential decay.
    private static func synthesizeMarimbaBuffer(frequency: Double, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let duration: Double = 0.45
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else {
            return nil
        }

        buffer.frameLength = frameCount
        let attackSeconds = 0.006
        let twoPi = 2.0 * Double.pi

        for frame in 0..<Int(frameCount) {
            let t = Double(frame) / sampleRate
            // Smooth raised-cosine attack prevents audible clicks.
            let attack: Double
            if t < attackSeconds {
                let phase = t / attackSeconds
                attack = 0.5 - 0.5 * cos(Double.pi * phase)
            } else {
                attack = 1.0
            }

            let fundamentalEnv = exp(-t * 6.8)
            let overtoneEnv = exp(-t * 14.0)
            let tailFade = t > (duration - 0.02) ? max(0, (duration - t) / 0.02) : 1.0

            let fundamental = sin(twoPi * frequency * t) * fundamentalEnv
            let secondHarmonic = 0.24 * sin(twoPi * frequency * 2.0 * t) * overtoneEnv
            let thirdHarmonic = 0.07 * sin(twoPi * frequency * 3.0 * t) * overtoneEnv

            let sample = 0.55 * attack * tailFade * (fundamental + secondHarmonic + thirdHarmonic)
            channel[frame] = Float(sample)
        }

        return buffer
    }

    // MARK: - System sounds & speech

    private func playSystemPop(volume: Float) {
        guard let template = cachedSystemSounds.randomElement(),
              let copy = template.copy() as? NSSound else {
            return
        }
        copy.volume = volume
        copy.play()
    }

    private func speak(character: String, volume: Float) {
        let now = Date()
        guard now.timeIntervalSince(lastSpeechTime) >= minSpeechInterval else { return }
        lastSpeechTime = now

        if speechSynthesizer.isSpeaking {
            speechSynthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: character.lowercased())
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.92
        utterance.pitchMultiplier = 1.12
        utterance.volume = min(volume * 1.4, 0.85)
        speechSynthesizer.speak(utterance)
    }
}
