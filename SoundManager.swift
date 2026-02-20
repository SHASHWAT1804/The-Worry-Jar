import AVFoundation
import AudioToolbox
import UIKit

/// Manages subtle sound effects for marble interactions + breathing ambient tones
@MainActor
final class SoundManager {
    static let shared = SoundManager()
    
    private var heavyPlayer: AVAudioPlayer?
    private var lightPlayer: AVAudioPlayer?
    private var releasePlayer: AVAudioPlayer?
    
    // Breathing ambient tones
    private var breathInPlayer: AVAudioPlayer?
    private var breathOutPlayer: AVAudioPlayer?
    private var breathCompletePlayer: AVAudioPlayer?
    
    /// When false, marble drop/release sounds are silenced (e.g. on non-Jar tabs)
    var jarSoundsEnabled = true
    
    private var lastSoundTime: TimeInterval = 0
    private let minSoundInterval: TimeInterval = 0.1 // 100ms debounce
    
    private init() {
        setupAudioSession()
        preloadSounds()
        setupNotifications()
    }
    
    private func setupNotifications() {
        // Stop sounds when app goes to background
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(stopAllSounds),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
    }
    
    @objc private func stopAllSounds() {
        heavyPlayer?.stop()
        lightPlayer?.stop()
        releasePlayer?.stop()
        breathInPlayer?.stop()
        breathOutPlayer?.stop()
        breathCompletePlayer?.stop()
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Failed to setup audio session: \(error)")
        }
    }
    
    private func preloadSounds() {
        // Marble sounds — short synthetic tones
        heavyPlayer = createTonePlayer(frequency: 200, duration: 0.15, volume: 0.3)
        lightPlayer = createTonePlayer(frequency: 800, duration: 0.08, volume: 0.25)
        releasePlayer = createTonePlayer(frequency: 1200, duration: 0.5, volume: 0.2)
        
        // Breathing ambient tones — soft, warm, calming
        breathInPlayer = createBreathTone(
            baseFreq: 220, harmonic: 330, duration: 1.2, volume: 0.12, fadeIn: 0.3, fadeOut: 0.4
        )
        breathOutPlayer = createBreathTone(
            baseFreq: 196, harmonic: 294, duration: 1.0, volume: 0.10, fadeIn: 0.15, fadeOut: 0.5
        )
        breathCompletePlayer = createBreathTone(
            baseFreq: 330, harmonic: 440, duration: 0.6, volume: 0.08, fadeIn: 0.05, fadeOut: 0.4
        )
        
        // Preload all
        [heavyPlayer, lightPlayer, releasePlayer,
         breathInPlayer, breathOutPlayer, breathCompletePlayer].forEach { $0?.prepareToPlay() }
    }
    
    private func createTonePlayer(frequency: Float, duration: TimeInterval, volume: Float) -> AVAudioPlayer? {
        let sampleRate = 44100.0
        let samples = Int(sampleRate * duration)
        
        var audioData = [Int16]()
        let amplitude: Float = 32767.0 * volume
        
        for i in 0..<samples {
            let time = Float(i) / Float(sampleRate)
            
            // Apply envelope (fade in/out)
            let envelope: Float
            let fadeIn: Double = 0.01
            let fadeOut = duration * 0.3
            
            if Double(time) < fadeIn {
                envelope = Float(Double(time) / fadeIn)
            } else if Double(time) > duration - fadeOut {
                envelope = Float((duration - Double(time)) / fadeOut)
            } else {
                envelope = 1.0
            }
            
            // Generate sine wave
            let value = sin(2.0 * .pi * frequency * time) * amplitude * envelope
            audioData.append(Int16(value))
        }
        
        // Convert to Data
        let data = audioData.withUnsafeBufferPointer { buffer in
            Data(buffer: buffer)
        }
        
        // Create temporary file
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".wav")
        
        // Write WAV file
        if let wavData = createWAVData(from: data, sampleRate: Int(sampleRate)) {
            try? wavData.write(to: tempURL)
            
            do {
                let player = try AVAudioPlayer(contentsOf: tempURL)
                player.volume = 1.0
                return player
            } catch {
                return nil
            }
        }
        
        return nil
    }
    
    private func createWAVData(from pcmData: Data, sampleRate: Int) -> Data? {
        var wavData = Data()
        
        // WAV header
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = UInt32(sampleRate * Int(numChannels) * Int(bitsPerSample) / 8)
        let blockAlign = UInt16(numChannels * bitsPerSample / 8)
        let dataSize = UInt32(pcmData.count)
        
        // RIFF chunk
        wavData.append("RIFF".data(using: .ascii)!)
        wavData.append(contentsOf: withUnsafeBytes(of: (36 + dataSize).littleEndian) { Data($0) })
        wavData.append("WAVE".data(using: .ascii)!)
        
        // fmt chunk
        wavData.append("fmt ".data(using: .ascii)!)
        wavData.append(contentsOf: withUnsafeBytes(of: UInt32(16).littleEndian) { Data($0) })
        wavData.append(contentsOf: withUnsafeBytes(of: UInt16(1).littleEndian) { Data($0) }) // PCM
        wavData.append(contentsOf: withUnsafeBytes(of: numChannels.littleEndian) { Data($0) })
        wavData.append(contentsOf: withUnsafeBytes(of: UInt32(sampleRate).littleEndian) { Data($0) })
        wavData.append(contentsOf: withUnsafeBytes(of: byteRate.littleEndian) { Data($0) })
        wavData.append(contentsOf: withUnsafeBytes(of: blockAlign.littleEndian) { Data($0) })
        wavData.append(contentsOf: withUnsafeBytes(of: bitsPerSample.littleEndian) { Data($0) })
        
        // data chunk
        wavData.append("data".data(using: .ascii)!)
        wavData.append(contentsOf: withUnsafeBytes(of: dataSize.littleEndian) { Data($0) })
        wavData.append(pcmData)
        
        return wavData
    }
    
    // MARK: - Breath Tone Generator
    
    /// Creates a warm, layered ambient tone — base + harmonic with smooth envelope
    private func createBreathTone(
        baseFreq: Float, harmonic: Float, duration: TimeInterval,
        volume: Float, fadeIn: Double, fadeOut: Double
    ) -> AVAudioPlayer? {
        let sampleRate = 44100.0
        let samples = Int(sampleRate * duration)
        var audioData = [Int16]()
        let amplitude: Float = 32767.0 * volume
        
        for i in 0..<samples {
            let time = Float(i) / Float(sampleRate)
            
            // Smooth envelope: sine-shaped fade in/out for organic feel
            let envelope: Float
            let t = Double(time)
            if t < fadeIn {
                envelope = Float(sin((t / fadeIn) * .pi / 2)) // sine ease-in
            } else if t > duration - fadeOut {
                envelope = Float(sin(((duration - t) / fadeOut) * .pi / 2)) // sine ease-out
            } else {
                envelope = 1.0
            }
            
            // Layer: base sine + soft harmonic at 40% + sub-octave at 20%
            let base = sin(2.0 * .pi * baseFreq * time)
            let harm = sin(2.0 * .pi * harmonic * time) * 0.4
            let sub = sin(2.0 * .pi * (baseFreq * 0.5) * time) * 0.2
            
            let value = (base + harm + sub) * amplitude * envelope
            audioData.append(Int16(max(-32767, min(32767, value))))
        }
        
        let data = audioData.withUnsafeBufferPointer { Data(buffer: $0) }
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString + ".wav")
        
        if let wavData = createWAVData(from: data, sampleRate: Int(sampleRate)) {
            try? wavData.write(to: tempURL)
            return try? AVAudioPlayer(contentsOf: tempURL)
        }
        return nil
    }
    
    // MARK: - Public API
    
    func playHeavyDrop() {
        guard jarSoundsEnabled, canPlaySound() else { return }
        
        heavyPlayer?.currentTime = 0
        heavyPlayer?.play()
        
        lastSoundTime = Date().timeIntervalSince1970
    }
    
    func playLightDrop() {
        guard jarSoundsEnabled, canPlaySound() else { return }
        
        lightPlayer?.currentTime = 0
        lightPlayer?.play()
        
        lastSoundTime = Date().timeIntervalSince1970
    }
    
    func playRelease() {
        guard jarSoundsEnabled else { return }
        releasePlayer?.currentTime = 0
        releasePlayer?.play()
    }
    
    // MARK: - Breathing Sounds
    
    func playBreathIn() {
        breathInPlayer?.currentTime = 0
        breathInPlayer?.play()
    }
    
    func playBreathOut() {
        breathOutPlayer?.currentTime = 0
        breathOutPlayer?.play()
    }
    
    func playBreathComplete() {
        breathCompletePlayer?.currentTime = 0
        breathCompletePlayer?.play()
    }
    
    func stopBreathSounds() {
        breathInPlayer?.stop()
        breathOutPlayer?.stop()
        breathCompletePlayer?.stop()
    }
    
    private func canPlaySound() -> Bool {
        let currentTime = Date().timeIntervalSince1970
        return currentTime - lastSoundTime >= minSoundInterval
    }
}
