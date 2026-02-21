import CoreHaptics
import UIKit

/// Emotionally-aligned haptic feedback manager
/// Uses two separate CHHapticEngines — one for jar collisions, one for breathing —
/// so they never interfere with each other.
@MainActor
final class HapticManager {
    static let shared = HapticManager()
    
    // Jar engine — only active on Jar tab
    private var jarEngine: CHHapticEngine?
    private var jarEnabled = false
    private var lastHapticTime: TimeInterval = 0
    private let minHapticInterval: TimeInterval = 0.1
    private var currentMoodRatio: Float = 0.5
    
    // Breathing engine — completely independent, only active on Breathe tab
    private var breathEngine: CHHapticEngine?
    private var breathEnabled = false
    
    private init() {
        setupJarEngine()
        setupBreathEngine()
    }
    
    private func setupJarEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            jarEngine = try CHHapticEngine()
            jarEngine?.resetHandler = { [weak self] in
                Task { @MainActor in try? self?.jarEngine?.start() }
            }
            jarEngine?.stoppedHandler = { _ in }
        } catch {}
    }
    
    private func setupBreathEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            breathEngine = try CHHapticEngine()
            breathEngine?.resetHandler = { [weak self] in
                Task { @MainActor in try? self?.breathEngine?.start() }
            }
            breathEngine?.stoppedHandler = { _ in }
        } catch {}
    }
    
    // MARK: - Jar Enable / Disable
    
    func enable() {
        guard !jarEnabled else { return }
        jarEnabled = true
        try? jarEngine?.start()
    }
    
    func disable() {
        guard jarEnabled else { return }
        jarEnabled = false
        jarEngine?.stop()
    }

    // MARK: - Breathing Enable / Disable
    
    func enableBreathing() {
        guard !breathEnabled else { return }
        breathEnabled = true
        try? breathEngine?.start()
    }
    
    func disableBreathing() {
        guard breathEnabled else { return }
        breathEnabled = false
        breathEngine?.stop()
    }
    
    // MARK: - Mood-Based Haptics (Jar only)
    
    func updateMoodLevel(heavyRatio: Double) {
        currentMoodRatio = Float(heavyRatio)
    }
    
    func playDrop(for type: MarbleType) {
        guard jarEnabled, canPlayHaptic() else { return }
        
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
        
        playJarPattern(intensity: min(baseIntensity * moodMul, 1.0), sharpness: baseSharpness, duration: 0.08)
        
        let mt = type
        Task { @MainActor in
            if mt == .heavy { SoundManager.shared.playHeavyDrop() }
            else { SoundManager.shared.playLightDrop() }
        }
    }
    
    func playRelease() {
        guard jarEnabled else { return }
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

    // MARK: - Breathing Haptics (separate engine, completely isolated from jar)
    //
    // These use hapticContinuous events with parameter curves for smooth,
    // organic vibration that feels like actual breathing — nothing like
    // the sharp transient taps the jar uses.
    
    /// Inhale: strong building vibration that swells with the orb expansion
    func playBreathInhale(duration: TimeInterval) {
        guard breathEnabled, let engine = breathEngine else { return }
        do {
            let dur = duration - 0.1
            
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.15),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.10)
                ],
                relativeTime: 0, duration: dur
            )
            
            // Strong swell — noticeable start, builds to full intensity
            let intensityCurve = CHHapticParameterCurve(
                parameterID: .hapticIntensityControl,
                controlPoints: [
                    CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: 0.15),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.2, value: 0.35),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.45, value: 0.60),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.7, value: 0.80),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.9, value: 0.95),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur, value: 1.0)
                ],
                relativeTime: 0
            )
            
            let sharpnessCurve = CHHapticParameterCurve(
                parameterID: .hapticSharpnessControl,
                controlPoints: [
                    CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: 0.08),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.5, value: 0.15),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur, value: 0.22)
                ],
                relativeTime: 0
            )
            
            let pattern = try CHHapticPattern(events: [event], parameterCurves: [intensityCurve, sharpnessCurve])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }
    
    /// Hold: strong pulsing waves — clearly felt heartbeat rhythm
    func playBreathHold(duration: TimeInterval) {
        guard breathEnabled, let engine = breathEngine else { return }
        do {
            let dur = duration - 0.1
            
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.40),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.10)
                ],
                relativeTime: 0, duration: dur
            )
            
            // Two strong waves — clearly felt pulse
            let intensityCurve = CHHapticParameterCurve(
                parameterID: .hapticIntensityControl,
                controlPoints: [
                    CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: 0.40),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.2, value: 0.70),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.4, value: 0.30),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.6, value: 0.65),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.8, value: 0.35),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur, value: 0.20)
                ],
                relativeTime: 0
            )
            
            let pattern = try CHHapticPattern(events: [event], parameterCurves: [intensityCurve])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }
    
    /// Exhale: strong fade-out — starts powerful, dissolves to nothing
    func playBreathExhale(duration: TimeInterval) {
        guard breathEnabled, let engine = breathEngine else { return }
        do {
            let dur = duration - 0.1
            
            let event = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.18)
                ],
                relativeTime: 0, duration: dur
            )
            
            // Strong start, long powerful fade
            let intensityCurve = CHHapticParameterCurve(
                parameterID: .hapticIntensityControl,
                controlPoints: [
                    CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: 1.0),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.12, value: 0.85),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.30, value: 0.65),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.50, value: 0.42),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.70, value: 0.22),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur * 0.88, value: 0.08),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur, value: 0.0)
                ],
                relativeTime: 0
            )
            
            let sharpnessCurve = CHHapticParameterCurve(
                parameterID: .hapticSharpnessControl,
                controlPoints: [
                    CHHapticParameterCurve.ControlPoint(relativeTime: 0, value: 0.18),
                    CHHapticParameterCurve.ControlPoint(relativeTime: dur, value: 0.02)
                ],
                relativeTime: 0
            )
            
            let pattern = try CHHapticPattern(events: [event], parameterCurves: [intensityCurve, sharpnessCurve])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }
    
    /// Cycle complete: strong satisfying double-pulse
    func playBreathCycleComplete() {
        guard breathEnabled, let engine = breathEngine else { return }
        do {
            let tap1 = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.75),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
                ],
                relativeTime: 0, duration: 0.08
            )
            let bridge = CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.30),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.10)
                ],
                relativeTime: 0.10, duration: 0.14
            )
            let tap2 = CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.30)
                ],
                relativeTime: 0.26, duration: 0.08
            )
            
            let pattern = try CHHapticPattern(events: [tap1, bridge, tap2], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {}
    }

    // MARK: - Jar Patterns (sharp transients — completely different feel from breathing)
    
    private func playJarPattern(intensity: Float, sharpness: Float, duration: TimeInterval) {
        guard let engine = jarEngine else { return }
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
        guard let engine = jarEngine else { return }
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
