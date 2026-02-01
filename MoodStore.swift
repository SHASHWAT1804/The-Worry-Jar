import Foundation
import Combine

/// Single source of truth for all mood data with real-time updates
class MoodStore: ObservableObject {
    @MainActor static let shared = MoodStore()
    
    @Published var entries: [EmotionEntry] = []
    @Published var todayStats: DayStats = DayStats()
    @Published var monthlyStats: MonthStats = MonthStats()
    
    private let defaults = UserDefaults.standard
    private let entriesKey = "emotionEntries"
    private let lastResetDateKey = "lastResetDate"
    
    private init() {
        loadEntries()
        checkDailyReset()
        updateStats()
    }
    
    // MARK: - Entry Management
    
    func addEntry(isHeavy: Bool, emotionName: String) {
        let entry = EmotionEntry(isHeavy: isHeavy, emotionName: emotionName)
        entries.append(entry)
        persistEntries()
        updateStats()
    }
    
    func clearJarVisually() {
        // Remove today's entries when jar is emptied
        let calendar = Calendar.current
        entries.removeAll { entry in
            calendar.isDateInToday(entry.date)
        }
        persistEntries()
        updateStats()
    }
    
    func deleteAllEntries() {
        entries = []
        defaults.removeObject(forKey: entriesKey)
        updateStats()
    }
    
    private func loadEntries() {
        guard let data = defaults.data(forKey: entriesKey),
              let loadedEntries = try? JSONDecoder().decode([EmotionEntry].self, from: data) else {
            entries = []
            return
        }
        entries = loadedEntries
    }
    
    private func persistEntries() {
        if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: entriesKey)
        }
    }
    
    // MARK: - Stats Computation
    
    private func updateStats() {
        // Today's stats
        let todayEntries = getTodayEntries()
        todayStats = DayStats(
            total: todayEntries.count,
            heavy: todayEntries.filter { $0.isHeavy }.count,
            light: todayEntries.filter { !$0.isHeavy }.count,
            entries: todayEntries
        )
        
        // Monthly stats
        let monthEntries = getCurrentMonthEntries()
        monthlyStats = MonthStats(
            total: monthEntries.count,
            heavy: monthEntries.filter { $0.isHeavy }.count,
            light: monthEntries.filter { !$0.isHeavy }.count,
            entries: monthEntries,
            mostFrequent: mostFrequentEmotion(in: monthEntries)
        )
    }
    // MARK: - Daily Reset
    
    private func checkDailyReset() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        if let lastReset = defaults.object(forKey: lastResetDateKey) as? Date {
            let lastResetDay = calendar.startOfDay(for: lastReset)
            if today > lastResetDay {
                defaults.set(today, forKey: lastResetDateKey)
            }
        } else {
            defaults.set(today, forKey: lastResetDateKey)
        }
    }
    
    func shouldResetJarVisually() -> Bool {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        guard let lastReset = defaults.object(forKey: lastResetDateKey) as? Date else {
            return false
        }
        
        let lastResetDay = calendar.startOfDay(for: lastReset)
        return today > lastResetDay
    }
    
    // MARK: - Data Queries
    
    func getTodayEntries() -> [EmotionEntry] {
        let calendar = Calendar.current
        return entries.filter { calendar.isDateInToday($0.date) }
    }
    
    func getCurrentMonthEntries() -> [EmotionEntry] {
        let calendar = Calendar.current
        let now = Date()
        return entries.filter { calendar.isDate($0.date, equalTo: now, toGranularity: .month) }
    }
    
    func entriesForDate(_ date: Date) -> [EmotionEntry] {
        let calendar = Calendar.current
        return entries.filter { entry in
            calendar.isDate(entry.date, inSameDayAs: date)
        }
    }
    
    func heavyPercentage(for entries: [EmotionEntry]) -> Double {
        guard !entries.isEmpty else { return 0 }
        let heavyCount = entries.filter { $0.isHeavy }.count
        return Double(heavyCount) / Double(entries.count)
    }
    
    private func mostFrequentEmotion(in entries: [EmotionEntry]) -> String? {
        guard !entries.isEmpty else { return nil }
        
        var counts: [String: Int] = [:]
        for entry in entries {
            counts[entry.emotionName, default: 0] += 1
        }
        
        return counts.max(by: { $0.value < $1.value })?.key
    }
    
    // MARK: - Export
    
    func exportMonthSummary() -> String {
        let entries = getCurrentMonthEntries()
        let calendar = Calendar.current
        let dateFormatter = DateFormatter()
        
        let now = Date()
        let monthName = dateFormatter.monthSymbols[calendar.component(.month, from: now) - 1]
        let year = calendar.component(.year, from: now)
        
        let totalCount = entries.count
        let heavyCount = entries.filter { $0.isHeavy }.count
        let lightCount = entries.filter { !$0.isHeavy }.count
        let heavyPercent = heavyPercentage(for: entries) * 100
        
        var summary = """
        🫙 My Worry Jar - \(monthName) \(year)
        
        Total Emotions: \(totalCount)
        Heavy Moments: \(heavyCount) (\(String(format: "%.0f", heavyPercent))%)
        Light Moments: \(lightCount) (\(String(format: "%.0f", 100 - heavyPercent))%)
        
        """
        
        if let mostFrequent = mostFrequentEmotion(in: entries) {
            summary += "Most Frequent: \(mostFrequent)\n\n"
        }
        
        summary += "Remember: Every emotion is valid. 💙"
        
        return summary
    }
}

// MARK: - Stats Models

struct DayStats {
    var total: Int = 0
    var heavy: Int = 0
    var light: Int = 0
    var entries: [EmotionEntry] = []
    
    var heavyPercentage: Double {
        guard total > 0 else { return 0 }
        return Double(heavy) / Double(total)
    }
    
    var message: String {
        if total == 0 {
            return "Start your day by checking in"
        } else if heavy > light {
            return "Today felt heavy. Be gentle with yourself."
        } else if light > heavy {
            return "You had more light moments today."
        } else {
            return "A balanced day of emotions."
        }
    }
}

struct MonthStats {
    var total: Int = 0
    var heavy: Int = 0
    var light: Int = 0
    var entries: [EmotionEntry] = []
    var mostFrequent: String?
    
    var heavyPercentage: Double {
        guard total > 0 else { return 0 }
        return Double(heavy) / Double(total)
    }
}

/// Individual emotion entry record
struct EmotionEntry: Codable, Identifiable {
    let id: UUID
    let date: Date
    let isHeavy: Bool
    let emotionName: String
    
    init(id: UUID = UUID(), date: Date = Date(), isHeavy: Bool, emotionName: String) {
        self.id = id
        self.date = date
        self.isHeavy = isHeavy
        self.emotionName = emotionName
    }
}
