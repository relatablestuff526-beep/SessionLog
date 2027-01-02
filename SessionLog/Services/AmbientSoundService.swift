import AVFoundation
import Foundation
import Observation

enum AmbientSoundMode: String, CaseIterable, Identifiable {
    case off = "Off"
    case softNoise = "Soft Brown Noise"
    case warmTone = "Gentle Tone"

    var id: String { rawValue }
}

/// Synthesizes original, royalty-free calming ambient audio locally using AVAudioEngine.
/// Requires no bundled third-party audio files or network access.
@Observable
final class AmbientSoundService {
    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?

    private(set) var mode: AmbientSoundMode = .off
    var volume: Float = 0.25 {
        didSet {
            engine?.mainMixerNode.outputVolume = max(0, min(1, volume))
        }
    }

    func setMode(_ newMode: AmbientSoundMode) {
        stop()
        mode = newMode
        guard newMode != .off else { return }
        startSynthesizer(for: newMode)
    }

    func stop() {
        engine?.stop()
        if let node = sourceNode {
            engine?.detach(node)
        }
        sourceNode = nil
        engine = nil
        mode = .off
    }

    private func startSynthesizer(for mode: AmbientSoundMode) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            return
        }

        let audioEngine = AVAudioEngine()
        let format = audioEngine.outputNode.outputFormat(forBus: 0)
        let sampleRate = format.sampleRate > 0 ? format.sampleRate : 44_100
        var lastSample: Float = 0
        var phase: Double = 0
        let frequency: Double = 174.0

        let node = AVAudioSourceNode { _, _, frameCount, audioBufferList -> OSStatus in
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            for frame in 0..<Int(frameCount) {
                let value: Float
                switch mode {
                case .softNoise:
                    let white = Float.random(in: -1...1)
                    lastSample = (lastSample + (0.02 * white)) / 1.02
                    value = lastSample * 2.2
                case .warmTone:
                    value = Float(sin(phase)) * 0.18
                    phase += (2.0 * Double.pi * frequency) / sampleRate
                    if phase >= 2.0 * Double.pi { phase -= 2.0 * Double.pi }
                case .off:
                    value = 0
                }
                for buffer in ablPointer {
                    if let data = buffer.mData?.assumingMemoryBound(to: Float.self) {
                        data[frame] = value
                    }
                }
            }
            return noErr
        }

        audioEngine.attach(node)
        audioEngine.connect(node, to: audioEngine.mainMixerNode, format: format)
        audioEngine.mainMixerNode.outputVolume = max(0, min(1, volume))

        do {
            try audioEngine.start()
            self.engine = audioEngine
            self.sourceNode = node
        } catch {
            self.mode = .off
        }
    }
}
