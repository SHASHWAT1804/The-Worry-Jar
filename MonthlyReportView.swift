import SwiftUI

/// Premium monthly report with real-time updates and smooth animations
struct MonthlyReportView: View {
    @EnvironmentObject var moodStore: MoodStore
    @State private var showExport = false
    @State private var exportText = ""
    
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 28) {
                // Header
                VStack(spacing: 10) {
                    Text(currentMonthName)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                    
                    Text("Monthly Overview")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 28)
                
                // Calendar Heatmap
                VStack(alignment: .leading, spacing: 16) {
                    Text("Daily Activity")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 20)
                    
                    CalendarHeatmap(entries: moodStore.monthlyStats.entries)
                        .padding(.horizontal, 20)
                }
                
                // Statistics Card
                VStack(spacing: 24) {
                    HStack(spacing: 36) {
                        StatColumn(
                            value: "\(moodStore.monthlyStats.total)",
                            label: "Total",
                            color: .blue
                        )
                        
                        StatColumn(
                            value: "\(String(format: "%.0f", moodStore.monthlyStats.heavyPercentage * 100))%",
                            label: "Heavy",
                            color: Color(red: 0.5, green: 0.3, blue: 0.6)
                        )
                        
                        StatColumn(
                            value: "\(String(format: "%.0f", (1.0 - moodStore.monthlyStats.heavyPercentage) * 100))%",
                            label: "Light",
                            color: Color(red: 0.4, green: 0.8, blue: 0.95)
                        )
                    }
                    
                    if let mostFrequent = moodStore.monthlyStats.mostFrequent {
                        VStack(spacing: 10) {
                            Text("Most Frequent")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                            
                            Text(mostFrequent)
                                .font(.system(size: 18, weight: .semibold, design: .rounded))
                                .foregroundColor(.primary)
                        }
                        .padding(.top, 8)
                    }
                }
                .padding(28)
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(Color(UIColor.secondarySystemBackground).opacity(0.6))
                        
                        RoundedRectangle(cornerRadius: 24)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.4),
                                        Color.white.opacity(0.1)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    .shadow(color: .black.opacity(0.06), radius: 20, y: 10)
                )
                .padding(.horizontal, 20)
                
                // Simple Bar Chart
                if moodStore.monthlyStats.total > 0 {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Emotion Balance")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .padding(.horizontal, 20)
                        
                        EmotionBarChart(
                            heavyCount: moodStore.monthlyStats.heavy,
                            lightCount: moodStore.monthlyStats.light
                        )
                        .padding(.horizontal, 20)
                    }
                }
                
                // Export Button
                Button(action: {
                    exportText = moodStore.exportMonthSummary()
                    showExport = true
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Export My Month")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.blue,
                                        Color(red: 0.5, green: 0.3, blue: 0.6)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: .blue.opacity(0.3), radius: 15, y: 8)
                    )
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
            }
            .padding(.bottom, 40)
        }
        .background(
            Color(UIColor.systemBackground)
                .ignoresSafeArea()
        )
        .sheet(isPresented: $showExport) {
            ExportSheet(text: exportText)
        }
    }
    
    private var currentMonthName: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: Date())
    }
}

/// Premium calendar heatmap with smooth colors
struct CalendarHeatmap: View {
    let entries: [EmotionEntry]
    @Environment(\.colorScheme) var colorScheme
    
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(spacing: 12) {
            // Day labels
            HStack(spacing: 6) {
                ForEach(["S", "M", "T", "W", "T", "F", "S"], id: \.self) { day in
                    Text(day)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            
            // Calendar grid
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(daysInMonth, id: \.self) { date in
                    if let date = date {
                        DayCell(date: date, intensity: intensityForDate(date))
                    } else {
                        Color.clear
                            .aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
        .padding(20)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(UIColor.secondarySystemBackground).opacity(0.5))
                
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(0.2))
            }
        )
    }
    
    private var daysInMonth: [Date?] {
        let now = Date()
        guard let range = calendar.range(of: .day, in: .month, for: now),
              let firstDay = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) else {
            return []
        }
        
