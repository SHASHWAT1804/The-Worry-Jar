import SwiftUI

// MARK: - Monthly Report

struct MonthlyReportView: View {
    @EnvironmentObject var moodStore: MoodStore
    @Environment(\.colorScheme) var colorScheme
    @State private var selectedMonth = Date()
    @State private var stats = MonthStats()
    @State private var animateCharts = false
    
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    MonthNavigationView(selectedMonth: $selectedMonth)
                        .padding(.top, 8)
                        .onChange(of: selectedMonth) { _ in
                            withAnimation(.easeInOut(duration: 0.25)) { reloadStats() }
                        }
                    
                    if stats.total > 0 {
                        overviewCard
                            .transition(.scale(scale: 0.95).combined(with: .opacity))
                        
                        balanceCard
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        
                        heatmapCard
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        
                        topEmotionsCard
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        emptyMonth
                            .transition(.opacity)
                    }
                }
                .padding(.horizontal, DS.spacing)
                .padding(.bottom, 36)
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: stats.total)
            }
            .background(Color(UIColor.systemBackground).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Monthly")
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundColor(.primary.opacity(0.8))
                }
            }
            .onAppear { reloadStats() }
        }
    }

    // MARK: - Overview Card
    
    private var overviewCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 0) {
                statBlock("\(stats.total)", "Total", DS.accent)
                dividerLine
                statBlock("\(stats.heavy)", "Heavy", DS.heavy)
                dividerLine
                statBlock("\(stats.light)", "Light", DS.light)
            }
            
            if let freq = stats.mostFrequent {
                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(DS.accent.opacity(0.6))
                    Text("Most frequent: \(freq)")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.primary.opacity(0.6))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(DS.accent.opacity(colorScheme == .dark ? 0.1 : 0.06)))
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
    
    private func statBlock(_ value: String, _ label: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var dividerLine: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.06))
            .frame(width: 1, height: 36)
    }
    
    // MARK: - Balance Card (Horizontal Bar)
    
    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Balance")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(.primary.opacity(0.7))
            
            GeometryReader { geo in
                let heavyW = animateCharts ? geo.size.width * CGFloat(stats.heavyPercentage) : 0
                let lightW = animateCharts ? geo.size.width * (1.0 - CGFloat(stats.heavyPercentage)) : 0
                
                HStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(DS.heavy)
                        .frame(width: max(heavyW, 4))
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(DS.light)
                        .frame(width: max(lightW, 4))
                }
                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: animateCharts)
            }
            .frame(height: 14)
            
            HStack {
                HStack(spacing: 5) {
                    Circle().fill(DS.heavy).frame(width: 7, height: 7)
                    Text("\(Int(stats.heavyPercentage * 100))% Heavy")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                Spacer()
                HStack(spacing: 5) {
                    Circle().fill(DS.light).frame(width: 7, height: 7)
                    Text("\(Int((1.0 - stats.heavyPercentage) * 100))% Light")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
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
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { animateCharts = true }
        }
    }

    // MARK: - Heatmap Card
    
    private var heatmapCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Daily Activity")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(.primary.opacity(0.7))
            
            CalendarHeatmap(entries: stats.entries, referenceDate: selectedMonth)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .fill(DS.cardBackground(colorScheme))
                .shadow(color: DS.cardShadow, radius: DS.cardShadowRadius, y: 6)
        )
    }
    
    // MARK: - Top Emotions Card
    
    private var topEmotionsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Top Emotions")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(.primary.opacity(0.7))
            
            let grouped = Dictionary(grouping: stats.entries, by: { $0.emotionName })
            let sorted = grouped.sorted { $0.value.count > $1.value.count }
            let top = Array(sorted.prefix(5))
            
            ForEach(top, id: \.key) { name, items in
                EmotionRow(
                    name: name,
                    count: items.count,
                    total: stats.total,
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
    
    // MARK: - Empty Month
    
    private var emptyMonth: some View {
        VStack(spacing: 14) {
            Image(systemName: "calendar")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(
                    LinearGradient(
                        colors: [DS.accent.opacity(0.5), DS.light.opacity(0.5)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
            Text("No entries this month")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.primary.opacity(0.6))
        }
        .padding(.vertical, 60)
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Data
    
    private func reloadStats() {
        stats = moodStore.statsForMonth(selectedMonth)
        animateCharts = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { animateCharts = true }
    }
}

// MARK: - Month Navigation

struct MonthNavigationView: View {
    @Binding var selectedMonth: Date
    @Environment(\.colorScheme) var colorScheme
    
    private var isCurrentMonth: Bool {
        Calendar.current.isDate(selectedMonth, equalTo: Date(), toGranularity: .month)
    }
    
    private var monthLabel: String {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"
        return f.string(from: selectedMonth)
    }
    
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
                Text(monthLabel)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                if isCurrentMonth {
                    Text("Current Month")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .contentTransition(.numericText())
            
            Button { shift(1) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isCurrentMonth ? .secondary.opacity(0.4) : DS.accent)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(
                        isCurrentMonth
                            ? Color.secondary.opacity(0.06)
                            : DS.accent.opacity(colorScheme == .dark ? 0.15 : 0.08)
                    ))
            }
            .disabled(isCurrentMonth)
        }
        .padding(.horizontal, 4)
    }
    
    private func shift(_ months: Int) {
        HapticManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.2)) {
            if let d = Calendar.current.date(byAdding: .month, value: months, to: selectedMonth) {
                // Don't go past current month
                if d <= Date() || months < 0 {
                    selectedMonth = d
                }
            }
        }
    }
}

