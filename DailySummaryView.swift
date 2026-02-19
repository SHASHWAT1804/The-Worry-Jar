import SwiftUI

/// Enhanced daily summary with day navigation
struct DailySummaryView: View {
    @EnvironmentObject var moodStore: MoodStore
    @State private var selectedDate = Date()
    @State private var entries: [EmotionEntry] = []
    
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Date navigation
                    DateNavigationView(selectedDate: $selectedDate)
                        .padding(.top, 20)
                        .onChange(of: selectedDate) { _ in
                            loadEntriesForDate()
                        }
                
                // Stats Card
                VStack(spacing: 20) {
                    HStack(spacing: 40) {
                        StatItem(
                            value: "\(entries.count)",
                            label: "Total",
                            color: .blue
                        )
                        
                        StatItem(
                            value: "\(heavyCount)",
                            label: "Heavy",
                            color: Color(red: 0.5, green: 0.3, blue: 0.6)
                        )
                        
                        StatItem(
                            value: "\(lightCount)",
                            label: "Light",
                            color: Color(red: 0.4, green: 0.8, blue: 0.95)
                        )
                    }
                    
                    // Balance indicator
                    if !entries.isEmpty {
                        VStack(spacing: 12) {
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(red: 0.5, green: 0.3, blue: 0.6).opacity(0.15))
                                    
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 0.4, green: 0.8, blue: 0.95),
                                                    Color(red: 0.5, green: 0.85, blue: 1.0)
                                                ],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .frame(width: geometry.size.width * CGFloat(1.0 - heavyPercentage))
                                }
                            }
                            .frame(height: 12)
                            
                            Text(balanceMessage)
                                .font(.system(size: 15, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 8)
                        }
                    }
                }
                .padding(24)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color(UIColor.secondarySystemBackground).opacity(0.6))
                        
                        RoundedRectangle(cornerRadius: 20)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.3),
                                        Color.white.opacity(0.05)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    .shadow(color: .black.opacity(0.05), radius: 15, y: 8)
                )
                .padding(.horizontal, 20)
                
                // Emotions List
                if !entries.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Your Emotions")
                            .font(.system(size: 19, weight: .semibold, design: .rounded))
                            .padding(.horizontal, 20)
                        
                        VStack(spacing: 8) {
                            ForEach(entries.reversed()) { entry in
                                EmotionRow(entry: entry)
                                    .transition(.asymmetric(
                                        insertion: .scale(scale: 0.9).combined(with: .opacity),
                                        removal: .opacity
                                    ))
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                } else {
                    EmptyDayView(date: selectedDate)
                }
            }
            .padding(.bottom, 40)
        }
        .background(
            Color(UIColor.systemBackground)
                .ignoresSafeArea()
        )
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            loadEntriesForDate()
        }
        }
    }
    
    private var heavyCount: Int {
        entries.filter { $0.isHeavy }.count
    }
    
    private var lightCount: Int {
        entries.filter { !$0.isHeavy }.count
    }
    
    private var heavyPercentage: Double {
        guard !entries.isEmpty else { return 0 }
        return Double(heavyCount) / Double(entries.count)
    }
    
    private var balanceMessage: String {
        if entries.isEmpty {
            return "No emotions logged"
        } else if heavyCount > lightCount {
            return "A heavy day. Be gentle with yourself."
        } else if lightCount > heavyCount {
            return "More light moments today."
        } else {
            return "A balanced day of emotions."
        }
    }
    
    private func loadEntriesForDate() {
        entries = moodStore.entriesForDate(selectedDate)
    }
}

/// Date navigation with swipe gestures
struct DateNavigationView: View {
    @Binding var selectedDate: Date
    @State private var dragOffset: CGFloat = 0
    
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 20) {
                // Previous day
                Button(action: {
                    HapticManager.shared.playSelection()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedDate = calendar.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.blue)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(Color.blue.opacity(0.1))
                        )
                }
                
                // Current date
                VStack(spacing: 4) {
                    Text(selectedDate, style: .date)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    
                    if calendar.isDateInToday(selectedDate) {
                        Text("Today")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.blue)
                    } else if calendar.isDateInYesterday(selectedDate) {
                        Text("Yesterday")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                    } else {
                        Text(selectedDate, formatter: weekdayFormatter)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                
                // Next day (disabled if future)
                Button(action: {
                    HapticManager.shared.playSelection()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedDate = calendar.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
                    }
                }) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(canGoForward ? .blue : .gray.opacity(0.3))
                        .frame(width: 44, height: 44)
                        .background(
                            Circle()
                                .fill(canGoForward ? Color.blue.opacity(0.1) : Color.gray.opacity(0.05))
                        )
                }
                .disabled(!canGoForward)
            }
            .padding(.horizontal, 20)
            
            // Quick jump to today
            if !calendar.isDateInToday(selectedDate) {
                Button(action: {
                    HapticManager.shared.playSelection()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        selectedDate = Date()
                    }
                }) {
                    Text("Jump to Today")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.blue)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(Color.blue.opacity(0.1))
                        )
                }
            }
        }
    }
    
    private var canGoForward: Bool {
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
        return tomorrow <= Date()
    }
    
    private var weekdayFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter
    }
}

/// Empty state for days with no entries
struct EmptyDayView: View {
    let date: Date
    
    private var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: isToday ? "heart.circle.fill" : "calendar")
                .font(.system(size: 56))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.blue, Color.cyan],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            
            Text(isToday ? "No emotions logged today" : "No emotions logged")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundColor(.primary)
            
            Text(isToday ? "Drop a marble to start your journey" : "This day had no entries")
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 50)
    }
}

/// Stat display
struct StatItem: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: [color, color.opacity(0.8)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .contentTransition(.numericText())
            
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
    }
}

/// Emotion entry row
struct EmotionRow: View {
    let entry: EmotionEntry
    
    var body: some View {
        HStack(spacing: 12) {
            Text(entry.date, style: .time)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
                .frame(width: 60, alignment: .leading)
            
            Circle()
                .fill(
                    LinearGradient(
                        colors: entry.isHeavy ?
                            [Color(red: 0.5, green: 0.3, blue: 0.6), Color(red: 0.4, green: 0.25, blue: 0.5)] :
                            [Color(red: 0.4, green: 0.8, blue: 0.95), Color(red: 0.5, green: 0.85, blue: 1.0)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 9, height: 9)
            
            Text(entry.emotionName)
                .font(.system(size: 15, weight: .medium, design: .rounded))
            
            Spacer()
        }
        .padding(.vertical, 11)
        .padding(.horizontal, 16)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(UIColor.tertiarySystemBackground).opacity(0.5))
                
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.1))
            }
        )
    }
}
