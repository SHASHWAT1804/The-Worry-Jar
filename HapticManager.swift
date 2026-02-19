import CoreHaptics
import UIKit

/// Emotionally-aligned haptic feedback manager
@MainActor
final class HapticManager {
    static let shared = HapticManager()
    
    private var engine: CHHapticEngine?
    private var lastHapticTime: TimeInterval = 0
    private let minHapticInterval: TimeInterval = 0.1 // 100ms debounce
    
    private var isEnabled = false
    private var currentMoodRatio: Float = 0.5 // 0.0 = light, 1.0 = heavy
    
    private init() {
        setupEngine()
    }
    
    private func setupEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        
        do {
            engine = try CHHapticEngine()
            
            // Handle engine reset
            engine?.resetHandler = { [weak self] in
                Task { @MainActor in
                    do {
                        try self?.engine?.start()
                    } catch {
                        print("Failed to restart haptic engine: \(error)")
                    }
                }
            }
            
            // Handle engine stop
            engine?.stoppedHandler = { reason in
                print("Haptic engine stopped: \(reason)")
            }
        } catch {
            print("Failed to create haptic engine: \(error)")
        }
    }
    
    // MARK: - Enable/Disable (Battery Saving)
    
    func enable() {
        guard !isEnabled else { return }
        isEnabled = true
        
        do {
            try engine?.start()
        } catch {
            print("Failed to start haptic engine: \(error)")
        }
    }
    
    func disable() {
        guard isEnabled else { return }
        isEnabled = false
        engine?.stop()
    }
    
    // MARK: - Mood-Based Haptics
    
    func updateMoodLevel(heavyRatio: Double) {
        currentMoodRatio = Float(heavyRatio)
    }
    
    func playDrop(for type: MarbleType) {
        guard isEnabled, canPlayHaptic() else { return }
        
        // Calculate intensity based on marble type AND overall mood
        let baseIntensity: Float
        let baseSharpness: Float
        
        switch type {
        case .heavy:
            baseIntensity = 0.7
            baseSharpness = 0.3
        case .light:
            baseIntensity = 0.2
            baseSharpness = 0.7
        }
        
        // Adjust intensity based on jar mood
        // Light mood (0.0-0.3): reduce intensity
        // Neutral (0.3-0.6): normal
        // Heavy mood (0.6-1.0): increase intensity
        let moodMultiplier: Float
        if currentMoodRatio < 0.3 {
            moodMultiplier = 0.7 // Softer when jar is light
        } else if currentMoodRatio > 0.6 {
            moodMultiplier = 1.2 // Stronger when jar is heavy
        } else {
            moodMultiplier = 1.0
        }
        
        let finalIntensity = min(baseIntensity * moodMultiplier, 1.0)
        
        playCustomPattern(intensity: finalIntensity, sharpness: baseSharpness, duration: 0.08)
        
        // Play coordinated sound
        let marbleType = type
        Task { @MainActor in
            if marbleType == .heavy {
                SoundManager.shared.playHeavyDrop()
            } else {
                SoundManager.shared.playLightDrop()
            }
        }
    }
    
    func playRelease() {
        guard isEnabled else { return }
        
        // Calming release pattern - most satisfying haptic
        playReleasePattern()
        Task { @MainActor in
            SoundManager.shared.playRelease()
        }
    }
    
    nonisolated func playSelection() {
        // Light selection feedback (always enabled for UI)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
    
    // MARK: - Custom Patterns
    
    private func playCustomPattern(intensity: Float, sharpness: Float, duration: TimeInterval) {
        guard let engine = engine else { return }
        
        do {
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
                ],
                relativeTime: 0,
                duration: duration
            )
            
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            
            lastHapticTime = Date().timeIntervalSince1970
        } catch {
            print("Failed to play haptic: \(error)")
        }
    }
    
    private func playReleasePattern() {
        guard let engine = engine else { return }
        
        do {
            var events: [CHHapticEvent] = []
            
            // Create calming fade-out wave (0.8-1.2s)
            let steps = 10
            let totalDuration = 1.0
            
            for i in 0..<steps {
                let time = Double(i) * (totalDuration / Double(steps))
                let progress = Double(i) / Double(steps)
                
                // Smooth fade from 0.8 to 0
                let intensity = Float((1.0 - progress) * 0.8)
                
                let event = CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                    ],
                    relativeTime: time,
                    duration: 0.1
                )
                events.append(event)
            }
            
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            print("Failed to play release haptic: \(error)")
        }
    }
    
    private func canPlayHaptic() -> Bool {
        let currentTime = Date().timeIntervalSince1970
        return currentTime - lastHapticTime >= minHapticInterval
    }
}