// MARK: - Calendar Heatmap

struct CalendarHeatmap: View {
    let entries: [EmotionEntry]
    var referenceDate: Date = Date()
    @Environment(\.colorScheme) var colorScheme
    
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 7)
    private let cal = Calendar.current
    
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 5) {
                ForEach(["S","M","T","W","T","F","S"], id: \.self) { d in
                    Text(d)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary.opacity(0.7))
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: columns, spacing: 5) {
                ForEach(days, id: \.self) { date in
                    if let date = date {
                        DayCell(date: date, intensity: intensity(for: date), isToday: cal.isDateInToday(date))
                    } else {
                        Color.clear.aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
    }
    
    private var days: [Date?] {
        guard let range = cal.range(of: .day, in: .month, for: referenceDate),
              let first = cal.date(from: cal.dateComponents([.year, .month], from: referenceDate)) else { return [] }
        var d: [Date?] = Array(repeating: nil, count: cal.component(.weekday, from: first) - 1)
        for day in range {
            if let date = cal.date(byAdding: .day, value: day - 1, to: first) { d.append(date) }
        }
        return d
    }
    
    private func intensity(for date: Date) -> Double {
        let de = entries.filter { cal.isDate($0.date, inSameDayAs: date) }
        guard !de.isEmpty else { return 0 }
        return MoodStore.shared.heavyPercentage(for: de)
    }
}

// MARK: - Day Cell

struct DayCell: View {
    let date: Date
    let intensity: Double
    var isToday: Bool = false
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        Text("\(Calendar.current.component(.day, from: date))")
            .font(.system(size: 11, weight: isToday ? .bold : .semibold, design: .rounded))
            .foregroundColor(intensity > 0 ? .white : (isToday ? DS.accent : .primary.opacity(0.55)))
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(cellColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(isToday ? DS.accent : .clear, lineWidth: 1.5)
            )
    }
    
    private var cellColor: Color {
        if intensity == 0 {
            return Color(UIColor.tertiarySystemBackground).opacity(colorScheme == .dark ? 0.5 : 0.45)
        } else if intensity > 0.6 {
            return DS.heavy.opacity(colorScheme == .dark ? 0.8 : 0.85)
        } else if intensity > 0.3 {
            return DS.accent.opacity(colorScheme == .dark ? 0.65 : 0.6)
        } else {
            return DS.light.opacity(colorScheme == .dark ? 0.7 : 0.8)
        }
    }
}

// MARK: - Stat Column (kept for compatibility)

struct StatColumn: View {
    let value: String; let label: String; let color: Color
    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .contentTransition(.numericText())
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
    }
}
