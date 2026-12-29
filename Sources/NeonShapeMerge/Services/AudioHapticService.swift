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
