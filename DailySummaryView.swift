import SwiftUI

// MARK: - Daily Summary

struct DailySummaryView: View {
    @EnvironmentObject var moodStore: MoodStore
    @Environment(\.colorScheme) var colorScheme
    @State private var selectedDate = Date()
    @State private var entries: [EmotionEntry] = []
    @State private var appeared = false
    @State private var ringProgress: CGFloat = 0
    
    private var heavyCount: Int { entries.filter { $0.isHeavy }.count }
    private var lightCount: Int { entries.filter { !$0.isHeavy }.count }
    private var heavyPct: Double { entries.isEmpty ? 0 : Double(heavyCount) / Double(entries.count) }
    
    private var balanceMessage: String {
        if entries.isEmpty { return "No check-ins yet" }
        if heavyCount == 0 { return "All light — a bright day ☀️" }
        if lightCount == 0 { return "Heavy day — be gentle with yourself 💜" }
        if heavyPct > 0.6 { return "Leaning heavy — that's okay 💙" }
        if heavyPct < 0.4 { return "Mostly light — nice balance 🌿" }
        return "A balanced mix today ⚖️"
    }
    
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    DateNavigationView(selectedDate: $selectedDate)
                        .padding(.top, 8)
                        .onChange(of: selectedDate) { _ in
                            withAnimation(.easeInOut(duration: 0.25)) { loadEntries() }
                        }
                    
                    if !entries.isEmpty {
                        heroCard
                            .transition(.scale(scale: 0.95).combined(with: .opacity))
                        
                        insightPill
                            .transition(.move(edge: .top).combined(with: .opacity))
                        
                        frequencyCard
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        
                        timelineCard
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        EmptyDayView(date: selectedDate)
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, DS.spacing)
                .padding(.bottom, 32)
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: entries.count)
            }
            .background(Color(UIColor.systemBackground).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Today")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary.opacity(0.8))
                }
            }
            .onAppear {
                loadEntries()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { appeared = true }
            }
        }
    }

    // MARK: - Hero Card (Ring + Stats)
    
    private var heroCard: some View {
        VStack(spacing: 16) {
            ZStack {
                // Background track
                Circle()
                    .stroke(Color.primary.opacity(0.06), lineWidth: 10)
                    .frame(width: 110, height: 110)
                
                // Heavy arc (purple)
                Circle()
                    .trim(from: 0, to: ringProgress * heavyPct)
                    .stroke(DS.heavy, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .frame(width: 110, height: 110)
                    .rotationEffect(.degrees(-90))
                
                // Light arc (teal)
                Circle()
                    .trim(from: heavyPct, to: ringProgress)
                    .stroke(DS.light, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .frame(width: 110, height: 110)
                    .rotationEffect(.degrees(-90))
                
                // Center count
                VStack(spacing: 2) {
                    Text("\(entries.count)")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text("check-ins")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
            }
            .onAppear {
                withAnimation(.easeOut(duration: 0.8).delay(0.15)) { ringProgress = 1.0 }
            }
            .onChange(of: entries.count) { _ in
                ringProgress = 0
                withAnimation(.easeOut(duration: 0.6)) { ringProgress = 1.0 }
            }
            
            // Stat pills row
            HStack(spacing: 12) {
                statPill(value: heavyCount, label: "Heavy", color: DS.heavy)
                statPill(value: lightCount, label: "Light", color: DS.light)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .fill(DS.cardBackground(colorScheme))
                .shadow(color: DS.cardShadow, radius: DS.cardShadowRadius, y: 6)
        )
    }
    
    private func statPill(value: Int, label: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text("\(value)")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(color.opacity(colorScheme == .dark ? 0.12 : 0.08))
        )
    }

    // MARK: - Insight Pill
    
    private var insightPill: some View {
        HStack(spacing: 8) {
            Image(systemName: heavyPct > 0.5 ? "cloud.fill" : "sun.max.fill")
                .font(.system(size: 13))
                .foregroundStyle(heavyPct > 0.5 ? DS.heavy : DS.light)
            Text(balanceMessage)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.primary.opacity(0.7))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(
            Capsule()
                .fill(DS.cardBackground(colorScheme))
                .shadow(color: DS.cardShadow, radius: 6, y: 3)
        )
    }
    
    // MARK: - Frequency Card
    
    private var frequencyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Emotions")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(.primary.opacity(0.7))
            
            let grouped = Dictionary(grouping: entries, by: { $0.emotionName })
            let sorted = grouped.sorted { $0.value.count > $1.value.count }
            
            ForEach(sorted, id: \.key) { name, items in
                EmotionRow(
                    name: name,
                    count: items.count,
                    total: entries.count,
                    isHeavy: items.first?.isHeavy ?? true,
                    colorScheme: colorScheme
                )
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .fill(DS.cardBackground(colorScheme))
                .shadow(color: DS.cardShadow, radius: DS.cardShadowRadius, y: 6)
        )
    }
    
    // MARK: - Timeline Card
    
    private var timelineCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Timeline")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(.primary.opacity(0.7))
            
            ForEach(entries.sorted(by: { $0.date > $1.date })) { entry in
                HStack(spacing: 12) {
                    Circle()
                        .fill(entry.isHeavy ? DS.heavy : DS.light)
                        .frame(width: 8, height: 8)
                    
                    Text(entry.emotionName)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                    
                    Spacer()
                    
                    Text(entry.date, style: .time)
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
                
                if entry.id != entries.sorted(by: { $0.date > $1.date }).last?.id {
                    Divider().opacity(0.3)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .fill(DS.cardBackground(colorScheme))
                .shadow(color: DS.cardShadow, radius: DS.cardShadowRadius, y: 6)
        )
    }
    
    // MARK: - Data Loading
    
    private func loadEntries() {
        entries = moodStore.entriesForDate(selectedDate)
        ringProgress = 0
        withAnimation(.easeOut(duration: 0.6).delay(0.1)) { ringProgress = 1.0 }
    }
}

// MARK: - Date Navigation

struct DateNavigationView: View {
    @Binding var selectedDate: Date
    @Environment(\.colorScheme) var colorScheme
    
    private var isToday: Bool { Calendar.current.isDateInToday(selectedDate) }
    
    var body: some View {
        HStack(spacing: 16) {
            Button { shift(-1) } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DS.accent)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(DS.accent.opacity(colorScheme == .dark ? 0.15 : 0.08)))
            }
            
            VStack(spacing: 2) {
                Text(isToday ? "Today" : selectedDate.formatted(.dateTime.weekday(.wide)))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Text(selectedDate.formatted(.dateTime.month(.abbreviated).day().year()))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity)
            .contentTransition(.numericText())
            
            Button { shift(1) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isToday ? .secondary.opacity(0.4) : DS.accent)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(
                        isToday
                            ? Color.secondary.opacity(0.06)
                            : DS.accent.opacity(colorScheme == .dark ? 0.15 : 0.08)
                    ))
            }
            .disabled(isToday)
        }
        .padding(.horizontal, 4)
    }
    
    private func shift(_ days: Int) {
        HapticManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.2)) {
            if let d = Calendar.current.date(byAdding: .day, value: days, to: selectedDate) {
                selectedDate = min(d, Date())
            }
        }
    }
}

