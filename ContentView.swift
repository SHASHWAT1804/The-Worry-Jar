import SwiftUI
import SpriteKit

// MARK: - Design Tokens

/// Centralized design system for consistent styling
enum DS {
    static let accent = Color(red: 0.22, green: 0.47, blue: 0.96)
    static let accentDark = Color(red: 0.30, green: 0.55, blue: 1.0)
    static let heavy = Color(red: 0.52, green: 0.32, blue: 0.64)
    static let light = Color(red: 0.38, green: 0.78, blue: 0.94)
    
    static let cardRadius: CGFloat = 22
    static let buttonRadius: CGFloat = 14
    static let spacing: CGFloat = 20
    
    static let cardShadow: Color = .black.opacity(0.05)
    static let cardShadowRadius: CGFloat = 14
    
    static func cardBackground(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(UIColor.secondarySystemBackground).opacity(0.55)
            : Color(UIColor.secondarySystemBackground).opacity(0.65)
    }
}

// MARK: - Root

struct ContentView: View {
    @StateObject private var moodStore = MoodStore.shared
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            JarView()
                .tabItem { Label("Jar", systemImage: "drop.fill") }
                .tag(0)
            
            DailySummaryView()
                .tabItem { Label("Today", systemImage: "sun.max.fill") }
                .tag(1)
            
            MonthlyReportView()
                .tabItem { Label("Monthly", systemImage: "chart.bar.fill") }
                .tag(2)
            
            BreathingView()
                .tabItem { Label("Breathe", systemImage: "wind") }
                .tag(3)
        }
        .tint(DS.accent)
        .environmentObject(moodStore)
        .onChange(of: selectedTab) { newTab in
            HapticManager.shared.playSelection()
            SoundManager.shared.jarSoundsEnabled = (newTab == 0)
            if newTab == 0 { HapticManager.shared.enable() }
            else { HapticManager.shared.disable() }
        }
        .onAppear {
            HapticManager.shared.enable()
            SoundManager.shared.jarSoundsEnabled = true
        }
    }
}

// MARK: - Jar View

struct JarView: View {
    @EnvironmentObject var moodStore: MoodStore
    @Environment(\.colorScheme) var colorScheme
    @State private var scene: JarScene?
    @State private var resetAngle: Double = 0
    @State private var resetScale: Double = 1.0
    @State private var resetPressed = false
    
    var body: some View {
        NavigationView {
            ZStack {
                background
                
                if let scene = scene {
                    SpriteView(scene: scene, options: [.allowsTransparency])
                        .ignoresSafeArea()
                }
                
                VStack(spacing: 0) {
                    Spacer()
                    EmotionPickerView { type, name in
                        scene?.spawnMarble(type: type, emotionName: name)
                        moodStore.addEntry(isHeavy: type == .heavy, emotionName: name)
                    }
                    .padding(.bottom, 8)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("The Worry Jar")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary.opacity(0.8))
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    resetButton
                }
            }
            .onAppear {
                if scene == nil { setupScene() }
                checkDailyReset()
            }
        }
    }
    
    // MARK: - Reset Button
    
    private var resetButton: some View {
        Button(action: performReset) {
            Image(systemName: "arrow.trianglehead.2.counterclockwise.rotate.90")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.accent)
                .frame(width: 36, height: 36)
                .background(
                    Circle()
                        .fill(DS.accent.opacity(colorScheme == .dark ? 0.15 : 0.08))
                )
                .rotationEffect(.degrees(resetAngle))
                .scaleEffect(resetScale)
        }
    }
    
    private func performReset() {
        HapticManager.shared.playSelection()
        
        // Spin + overshoot bounce
        withAnimation(.spring(response: 0.5, dampingFraction: 0.55, blendDuration: 0)) {
            resetAngle -= 360
            resetScale = 1.25
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                resetScale = 1.0
            }
        }
        
        // Success haptic after animation settles
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            HapticManager.shared.playSuccess()
        }
        
        scene?.emptyJar()
        moodStore.clearJarVisually()
    }
    
    // MARK: - Helpers
    
    private var background: some View {
        LinearGradient(
            colors: colorScheme == .dark
                ? [Color(UIColor.systemBackground), Color(UIColor.systemBackground)]
                : [Color(red: 0.96, green: 0.97, blue: 0.99),
                   Color(red: 0.93, green: 0.94, blue: 0.98)],
            startPoint: .top, endPoint: .bottom
        )
        .ignoresSafeArea()
    }
    
    private func setupScene() {
        let s = JarScene()
        s.scaleMode = .resizeFill
        if let ws = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let w = ws.windows.first {
            s.size = w.bounds.size
        } else {
            s.size = CGSize(width: 390, height: 844)
        }
        scene = s
    }
    
    private func checkDailyReset() {
        if moodStore.shouldResetJarVisually() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                scene?.clearJarVisually()
            }
        }
    }
}

#Preview { ContentView() }
