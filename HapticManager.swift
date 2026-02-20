import CoreHaptics
import UIKit

/// Emotionally-aligned haptic feedback manager
@MainActor
final class HapticManager {
    static let shared = HapticManager()
    
    private var engine: CHHapticEngine?
    private var lastHapticTime: TimeInterval = 0
    private let minHapticInterval: TimeInterval = 0.1
    
    private var isEnabled = false
    private var currentMoodRatio: Float = 0.5
    
    private init() { setupEngine() }
    
    private func setupEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            engine?.resetHandler = { [weak self] in
                Task { @MainActor in try? self?.engine?.start() }
            }
            engine?.stoppedHandler = { _ in }
        } catch {
            print("Haptic engine init failed: \(error)")
        }
    }
    
    // MARK: - Enable / Disable
    
    func enable() {
        guard !isEnabled else { return }
        isEnabled = true
        try? engine?.start()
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
        
        let baseIntensity: Float
        let baseSharpness: Float
        
        switch type {
        case .heavy:
            baseIntensity = 0.7; baseSharpness = 0.3
        case .light:
            baseIntensity = 0.2; baseSharpness = 0.7
        }
        
        let moodMul: Float
        if currentMoodRatio < 0.3 { moodMul = 0.7 }
        else if currentMoodRatio > 0.6 { moodMul = 1.2 }
        else { moodMul = 1.0 }
        
        playCustomPattern(intensity: min(baseIntensity * moodMul, 1.0), sharpness: baseSharpness, duration: 0.08)
        
        let mt = type
        Task { @MainActor in
            if mt == .heavy { SoundManager.shared.playHeavyDrop() }
            else { SoundManager.shared.playLightDrop() }
        }
    }
    
    func playRelease() {
        guard isEnabled else { return }
        playReleasePattern()
        Task { @MainActor in SoundManager.shared.playRelease() }
    }
    
    // MARK: - UI Haptics (always available, nonisolated)
    
    nonisolated func playSelection() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    
    nonisolated func playMediumImpact() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    
    nonisolated func playSuccess() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
    
    // MARK: - Breathing Haptics
    
    /// Gentle rising haptic that syncs with inhale — soft crescendo
    func playBreathInhale() {
        guard let engine = engine else { return }
        do {
            var events: [CHHapticEvent] = []
            let steps = 6
            let dur = 0.6
            for i in 0..<steps {
                let t = Double(i) * (dur / Double(steps))
                let progress = Float(i) / Float(steps)
                // Gentle ramp from 0.1 → 0.4
                let intensity = 0.1 + progress * 0.3
                events.append(CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15)
                    ],
                    relativeTime: t, duration: 0.06
                ))
            }
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }
    
    /// Soft fading haptic that syncs with exhale — gentle decrescendo
    func playBreathExhale() {
        guard let engine = engine else { return }
        do {
            var events: [CHHapticEvent] = []
            let steps = 5
            let dur = 0.5
            for i in 0..<steps {
                let t = Double(i) * (dur / Double(steps))
                let progress = Float(i) / Float(steps)
                // Gentle fade from 0.35 → 0.05
                let intensity: Float = 0.35 - progress * 0.3
                events.append(CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
                    ],
                    relativeTime: t, duration: 0.06
                ))
            }
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }
    
    /// Single soft tick for hold phase transition
    func playBreathTick() {
        guard let engine = engine else { return }
        do {
            let event = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.18),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.08)
                ],
                relativeTime: 0, duration: 0.04
            )
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }
    
    /// Subtle success haptic when a full breathing cycle completes — two soft taps
    func playBreathCycleComplete() {
        guard let engine = engine else { return }
        do {
            let tap1 = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.25),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.12)
                ],
                relativeTime: 0, duration: 0.05
            )
            let tap2 = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.35),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.15)
                ],
                relativeTime: 0.12, duration: 0.05
            )
            let pattern = try CHHapticPattern(events: [tap1, tap2], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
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
                relativeTime: 0, duration: duration
            )
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
            lastHapticTime = Date().timeIntervalSince1970
        } catch {}
    }
    
    private func playReleasePattern() {
        guard let engine = engine else { return }
        do {
            var events: [CHHapticEvent] = []
            let steps = 8; let dur = 0.8
            for i in 0..<steps {
                let t = Double(i) * (dur / Double(steps))
                let intensity = Float((1.0 - Double(i) / Double(steps)) * 0.7)
                events.append(CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
                    ],
                    relativeTime: t, duration: 0.08
                ))
            }
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }
    
    private func canPlayHaptic() -> Bool {
        Date().timeIntervalSince1970 - lastHapticTime >= minHapticInterval
    }
}
