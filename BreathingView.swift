import SwiftUI

/// Premium breathing experience — layered organic animation, phase-synced haptics, meditative immersion
struct BreathingView: View {
    @Environment(\.colorScheme) var colorScheme
    
    enum Phase: String {
        case inhale = "Breathe In"
        case holdIn = "Hold"
        case exhale = "Breathe Out"
        case rest = "Rest"
    }
    
    // Core animation state
    @State private var phase: Phase = .inhale
    @State private var orbScale: CGFloat = 0.32
    @State private var glowOpacity: Double = 0.06
    @State private var orbBlur: CGFloat = 0
    @State private var bgHue: Double = 0
    @State private var cycles = 0
    @State private var active = false
    @State private var showGuide = true
    
    // Ring rotation (perpetual)
    @State private var outerRingAngle: Double = 0
    @State private var innerRingAngle: Double = 0
    @State private var petalAngle: Double = 0
    
    // Particle layer
    @State private var particlePhase: Double = 0
    
    // Secondary orb
    @State private var secondaryScale: CGFloat = 0.28
    @State private var secondaryOffset: CGFloat = 10
    
    // Timing: 4-4-6-2 = 16s cycle
    private let tIn: Double = 4
    private let tHold: Double = 4
    private let tOut: Double = 6
    private let tRest: Double = 2
    
