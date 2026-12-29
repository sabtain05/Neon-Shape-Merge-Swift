import AVFoundation
import Foundation
import UIKit

@MainActor
final class AudioHapticService: ObservableObject {
    @Published private(set) var isMuted: Bool
    private let storage: StorageService
    private let engine = AVAudioEngine()
    private let sampleRate: Double = 44100.0