        let firstWeekday = calendar.component(.weekday, from: firstDay)
        var days: [Date?] = Array(repeating: nil, count: firstWeekday - 1)
        
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDay) {
                days.append(date)
            }
        }
        
        return days
    }
    
    private func intensityForDate(_ date: Date) -> Double {
        let dayEntries = entries.filter { calendar.isDate($0.date, inSameDayAs: date) }
        guard !dayEntries.isEmpty else { return 0 }
        
        let heavyRatio = MoodStore.shared.heavyPercentage(for: dayEntries)
        return heavyRatio
    }
}

/// Premium day cell with gradient fills
struct DayCell: View {
    let date: Date
    let intensity: Double
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(spacing: 2) {
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(intensity > 0 ? .white : .primary.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(cellGradient)
        )
    }
    
    private var cellGradient: LinearGradient {
        if intensity == 0 {
            if colorScheme == .dark {
                return LinearGradient(
                    colors: [
                        Color(UIColor.tertiarySystemBackground).opacity(0.6),
                        Color(UIColor.tertiarySystemBackground).opacity(0.4)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                return LinearGradient(
                    colors: [
                        Color(UIColor.tertiarySystemBackground).opacity(0.5),
                        Color(UIColor.tertiarySystemBackground).opacity(0.3)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        } else if intensity > 0.6 {
            return LinearGradient(
                colors: [
                    Color(red: 0.5, green: 0.3, blue: 0.6).opacity(colorScheme == .dark ? 0.9 : 1.0),
                    Color(red: 0.45, green: 0.25, blue: 0.55).opacity(colorScheme == .dark ? 0.8 : 1.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else if intensity > 0.3 {
            return LinearGradient(
                colors: [
                    Color.blue.opacity(colorScheme == .dark ? 0.8 : 0.7),
                    Color.blue.opacity(colorScheme == .dark ? 0.7 : 0.6)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [
                    Color(red: 0.4, green: 0.8, blue: 0.95).opacity(colorScheme == .dark ? 0.8 : 1.0),
                    Color(red: 0.5, green: 0.85, blue: 1.0).opacity(colorScheme == .dark ? 0.7 : 1.0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

/// Premium bar chart with smooth gradients
struct EmotionBarChart: View {
    let heavyCount: Int
    let lightCount: Int
    
    private var maxCount: Int {
        max(heavyCount, lightCount, 1)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            HStack(alignment: .bottom, spacing: 50) {
                // Heavy bar
                VStack(spacing: 12) {
                    Text("\(heavyCount)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.3, blue: 0.6))
                        .contentTransition(.numericText())
                    
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.5, green: 0.3, blue: 0.6),
                                    Color(red: 0.45, green: 0.25, blue: 0.55)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 90, height: CGFloat(heavyCount) / CGFloat(maxCount) * 160)
                    
                    Text("Heavy")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                }
                
                // Light bar
                VStack(spacing: 12) {
                    Text("\(lightCount)")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(Color(red: 0.4, green: 0.8, blue: 0.95))
                        .contentTransition(.numericText())
                    
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.4, green: 0.8, blue: 0.95),
                                    Color(red: 0.5, green: 0.85, blue: 1.0)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 90, height: CGFloat(lightCount) / CGFloat(maxCount) * 160)
                    
                    Text("Light")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(28)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(UIColor.secondarySystemBackground).opacity(0.5))
                
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white.opacity(0.2))
            }
        )
    }
}

/// Stat column for monthly stats
struct StatColumn: View {
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 10) {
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
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.secondary)
        }
    }
}

/// Premium export sheet with glassmorphism
struct ExportSheet: View {
    let text: String
    @Environment(\.dismiss) var dismiss
    @State private var copied = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                ScrollView {
                    Text(text)
                        .font(.system(size: 16, weight: .regular, design: .rounded))
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color(UIColor.secondarySystemBackground).opacity(0.6))
                                
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color.white.opacity(0.2))
                            }
                        )
                        .padding(20)
                }
                
                Button(action: {
                    UIPasteboard.general.string = text
                    HapticManager.shared.playSelection()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        copied = true
                    }
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        withAnimation {
                            copied = false
                        }
                    }
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 16, weight: .semibold))
                        Text(copied ? "Copied!" : "Copy to Clipboard")
                            .font(.system(size: 17, weight: .semibold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(copied ? Color.green : Color.blue)
                    )
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .navigationTitle("Export Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                }
            }
        }
    }
}
