import AVFoundation
import Foundation
import UIKit

@MainActor
final class AudioHapticService: ObservableObject {
    @Published private(set) var isMuted: Bool
    private let storage: StorageService
    private let engine = AVAudioEngine()
    private let sampleRate: Double = 44100.0
    private let scale: [Double] = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51, 1567.98]
    private var lastCollision = Date.distantPast
    private var audioStarted = false

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let selectionFeedback = UISelectionFeedbackGenerator()

    init(storage: StorageService) {
        self.storage = storage
        self.isMuted = storage.bool(forKey: "neon_muted", fallback: false)
    }

    func toggleMute() {
        isMuted.toggle()
        storage.set(isMuted, forKey: "neon_muted")
    }

    private func ensureAudioStarted() {
        guard !audioStarted else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            audioStarted = true
        } catch {
            // Audio unavailable; continue silently.
        }
    }

    private func playTone(
        triangle: Bool,
        freqStart: Double,
        freqEnd: Double,
        duration: Double,
        gain: Float,
        delay: Double = 0
    ) {
        guard !isMuted else { return }
        ensureAudioStarted()
        guard audioStarted else { return }

        let frameCount = AVAudioFrameCount(max(1, Int(sampleRate * duration)))
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let data = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount

        var phase = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = max(24.0, freqStart * pow(max(24.0, freqEnd) / max(24.0, freqStart), t))
            phase += 2.0 * Double.pi * freq / sampleRate
            let wave: Double = triangle
                ? (2.0 / Double.pi) * asin(sin(phase))
                : sin(phase)
            let attack = min(1.0, (Double(i) / sampleRate) / 0.005)
            let decay = pow(0.001, t)
            data[i] = Float(wave * attack * decay) * gain
        }

        let player = AVAudioPlayerNode()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)

        let startWork = { [weak self] in
            player.scheduleBuffer(buffer) {
                DispatchQueue.main.async {
                    player.stop()
                    self?.engine.detach(player)
                }
            }
            player.play()
        }

        if delay > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: startWork)
        } else {
            startWork()
        }
    }

    func playDrop(level: Int) {
        guard !isMuted else { return }
        selectionFeedback.selectionChanged()
        let f = 350.0 - Double(level) * 18.0
        playTone(triangle: true, freqStart: f, freqEnd: f * 0.46, duration: 0.10, gain: 0.32)
    }

    func playSwap() {
        guard !isMuted else { return }
        selectionFeedback.selectionChanged()
        playTone(triangle: false, freqStart: 420, freqEnd: 680, duration: 0.08, gain: 0.28)
    }

    func playCollision(speed: Double, level: Int) {
        guard !isMuted, speed >= 85.0 else { return }
        let now = Date()
        guard now.timeIntervalSince(lastCollision) >= 0.055 else { return }
        lastCollision = now
        if speed > 420.0 { mediumImpact.impactOccurred() }
        else { lightImpact.impactOccurred() }
        let norm = min(1.0, max(0.0, (speed - 75.0) / 580.0))
        let base = max(180.0, 760.0 - Double(level) * 54.0) * Double.random(in: 0.94...1.06)
        let amp = Float(0.10 + norm * 0.30)
        playTone(triangle: false, freqStart: base, freqEnd: base * 0.88, duration: 0.06, gain: amp)
    }

    func playMerge(level: Int, combo: Int) {
        guard !isMuted else { return }
        if level >= 5 || combo >= 3 { heavyImpact.impactOccurred() }
        else { mediumImpact.impactOccurred() }
        let idx = min(scale.count - 1, max(0, combo - 1))
        let pitch = scale[idx] * (1.0 - Double(min(level, 9)) * 0.025)
        playTone(triangle: false, freqStart: pitch, freqEnd: pitch * 1.02, duration: 0.24, gain: 0.45)
        playTone(triangle: true, freqStart: pitch * 1.5, freqEnd: pitch * 1.51, duration: 0.18, gain: 0.24, delay: 0.015)
        if level >= 4 {
            let subStart = 132.0 - Double(min(level, 9)) * 5.0
            playTone(triangle: false, freqStart: subStart, freqEnd: 42.0, duration: 0.24, gain: 0.45)
        }
    }

    func playSupernova() {
        guard !isMuted else { return }
        heavyImpact.impactOccurred(intensity: 1.0)
        playTone(triangle: false, freqStart: 523.25, freqEnd: 523.25, duration: 0.65, gain: 0.42)
        playTone(triangle: true, freqStart: 659.25, freqEnd: 659.25, duration: 0.65, gain: 0.34, delay: 0.03)
        playTone(triangle: false, freqStart: 1046.50, freqEnd: 1046.50, duration: 0.70, gain: 0.38, delay: 0.06)
        playTone(triangle: false, freqStart: 110.0, freqEnd: 32.0, duration: 0.60, gain: 0.55)
    }

    func playGameOver() {
        guard !isMuted else { return }
        heavyImpact.impactOccurred()
        let notes: [Double] = [440, 392, 329.63, 220]
        for (i, n) in notes.enumerated() {
            playTone(triangle: true, freqStart: n, freqEnd: n * 0.96, duration: 0.22, gain: 0.34, delay: Double(i) * 0.11)
        }
    }
}