    var body: some View {
        ZStack {
            bgGradient
                .hueRotation(.degrees(bgHue * 8))
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                phaseLabel.padding(.bottom, 44)
                breathingOrb
                Spacer()
                footer.padding(.bottom, 52)
            }
        }
        .onAppear { beginSession() }
        .onDisappear {
            active = false
            HapticManager.shared.disableBreathing()
            SoundManager.shared.stopBreathSounds()
        }
    }

    // MARK: - Phase Label
    
    private var phaseLabel: some View {
        VStack(spacing: 14) {
            Text(phase.rawValue)
                .font(.system(size: 28, weight: .thin, design: .rounded))
                .tracking(2)
                .foregroundColor(.primary.opacity(0.75))
                .id(phase)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .offset(y: 6)).combined(with: .scale(scale: 0.97)),
                    removal: .opacity.combined(with: .offset(y: -6)).combined(with: .scale(scale: 1.03))
                ))
                .animation(.easeInOut(duration: 0.5), value: phase)
            
            // Phase dots
            HStack(spacing: 10) {
                ForEach(Array(zip(
                    [Phase.inhale, .holdIn, .exhale, .rest].indices,
                    [Phase.inhale, .holdIn, .exhale, .rest]
                )), id: \.0) { _, p in
                    Capsule()
                        .fill(p == phase ? orbTint : orbTint.opacity(0.12))
                        .frame(width: p == phase ? 22 : 5, height: 4)
                        .animation(.spring(response: 0.4, dampingFraction: 0.65), value: phase)
                }
            }
        }
    }
    
    // MARK: - Breathing Orb Composition
    
    private var breathingOrb: some View {
        ZStack {
            // Layer 1: Floating particles (8 tiny dots orbiting)
            particleRing
            
            // Layer 2: Petal bloom — 6 ellipses forming organic flower
            petalBloom
            
            // Layer 3: Concentric rings — alternating solid/dashed, counter-rotating
            concentricRings
            
            // Layer 4: Ambient glow halo
            ambientGlow
            
            // Layer 5: Secondary depth orb
            secondaryOrb
            
            // Layer 6: Main orb with gradient
            mainOrb
            
            // Layer 7: Specular highlight
            specularHighlight
        }
    }
    
    // MARK: - Particle Ring
    
    private var particleRing: some View {
        ForEach(0..<8, id: \.self) { i in
            Circle()
                .fill(orbTint.opacity(glowOpacity * 0.5))
                .frame(width: 4, height: 4)
                .offset(y: -140 * orbScale)
                .rotationEffect(.degrees(Double(i) * 45 + particlePhase))
                .scaleEffect(orbScale)
                .blur(radius: 1)
        }
    }
    
    // MARK: - Petal Bloom
    
    private var petalBloom: some View {
        ForEach(0..<6, id: \.self) { i in
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [
                            orbTint.opacity(glowOpacity * 0.08),
                            orbTint.opacity(glowOpacity * 0.02)
                        ],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .frame(width: 130, height: 52)
                .offset(y: -60)
                .rotationEffect(.degrees(Double(i) * 60 + petalAngle))
                .scaleEffect(orbScale * 0.88)
        }
    }
    
    // MARK: - Concentric Rings
    
    private var concentricRings: some View {
        ForEach(0..<5, id: \.self) { i in
            let size: CGFloat = 160 + CGFloat(i) * 50
            let isDashed = i > 2
            let isOuter = i % 2 == 0
            
            Circle()
                .stroke(
                    orbTint.opacity(glowOpacity * (0.25 - Double(i) * 0.04)),
                    style: StrokeStyle(
                        lineWidth: i == 0 ? 1.4 : 0.7,
                        dash: isDashed ? [5, 10] : []
                    )
                )
                .frame(width: size, height: size)
                .scaleEffect(orbScale * (1.0 + CGFloat(i) * 0.025))
                .rotationEffect(.degrees(
                    (isOuter ? outerRingAngle : innerRingAngle) + Double(i) * 20
                ))
        }
    }
    
    // MARK: - Ambient Glow
    
    private var ambientGlow: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        orbTint.opacity(glowOpacity * 0.5),
                        orbTint.opacity(glowOpacity * 0.18),
                        orbTint.opacity(glowOpacity * 0.04),
                        .clear
                    ],
                    center: .center,
                    startRadius: 25,
                    endRadius: 190
                )
            )
            .frame(width: 380, height: 380)
            .scaleEffect(orbScale)
            .blur(radius: orbBlur + 3)
    }
    
    // MARK: - Secondary Orb
    
    private var secondaryOrb: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        orbTint.opacity(0.45),
                        orbTint.opacity(0.12),
                        .clear
                    ],
                    center: UnitPoint(x: 0.62, y: 0.58),
                    startRadius: 4,
                    endRadius: 55
                )
            )
            .frame(width: 100, height: 100)
            .scaleEffect(secondaryScale)
            .offset(x: secondaryOffset, y: secondaryOffset)
            .blur(radius: 1.5)
    }
    
    // MARK: - Main Orb
    
    private var mainOrb: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        orbTint.opacity(0.95),
                        orbTint.opacity(0.55),
                        orbTint.opacity(0.15)
                    ],
                    center: UnitPoint(x: 0.36, y: 0.30),
                    startRadius: 4,
                    endRadius: 80
                )
            )
            .frame(width: 152, height: 152)
            .scaleEffect(orbScale)
            .shadow(color: orbTint.opacity(glowOpacity * 0.55), radius: 40)
    }
    
    // MARK: - Specular Highlight
    
    private var specularHighlight: some View {
        Ellipse()
            .fill(
                RadialGradient(
                    colors: [
                        .white.opacity(0.55),
                        .white.opacity(0.12),
                        .clear
                    ],
                    center: UnitPoint(x: 0.42, y: 0.38),
                    startRadius: 0,
                    endRadius: 30
                )
            )
            .frame(width: 56, height: 40)
            .offset(x: -20, y: -24)
            .scaleEffect(orbScale)
            .rotationEffect(.degrees(-12))
    }

    // MARK: - Footer
    
    private var footer: some View {
        VStack(spacing: 10) {
            if showGuide {
                Text("Follow the rhythm")
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(.secondary.opacity(0.45))
                    .transition(.opacity)
            }
            if cycles > 0 {
                Text("\(cycles) \(cycles == 1 ? "cycle" : "cycles") complete")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary.opacity(0.3))
                    .contentTransition(.numericText())
            }
        }
    }
    
    // MARK: - Colors
    
    private var orbTint: Color {
        colorScheme == .dark
            ? Color(red: 0.38, green: 0.68, blue: 1.0)
            : Color(red: 0.22, green: 0.48, blue: 0.95)
    }
    
    private var bgGradient: some View {
        let c: [Color] = colorScheme == .dark
            ? [Color(red: 0.04, green: 0.05, blue: 0.12),
               Color(red: 0.07, green: 0.05, blue: 0.16),
               Color(red: 0.05, green: 0.07, blue: 0.13)]
            : [Color(red: 0.95, green: 0.96, blue: 1.0),
               Color(red: 0.96, green: 0.95, blue: 1.0),
               Color(red: 0.97, green: 0.97, blue: 1.0)]
        return LinearGradient(colors: c, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    
    // MARK: - Breathing Engine
    
    private func beginSession() {
        active = true
        HapticManager.shared.enableBreathing()
        
        // Perpetual ring rotations — different speeds for organic feel
        withAnimation(.linear(duration: 50).repeatForever(autoreverses: false)) {
            outerRingAngle = 360
        }
        withAnimation(.linear(duration: 70).repeatForever(autoreverses: false)) {
            innerRingAngle = -360
        }
        withAnimation(.linear(duration: 100).repeatForever(autoreverses: false)) {
            petalAngle = 360
        }
        withAnimation(.linear(duration: 30).repeatForever(autoreverses: false)) {
            particlePhase = 360
        }
        
        // Hide guide after first cycle
        after(16) { withAnimation(.easeOut(duration: 1.0)) { showGuide = false } }
        
        cycle()
    }
    
    private func cycle() {
        guard active else { return }
        
        // ── INHALE: expand, brighten, lift ──
        phase = .inhale
        HapticManager.shared.playBreathInhale(duration: tIn)
        SoundManager.shared.playBreathIn()
        
        withAnimation(.timingCurve(0.22, 0.1, 0.28, 1.0, duration: tIn)) {
            orbScale = 1.18
            secondaryScale = 1.08
            secondaryOffset = 6
            glowOpacity = 0.92
            orbBlur = 0
            bgHue = 1.0
        }
        
        after(tIn) { [self] in
            guard active else { return }
            
            // ── HOLD: gentle shimmer, subtle breathing pulse ──
            phase = .holdIn
            HapticManager.shared.playBreathHold(duration: tHold)
            
            // Two half-duration waves that fit exactly in tHold
            let halfWave = tHold / 2.0
            withAnimation(.easeInOut(duration: halfWave).repeatCount(2, autoreverses: true)) {
                glowOpacity = 0.72
                orbBlur = 2
                orbScale = 1.14
                secondaryScale = 1.02
            }
            
            after(tHold) { [self] in
                guard active else { return }
                
                // ── EXHALE: contract, soften, dissolve ──
                phase = .exhale
                HapticManager.shared.playBreathExhale(duration: tOut)
                SoundManager.shared.playBreathOut()
                
                withAnimation(.timingCurve(0.40, 0.0, 0.56, 1.0, duration: tOut)) {
                    orbScale = 0.32
                    secondaryScale = 0.28
                    secondaryOffset = 10
                    glowOpacity = 0.08
                    orbBlur = 8
                    bgHue = 0
                }
                
                after(tOut) { [self] in
                    guard active else { return }
                    
                    // ── REST: settle, clear ──
                    phase = .rest
                    cycles += 1
                    HapticManager.shared.playBreathCycleComplete()
                    SoundManager.shared.playBreathComplete()
                    
                    withAnimation(.easeInOut(duration: tRest * 0.55)) {
                        orbBlur = 0
                        glowOpacity = 0.06
                    }
                    
                    after(tRest) { cycle() }
                }
            }
        }
    }
    
    private func after(_ t: Double, _ action: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + t) {
            guard active else { return }
            action()
        }
    }
}