// MARK: - Emotion Row

struct EmotionRow: View {
    let name: String
    let count: Int
    let total: Int
    let isHeavy: Bool
    let colorScheme: ColorScheme
    
    private var pct: CGFloat { total > 0 ? CGFloat(count) / CGFloat(total) : 0 }
    private var color: Color { isHeavy ? DS.heavy : DS.light }
    
    var body: some View {
        HStack(spacing: 10) {
            Text(name)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .frame(width: 90, alignment: .leading)
                .lineLimit(1)
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.04))
                        .frame(height: 8)
                    Capsule()
                        .fill(color)
                        .frame(width: max(geo.size.width * pct, 8), height: 8)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: pct)
                }
            }
            .frame(height: 8)
            
            Text("\(count)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(color)
                .frame(width: 24, alignment: .trailing)
                .contentTransition(.numericText())
        }
    }
}

// MARK: - Empty Day

struct EmptyDayView: View {
    let date: Date
    @Environment(\.colorScheme) var colorScheme
    
    private var isToday: Bool { Calendar.current.isDateInToday(date) }
    
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: isToday ? "drop" : "moon.zzz")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(
                    LinearGradient(
                        colors: [DS.accent.opacity(0.5), DS.light.opacity(0.5)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
            
            Text(isToday ? "No check-ins yet" : "Nothing recorded")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.primary.opacity(0.6))
            
            Text(isToday ? "Drop a marble in the jar to start" : "")
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 60)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Stat Item (reusable)

struct StatItem: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
