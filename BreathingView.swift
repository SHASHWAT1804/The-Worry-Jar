import SwiftUI

/// Enhanced breathing exercise with better UX and instructions
struct BreathingView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    
    @State private var isInhaling = true
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0.3
    @State private var cycleCount = 0
    @State private var showInstructions = true
    
    var body: some View {
        ZStack {
            // Adaptive gradient background
            LinearGradient(
                colors: backgroundColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top bar with close button
                HStack {
                    Button(action: {
                        HapticManager.shared.playSelection()
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    
                    Spacer()
                }
                
                Spacer()
                
                // Instructions (fade out after first cycle)
                if showInstructions {
                    VStack(spacing: 12) {
                        Text("Find a comfortable position")
                            .font(.system(size: 18, weight: .medium, design: .rounded))
                            .foregroundColor(.primary.opacity(0.7))
                        
                        Text("Follow the circle's rhythm")
                            .font(.system(size: 16, weight: .regular, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 40)
                    .transition(.opacity)
                }
                
                // Breathing instruction
                VStack(spacing: 16) {
                    Text(isInhaling ? "Breathe In" : "Breathe Out")
                        .font(.system(size: 38, weight: .light, design: .rounded))
                        .foregroundColor(.primary.opacity(0.85))
                        .animation(.easeInOut(duration: 4), value: isInhaling)
                    
                    // Count indicator
                    Text("\(isInhaling ? "4" : "4") seconds")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                        .opacity(0.6)
                }
                .padding(.bottom, 60)
                
                // Animated breathing circle
                ZStack {
                    // Outer glow layers
                    ForEach(0..<3) { index in
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        glowColor.opacity(opacity * 0.2),
                                        glowColor.opacity(opacity * 0.1),
                                        Color.clear
                                    ],
                                    center: .center,
                                    startRadius: 60,
                                    endRadius: 180 + CGFloat(index * 30)
                                )
                            )
                            .frame(width: 320, height: 320)
                            .scaleEffect(scale * (1.0 + CGFloat(index) * 0.1))
                            .opacity(1.0 - Double(index) * 0.3)
                    }
                    
                    // Main circle
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: mainCircleColors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 160, height: 160)
                        .scaleEffect(scale)
                    
                    // Inner highlight
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(0.5),
                                    Color.white.opacity(0.2),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 50
                            )
                        )
                        .frame(width: 90, height: 90)
                        .offset(x: -25, y: -25)
                        .scaleEffect(scale)
                }
                
                Spacer()
                
                // Cycle counter
                VStack(spacing: 8) {
                    Text("Cycle \(cycleCount)")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                    
                    Text("Take as many breaths as you need")
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundColor(.secondary.opacity(0.7))
                }
                .padding(.bottom, 50)
            }
        }
        .onAppear {
            startBreathingCycle()
            
            // Hide instructions after first cycle
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
                withAnimation(.easeOut(duration: 1.0)) {
                    showInstructions = false
                }
            }
        }
    }
    
    private var backgroundColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.15, green: 0.2, blue: 0.3),
                Color(red: 0.2, green: 0.15, blue: 0.3),
                Color(red: 0.25, green: 0.2, blue: 0.35)
            ]
        } else {
            return [
                Color(red: 0.82, green: 0.88, blue: 0.98),
                Color(red: 0.88, green: 0.82, blue: 0.98),
                Color(red: 0.92, green: 0.88, blue: 1.0)
            ]
        }
    }
    
    private var glowColor: Color {
        colorScheme == .dark ? Color.cyan : Color.blue
    }
    
    private var mainCircleColors: [Color] {
        if colorScheme == .dark {
            return [
                Color.cyan.opacity(0.7),
                Color.blue.opacity(0.6)
            ]
        } else {
            return [
                Color.blue.opacity(0.7),
                Color.purple.opacity(0.6)
            ]
        }
    }
    
    private func startBreathingCycle() {
        // Initial inhale
        withAnimation(.easeInOut(duration: 4)) {
            scale = 1.2
            opacity = 0.8
            isInhaling = true
        }
        
        // Continue cycling
        Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { _ in
            if isInhaling {
                // Exhale
                withAnimation(.easeInOut(duration: 4)) {
                    scale = 0.5
                    opacity = 0.3
                    isInhaling = false
                }
            } else {
                // Inhale
                withAnimation(.easeInOut(duration: 4)) {
                    scale = 1.2
                    opacity = 0.8
                    isInhaling = true
                    cycleCount += 1
                }
            }
        }
    }
}
