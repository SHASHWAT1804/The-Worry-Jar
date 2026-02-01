import SwiftUI

/// Collapsible emotion picker that doesn't hide the jar
struct EmotionPickerView: View {
    let onEmotionSelected: (MarbleType, String) -> Void
    @State private var isExpanded = false
    
    private let emotions: [(emoji: String, label: String, type: MarbleType)] = [
        // Heavy emotions
        ("😔", "Sad", .heavy),
        ("😟", "Anxious", .heavy),
        ("😤", "Frustrated", .heavy),
        ("😰", "Worried", .heavy),
        ("😢", "Upset", .heavy),
        ("😣", "Stressed", .heavy),
        
        // Light emotions
        ("😊", "Happy", .light),
        ("😌", "Calm", .light),
        ("🙂", "Content", .light),
        ("😄", "Joyful", .light),
        ("🥰", "Loved", .light),
        ("😇", "Peaceful", .light),
        ("🤗", "Grateful", .light),
        ("😎", "Confident", .light)
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            if isExpanded {
                // Full emotion picker
                VStack(spacing: 16) {
                    // Handle bar
                    Button(action: {
                        HapticManager.shared.playSelection()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            isExpanded = false
                        }
                    }) {
                        VStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                .fill(Color.secondary.opacity(0.4))
                                .frame(width: 36, height: 5)
                            
                            Image(systemName: "chevron.down")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 10)
                    }
                    
                    Text("How are you feeling?")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary)
                        .padding(.top, 2)
                    
                    // Scrollable emotion grid
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: [
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)
                        ], spacing: 12) {
                            ForEach(emotions, id: \.label) { emotion in
                                EmotionButton(
                                    emoji: emotion.emoji,
                                    label: emotion.label,
                                    isHeavy: emotion.type == .heavy,
                                    isCompact: false
                                ) {
                                    HapticManager.shared.playSelection()
                                    onEmotionSelected(emotion.type, emotion.label)
                                    
                                    // Auto-collapse after selection
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                            isExpanded = false
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 24)
                    }
                    .frame(maxHeight: 300)
                }
                .background(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                        .shadow(color: .black.opacity(0.12), radius: 25, x: 0, y: -8)
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                // Compact floating button
                Button(action: {
                    HapticManager.shared.playSelection()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        isExpanded = true
                    }
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22, weight: .semibold))
                        
                        Text("Add Emotion")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                        
                        Image(systemName: "chevron.up")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 15)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.0, green: 0.48, blue: 1.0),
                                        Color(red: 0.0, green: 0.42, blue: 0.92)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: Color(red: 0.0, green: 0.48, blue: 1.0).opacity(0.35), radius: 16, x: 0, y: 8)
                    )
                }
                .padding(.bottom, 24)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}

/// Individual emotion button with adaptive colors
struct EmotionButton: View {
    let emoji: String
    let label: String
    let isHeavy: Bool
    let isCompact: Bool
    let action: () -> Void
    
    @State private var isPressed = false
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        Button(action: {
            action()
        }) {
            VStack(spacing: isCompact ? 4 : 8) {
                Text(emoji)
                    .font(.system(size: isCompact ? 28 : 36))
                
                Text(label)
                    .font(.system(size: isCompact ? 10 : 12, weight: .medium, design: .rounded))
                    .foregroundColor(.primary.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: isCompact ? 70 : 90)
            .background(
                RoundedRectangle(cornerRadius: isCompact ? 14 : 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: backgroundGradient,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: isCompact ? 14 : 18, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: 1)
                    )
                    .shadow(color: shadowColor, radius: isPressed ? 4 : 8, x: 0, y: isPressed ? 2 : 4)
            )
            .scaleEffect(isPressed ? 0.94 : 1.0)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
                        isPressed = false
                    }
                }
        )
    }
    
    private var backgroundGradient: [Color] {
        if isHeavy {
            if colorScheme == .dark {
                return [
                    Color(red: 0.45, green: 0.35, blue: 0.55).opacity(0.3),
                    Color(red: 0.40, green: 0.30, blue: 0.50).opacity(0.2)
                ]
            } else {
                return [
                    Color(red: 0.95, green: 0.93, blue: 0.97),
                    Color(red: 0.92, green: 0.90, blue: 0.95)
                ]
            }
        } else {
            if colorScheme == .dark {
                return [
                    Color(red: 0.35, green: 0.55, blue: 0.75).opacity(0.3),
                    Color(red: 0.30, green: 0.50, blue: 0.70).opacity(0.2)
                ]
            } else {
                return [
                    Color(red: 0.94, green: 0.97, blue: 1.0),
                    Color(red: 0.90, green: 0.95, blue: 0.99)
                ]
            }
        }
    }
    
    private var borderColor: Color {
        if isHeavy {
            return Color(red: 0.45, green: 0.35, blue: 0.55).opacity(colorScheme == .dark ? 0.5 : 0.2)
        } else {
            return Color(red: 0.60, green: 0.80, blue: 1.0).opacity(colorScheme == .dark ? 0.5 : 0.25)
        }
    }
    
    private var shadowColor: Color {
        if isHeavy {
            return Color(red: 0.45, green: 0.35, blue: 0.55).opacity(colorScheme == .dark ? 0.3 : 0.15)
        } else {
            return Color(red: 0.60, green: 0.80, blue: 1.0).opacity(colorScheme == .dark ? 0.3 : 0.15)
        }
    }
}
