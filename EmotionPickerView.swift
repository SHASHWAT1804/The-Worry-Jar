import SwiftUI

/// Premium collapsible emotion picker — frosted sheet, refined grid, spring micro-interactions
struct EmotionPickerView: View {
    let onEmotionSelected: (MarbleType, String) -> Void
    @State private var isExpanded = false
    @State private var selectedEmotion: String? = nil
    @Environment(\.colorScheme) var colorScheme
    
    private let heavyEmotions: [(emoji: String, label: String)] = [
        ("😔", "Sad"),        ("😟", "Anxious"),
        ("😤", "Frustrated"), ("😰", "Worried"),
        ("😢", "Upset"),      ("😣", "Stressed")
    ]
    
    private let lightEmotions: [(emoji: String, label: String)] = [
        ("😊", "Happy"),   ("😌", "Calm"),
        ("🙂", "Content"), ("😄", "Joyful"),
        ("🥰", "Loved"),   ("😇", "Peaceful"),
        ("🤗", "Grateful"),("😎", "Confident")
    ]
    
    var body: some View {
        VStack(spacing: 0) {
            if isExpanded {
                expandedSheet
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                fab
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.82), value: isExpanded)
    }

    // MARK: - Expanded Sheet
    
    private var expandedSheet: some View {
        VStack(spacing: 0) {
            // Drag handle
            Button(action: { collapse() }) {
                Capsule()
                    .fill(Color.secondary.opacity(0.22))
                    .frame(width: 38, height: 5)
                    .padding(.top, 14)
                    .padding(.bottom, 12)
            }
            
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 22) {
                    // Heavy section
                    emotionSection(
                        title: "Heavy",
                        subtitle: "What weighs on you",
                        emotions: heavyEmotions,
                        type: .heavy
                    )
                    
                    // Separator
                    HStack(spacing: 12) {
                        line
                        Image(systemName: "sparkle")
                            .font(.system(size: 8, weight: .semibold))
                            .foregroundColor(.secondary.opacity(0.2))
                        line
                    }
                    .padding(.horizontal, 28)
                    
                    // Light section
                    emotionSection(
                        title: "Light",
                        subtitle: "What lifts you up",
                        emotions: lightEmotions,
                        type: .light
                    )
                }
                .padding(.bottom, 24)
            }
            .frame(maxHeight: 400)
        }
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.25 : 0.08), radius: 30, y: -8)
        )
    }
    
    private var line: some View {
        Rectangle()
            .fill(Color.secondary.opacity(0.08))
            .frame(height: 0.5)
    }
    
    private func emotionSection(
        title: String,
        subtitle: String,
        emotions: [(emoji: String, label: String)],
        type: MarbleType
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(type == .heavy ? DS.heavy : DS.light)
                Text(subtitle)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundColor(.secondary.opacity(0.55))
            }
            .padding(.horizontal, 22)
            
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4),
                spacing: 10
            ) {
                ForEach(emotions, id: \.label) { e in
                    EmotionChip(
                        emoji: e.emoji,
                        label: e.label,
                        isHeavy: type == .heavy,
                        isSelected: selectedEmotion == e.label
                    ) {
                        selectEmotion(e.label, type: type)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
    }
    
    // MARK: - FAB
    
    private var fab: some View {
        Button(action: {
            HapticManager.shared.playSelection()
            selectedEmotion = nil
            isExpanded = true
        }) {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .bold))
                Text("Add Emotion")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 26)
            .padding(.vertical, 14)
            .background(
                Capsule(style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [DS.accent, DS.accent.opacity(0.85)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: DS.accent.opacity(0.3), radius: 18, y: 8)
            )
        }
        .padding(.bottom, 18)
    }
    
    // MARK: - Actions
    
    private func selectEmotion(_ label: String, type: MarbleType) {
        HapticManager.shared.playMediumImpact()
        
        withAnimation(.spring(response: 0.25, dampingFraction: 0.55)) {
            selectedEmotion = label
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            onEmotionSelected(type, label)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { collapse() }
        }
    }
    
    private func collapse() {
        HapticManager.shared.playSelection()
        isExpanded = false
    }
}

// MARK: - Emotion Chip

struct EmotionChip: View {
    let emoji: String
    let label: String
    let isHeavy: Bool
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isPressed = false
    @Environment(\.colorScheme) var colorScheme
    
    private var accentColor: Color { isHeavy ? DS.heavy : DS.light }
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Text(emoji)
                    .font(.system(size: 28))
                    .scaleEffect(isSelected ? 1.18 : (isPressed ? 0.88 : 1.0))
                    .animation(.spring(response: 0.22, dampingFraction: 0.5), value: isSelected)
                    .animation(.spring(response: 0.15, dampingFraction: 0.55), value: isPressed)
                
                Text(label)
                    .font(.system(size: 10, weight: isSelected ? .semibold : .medium, design: .rounded))
                    .foregroundColor(.primary.opacity(isSelected ? 0.85 : 0.55))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 74)
            .background(chipBackground)
            .scaleEffect(isPressed ? 0.92 : 1.0)
            .animation(.spring(response: 0.16, dampingFraction: 0.6), value: isPressed)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
    
    private var chipBackground: some View {
        RoundedRectangle(cornerRadius: DS.buttonRadius, style: .continuous)
            .fill(isSelected ? selectedFill : normalFill)
            .overlay(
                RoundedRectangle(cornerRadius: DS.buttonRadius, style: .continuous)
                    .strokeBorder(
                        isSelected
                            ? accentColor.opacity(colorScheme == .dark ? 0.55 : 0.35)
                            : accentColor.opacity(colorScheme == .dark ? 0.15 : 0.06),
                        lineWidth: isSelected ? 1.5 : 0.5
                    )
            )
            .shadow(
                color: isSelected ? accentColor.opacity(0.22) : .clear,
                radius: isSelected ? 10 : 0,
                y: isSelected ? 3 : 0
            )
    }
    
    private var normalFill: Color {
        isHeavy
            ? (colorScheme == .dark ? DS.heavy.opacity(0.1) : Color(red: 0.96, green: 0.94, blue: 0.98))
            : (colorScheme == .dark ? DS.accent.opacity(0.08) : Color(red: 0.95, green: 0.97, blue: 1.0))
    }
    
    private var selectedFill: Color {
        isHeavy
            ? (colorScheme == .dark ? DS.heavy.opacity(0.25) : DS.heavy.opacity(0.1))
            : (colorScheme == .dark ? DS.light.opacity(0.22) : DS.light.opacity(0.1))
    }
}
