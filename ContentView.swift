import SwiftUI
import SpriteKit

/// Main view with tab navigation and real-time updates
struct ContentView: View {
    @StateObject private var moodStore = MoodStore.shared
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Jar Tab
            JarView()
                .tabItem {
                    Label("Jar", systemImage: "drop.circle.fill")
                }
                .tag(0)
            
            // Today Tab
            DailySummaryView()
                .tabItem {
                    Label("Today", systemImage: "calendar.circle.fill")
                }
                .tag(1)
            
            // Monthly Tab
            MonthlyReportView()
                .tabItem {
                    Label("Monthly", systemImage: "chart.bar.fill")
                }
                .tag(2)
            
            // Breathe Tab
            BreathingView()
                .tabItem {
                    Label("Breathe", systemImage: "wind")
                }
                .tag(3)
        }
        .accentColor(Color(red: 0.0, green: 0.48, blue: 1.0))
        .environmentObject(moodStore)
        .onChange(of: selectedTab) { newTab in
            // Enable haptics only on Jar tab
            if newTab == 0 {
                HapticManager.shared.enable()
            } else {
                HapticManager.shared.disable()
            }
        }
        .onAppear {
            // Enable haptics on launch (starts on Jar tab)
            HapticManager.shared.enable()
        }
    }
}

/// Jar view with premium visual design and real-time updates
struct JarView: View {
    @EnvironmentObject var moodStore: MoodStore
    @Environment(\.colorScheme) var colorScheme
    @State private var scene: JarScene?
    
    var body: some View {
        NavigationView {
            ZStack {
                // Adaptive background with subtle gradient
                LinearGradient(
                    colors: colorScheme == .dark ? 
                        [Color(UIColor.systemBackground), Color(UIColor.systemBackground)] :
                        [Color(red: 0.97, green: 0.97, blue: 0.99), Color(red: 0.95, green: 0.96, blue: 0.98)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                // SpriteKit jar scene
                if let scene = scene {
                    SpriteView(scene: scene, options: [.allowsTransparency])
                        .ignoresSafeArea()
                }
                
                VStack(spacing: 0) {
                    Spacer()
                    
                    // Emotion picker at bottom
                    EmotionPickerView { marbleType, emotionName in
                        scene?.spawnMarble(type: marbleType, emotionName: emotionName)
                        moodStore.addEntry(isHeavy: marbleType == .heavy, emotionName: emotionName)
                    }
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        HapticManager.shared.playSelection()
                        scene?.emptyJar()
                        moodStore.clearJarVisually()
                    }) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(Color(red: 0.0, green: 0.48, blue: 1.0))
                    }
                }
            }
            .onAppear {
                if scene == nil {
                    setupScene()
                }
                checkDailyReset()
            }
        }
    }
    
    private func setupScene() {
        let newScene = JarScene()
        newScene.scaleMode = .resizeFill
        
        // Set initial size to avoid zero-size issues
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            newScene.size = window.bounds.size
        } else {
            newScene.size = CGSize(width: 390, height: 844) // Default iPhone size
        }
        
        scene = newScene
    }
    
    private func checkDailyReset() {
        if moodStore.shouldResetJarVisually() {
            // Clear jar visually but keep data
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                scene?.clearJarVisually()
            }
        }
    }
}

#Preview {
    ContentView()
}
