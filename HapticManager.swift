import CoreHaptics
import UIKit

/// Professional haptic feedback manager with custom CoreHaptics patterns
class HapticManager {
    @MainActor static let shared = HapticManager()
    
    private var engine: CHHapticEngine?
    private var lastHapticTime: TimeInterval = 0
    private let minimumHapticInterval: TimeInterval = 0.09  // 90ms debounce
    
    private init() {
        setupHaptics()
    }
    
    private func setupHaptics() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        
        do {
            engine = try CHHapticEngine()
            try engine?.start()
            
            // Reset engine on interruption
            engine?.resetHandler = { [weak self] in
                do {
                    try self?.engine?.start()
                } catch {
                    print("Failed to restart haptic engine: \(error)")
                }
            }
        } catch {
            print("Haptic engine failed to start: \(error)")
        }
    }
    
    /// Heavy thud - feels like rock hitting glass
    func playHeavyThud() {
        guard shouldPlayHaptic() else { return }
        
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = engine else {
            // Fallback
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()
            return
        }
        
        do {
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.9)
            
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [intensity, sharpness],
                relativeTime: 0
            )
            
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            print("Failed to play heavy thud: \(error)")
        }
    }
    
    /// Medium bump - marble to marble collision
    func playMediumBump() {
        guard shouldPlayHaptic() else { return }
        
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = engine else {
            // Fallback
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            return
        }
        
        do {
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
            
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [intensity, sharpness],
                relativeTime: 0
            )
            
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            print("Failed to play medium bump: \(error)")
        }
    }
    
    /// Light tick - soft collision
    func playLightTick() {
        guard shouldPlayHaptic() else { return }
        
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = engine else {
            // Fallback
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
            return
        }
        
        do {
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.25)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
            
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [intensity, sharpness],
                relativeTime: 0
            )
            
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            print("Failed to play light tick: \(error)")
        }
    }
    
    /// Release wave - calming fade for emptying jar
    func playReleaseWave() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = engine else {
            // Fallback
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
            return
        }
        
        do {
            var events = [CHHapticEvent]()
            
            // Create fading wave pattern over 0.8s
            let steps = 8
            for i in 0..<steps {
                let time = Double(i) * 0.1
                let intensityValue = Float(1.0 - (Double(i) / Double(steps)))
                
                let intensity = CHHapticEventParameter(
                    parameterID: .hapticIntensity,
                    value: intensityValue * 0.7
                )
                let sharpness = CHHapticEventParameter(
                    parameterID: .hapticSharpness,
                    value: 0.3
                )
                
                let event = CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [intensity, sharpness],
                    relativeTime: time
                )
                events.append(event)
            }
            
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            print("Failed to play release wave: \(error)")
        }
    }
    
    /// Very soft tick for button taps
    func playSelection() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics,
              let engine = engine else {
            // Fallback
            let generator = UISelectionFeedbackGenerator()
            generator.selectionChanged()
            return
        }
        
        do {
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.15)
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15)
            
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [intensity, sharpness],
                relativeTime: 0
            )
            
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: 0)
        } catch {
            print("Failed to play selection: \(error)")
        }
    }
    
    /// Debounce haptics to prevent spam (max 1 per 90ms)
    private func shouldPlayHaptic() -> Bool {
        let currentTime = Date().timeIntervalSince1970
        guard currentTime - lastHapticTime >= minimumHapticInterval else {
            return false
        }
        lastHapticTime = currentTime
        return true
    }
    
    // Legacy methods for compatibility
    func playHeavyImpact() {
        playHeavyThud()
    }
    
    func playLightTap() {
        playLightTick()
    }
    
    func playSoftRelease() {
        playReleaseWave()
    }
}
