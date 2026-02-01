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
        }
        .accentColor(Color(red: 0.0, green: 0.48, blue: 1.0))
        .environmentObject(moodStore)
    }
}

/// Jar view with premium visual design and real-time updates
struct JarView: View {
    @EnvironmentObject var moodStore: MoodStore
    @Environment(\.colorScheme) var colorScheme
    @State private var scene: JarScene?
    @State private var showBreathing = false
    @State private var showEmptyPrompt = false
    
    var body: some View {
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
                // Top bar with breathing button
                HStack {
                    Spacer()
                    
                    Button(action: {
                        HapticManager.shared.playSelection()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            showBreathing = true
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "wind")
                                .font(.system(size: 13, weight: .semibold))
                            Text("Breathe")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.0, green: 0.48, blue: 1.0),
                                            Color(red: 0.0, green: 0.42, blue: 0.92)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .shadow(color: Color(red: 0.0, green: 0.48, blue: 1.0).opacity(0.3), radius: 8, x: 0, y: 4)
                        )
                    }
                    .padding(.top, 8)
                    .padding(.trailing, 20)
                }
                
                Spacer()
                
                // Emotion picker at bottom
                EmotionPickerView { marbleType, emotionName in
                    // Check if jar is full
                    if let jarScene = scene, jarScene.isJarFull() {
                        // Show jar full alert
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            showEmptyPrompt = true
                        }
                    } else {
                        scene?.spawnMarble(type: marbleType, emotionName: emotionName)
                        moodStore.addEntry(isHeavy: marbleType == .heavy, emotionName: emotionName)
                        checkJarFullness()
                    }
                }
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            
            // Heavy jar overlay with native iOS styling
            if showEmptyPrompt {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            showEmptyPrompt = false
                        }
                    }
                
                VStack(spacing: 20) {
                    // Icon
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.0, green: 0.48, blue: 1.0).opacity(0.15))
                            .frame(width: 64, height: 64)
                        
                        Image(systemName: "drop.circle.fill")
                            .font(.system(size: 32, weight: .medium))
                            .foregroundColor(Color(red: 0.0, green: 0.48, blue: 1.0))
                    }
                    .padding(.top, 8)
                    
                    VStack(spacing: 8) {
                        Text(scene?.isJarFull() == true ? "Jar is Full" : "Feeling Heavy?")
                            .font(.system(size: 22, weight: .semibold, design: .rounded))
                            .multilineTextAlignment(.center)
                        
                        Text(scene?.isJarFull() == true ? "Empty your jar to add more emotions" : "Take a moment to empty your jar and start fresh")
                            .font(.system(size: 15, weight: .regular, design: .rounded))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 8)
                    }
                    
                    VStack(spacing: 12) {
                        Button(action: {
                            HapticManager.shared.playSelection()
                            scene?.emptyJar()
                            moodStore.clearJarVisually()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                showEmptyPrompt = false
                            }
                        }) {
                            Text("Empty Jar")
                                .font(.system(size: 17, weight: .semibold, design: .rounded))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 0.0, green: 0.48, blue: 1.0),
                                                    Color(red: 0.0, green: 0.42, blue: 0.92)
                                                ],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                )
                        }
                        
                        Button(action: {
                            HapticManager.shared.playSelection()
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                showEmptyPrompt = false
                            }
                        }) {
                            Text("Not Yet")
                                .font(.system(size: 17, weight: .medium, design: .rounded))
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                                )
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .padding(28)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color(UIColor.systemBackground))
                        .shadow(color: .black.opacity(0.25), radius: 30, x: 0, y: 15)
                )
                .padding(.horizontal, 32)
                .transition(.scale(scale: 0.95).combined(with: .opacity))
            }
        }
        .sheet(isPresented: $showBreathing) {
            BreathingView()
        }
        .onAppear {
            setupScene()
            checkDailyReset()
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
    
    private func checkJarFullness() {
        let heavyPercentage = moodStore.todayStats.heavyPercentage
        
        if heavyPercentage > 0.7 && moodStore.todayStats.total > 5 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    showEmptyPrompt = true
                }
            }
        }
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
