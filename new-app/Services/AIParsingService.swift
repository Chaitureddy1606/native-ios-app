import Foundation
import NaturalLanguage
import CoreLocation

@MainActor
class AIParsingService: ObservableObject {
    @Published var currentSuggestions: [AISuggestion] = []
    @Published var isProcessing = false
    
    private let tagger = NLTagger(tagSchemes: [.lexicalClass, .nameType, .sentimentScore])
    
    // MARK: - Main Parsing Function
    
    func parseInput(_ input: String) async -> [AISuggestion] {
        isProcessing = true
        defer { isProcessing = false }
        
        var suggestions: [AISuggestion] = []
        let lowercasedInput = input.lowercased()
        
        // Parse different components
        suggestions.append(contentsOf: await parseDateTime(from: input))
        suggestions.append(contentsOf: await parseLocation(from: input))
        suggestions.append(contentsOf: await parseCategory(from: input))
        suggestions.append(contentsOf: await parsePriority(from: input))
        suggestions.append(contentsOf: await parseRecurrence(from: input))
        
        // Determine if it's a task or reminder
        let typeConfidence = determineType(from: lowercasedInput)
        if typeConfidence.confidence > 0.6 {
            suggestions.append(typeConfidence)
        }
        
        currentSuggestions = suggestions
        return suggestions
    }
    
    // MARK: - Date and Time Parsing
    
    private func parseDateTime(from input: String) async -> [AISuggestion] {
        var suggestions: [AISuggestion] = []
        let lowercased = input.lowercased()
        
        // Common date patterns
        let datePatterns: [(pattern: String, days: Int)] = [
            ("today", 0),
            ("tomorrow", 1),
            ("next week", 7),
            ("monday", daysUntilWeekday(2)),
            ("tuesday", daysUntilWeekday(3)),
            ("wednesday", daysUntilWeekday(4)),
            ("thursday", daysUntilWeekday(5)),
            ("friday", daysUntilWeekday(6)),
            ("saturday", daysUntilWeekday(7)),
            ("sunday", daysUntilWeekday(1)),
            ("this weekend", daysUntilWeekday(7))
        ]
        
        for (pattern, daysToAdd) in datePatterns {
            if lowercased.contains(pattern) {
                let targetDate = Calendar.current.date(byAdding: .day, value: daysToAdd, to: Date()) ?? Date()
                let suggestion = AISuggestion(
                    type: .dueDate,
                    text: "Due \(formatDateForDisplay(targetDate))",
                    confidence: 0.9,
                    metadata: ["date": ISO8601DateFormatter().string(from: targetDate)]
                )
                suggestions.append(suggestion)
                break
            }
        }
        
        // Time patterns
        let timePatterns: [String] = [
            "morning", "afternoon", "evening", "night",
            "9am", "10am", "11am", "12pm", "1pm", "2pm", "3pm", "4pm", "5pm", "6pm", "7pm", "8pm", "9pm"
        ]
        
        for timePattern in timePatterns {
            if lowercased.contains(timePattern) {
                let timeString = extractTime(from: timePattern)
                if !timeString.isEmpty {
                    let suggestion = AISuggestion(
                        type: .time,
                        text: "At \(timeString)",
                        confidence: 0.8,
                        metadata: ["time": timeString]
                    )
                    suggestions.append(suggestion)
                    break
                }
            }
        }
        
        return suggestions
    }
    
    // MARK: - Location Parsing
    
    private func parseLocation(from input: String) async -> [AISuggestion] {
        var suggestions: [AISuggestion] = []
        let lowercased = input.lowercased()
        
        // Common location patterns
        let locationPatterns: [(pattern: String, name: String, lat: Double, lon: Double)] = [
            ("at home", "Home", 37.7749, -122.4194), // Sample coordinates
            ("at work", "Work", 37.7849, -122.4094),
            ("at office", "Office", 37.7849, -122.4094),
            ("grocery store", "Grocery Store", 37.7649, -122.4294),
            ("gym", "Gym", 37.7549, -122.4394),
            ("doctor", "Doctor's Office", 37.7449, -122.4494),
            ("dentist", "Dentist", 37.7349, -122.4594),
            ("bank", "Bank", 37.7249, -122.4694),
            ("pharmacy", "Pharmacy", 37.7149, -122.4794)
        ]
        
        for (pattern, name, lat, lon) in locationPatterns {
            if lowercased.contains(pattern) {
                let suggestion = AISuggestion(
                    type: .location,
                    text: "At \(name)",
                    confidence: 0.8,
                    metadata: [
                        "name": name,
                        "latitude": String(lat),
                        "longitude": String(lon)
                    ]
                )
                suggestions.append(suggestion)
                break
            }
        }
        
        return suggestions
    }
    
    // MARK: - Category Parsing
    
    private func parseCategory(from input: String) async -> [AISuggestion] {
        var suggestions: [AISuggestion] = []
        let lowercased = input.lowercased()
        
        let categoryMappings: [(keywords: [String], category: Category)] = [
            (["work", "office", "meeting", "project", "deadline", "boss", "colleague"], 
             Category(name: "Work", iconName: "briefcase.fill", color: "blue")),
            (["buy", "shop", "grocery", "store", "purchase", "pick up"],
             Category(name: "Shopping", iconName: "cart.fill", color: "orange")),
            (["doctor", "dentist", "hospital", "medicine", "health", "appointment", "exercise", "gym"],
             Category(name: "Health", iconName: "heart.fill", color: "red")),
            (["bill", "pay", "bank", "money", "finance", "budget", "expense"],
             Category(name: "Finance", iconName: "creditcard.fill", color: "purple")),
            (["personal", "family", "friend", "home", "house"],
             Category(name: "Personal", iconName: "person.fill", color: "green"))
        ]
        
        for (keywords, category) in categoryMappings {
            for keyword in keywords {
                if lowercased.contains(keyword) {
                    let suggestion = AISuggestion(
                        type: .category,
                        text: category.name,
                        confidence: 0.7,
                        metadata: [
                            "name": category.name,
                            "icon": category.iconName,
                            "color": category.color
                        ]
                    )
                    suggestions.append(suggestion)
                    return suggestions // Return first match
                }
            }
        }
        
        return suggestions
    }
    
    // MARK: - Priority Parsing
    
    private func parsePriority(from input: String) async -> [AISuggestion] {
        var suggestions: [AISuggestion] = []
        let lowercased = input.lowercased()
        
        let priorityKeywords: [(keywords: [String], priority: PriorityLevel)] = [
            (["urgent", "asap", "important", "critical", "high priority", "emergency"], .high),
            (["medium", "normal", "regular"], .medium),
            (["low", "sometime", "eventually", "when possible"], .low)
        ]
        
        for (keywords, priority) in priorityKeywords {
            for keyword in keywords {
                if lowercased.contains(keyword) {
                    let suggestion = AISuggestion(
                        type: .priority,
                        text: "\(priority.displayName) Priority",
                        confidence: 0.8,
                        metadata: ["level": priority.rawValue]
                    )
                    suggestions.append(suggestion)
                    return suggestions
                }
            }
        }
        
        return suggestions
    }
    
    // MARK: - Recurrence Parsing
    
    private func parseRecurrence(from input: String) async -> [AISuggestion] {
        var suggestions: [AISuggestion] = []
        let lowercased = input.lowercased()
        
        let recurrencePatterns: [(pattern: String, recurrence: RecurrencePattern)] = [
            ("every day", .daily),
            ("daily", .daily),
            ("every week", .weekly),
            ("weekly", .weekly),
            ("every month", .monthly),
            ("monthly", .monthly),
            ("every year", .yearly),
            ("yearly", .yearly),
            ("annually", .yearly)
        ]
        
        for (pattern, recurrence) in recurrencePatterns {
            if lowercased.contains(pattern) {
                let suggestion = AISuggestion(
                    type: .recurrence,
                    text: recurrence.displayName,
                    confidence: 0.9,
                    metadata: [
                        "pattern": recurrence.rawValue,
                        "interval": "1"
                    ]
                )
                suggestions.append(suggestion)
                break
            }
        }
        
        return suggestions
    }
    
    // MARK: - Type Determination
    
    private func determineType(from input: String) -> AISuggestion {
        let taskKeywords = ["complete", "finish", "do", "work on", "submit", "send", "call", "email", "write"]
        let reminderKeywords = ["remind", "remember", "don't forget", "pickup", "buy", "get", "appointment"]
        
        var taskScore = 0
        var reminderScore = 0
        
        for keyword in taskKeywords {
            if input.contains(keyword) {
                taskScore += 1
            }
        }
        
        for keyword in reminderKeywords {
            if input.contains(keyword) {
                reminderScore += 1
            }
        }
        
        if taskScore > reminderScore {
            return AISuggestion(
                type: .category,
                text: "Task",
                confidence: 0.7,
                metadata: ["type": "task"]
            )
        } else if reminderScore > taskScore {
            return AISuggestion(
                type: .category,
                text: "Reminder",
                confidence: 0.7,
                metadata: ["type": "reminder"]
            )
        } else {
            return AISuggestion(
                type: .category,
                text: "Task",
                confidence: 0.5,
                metadata: ["type": "task"]
            )
        }
    }
    
    // MARK: - Helper Functions
    
    private func daysUntilWeekday(_ targetWeekday: Int) -> Int {
        let calendar = Calendar.current
        let today = calendar.component(.weekday, from: Date())
        
        if targetWeekday >= today {
            return targetWeekday - today
        } else {
            return 7 - today + targetWeekday
        }
    }
    
    private func extractTime(from timePattern: String) -> String {
        switch timePattern {
        case "morning": return "9:00 AM"
        case "afternoon": return "2:00 PM"
        case "evening": return "6:00 PM"
        case "night": return "8:00 PM"
        default:
            if timePattern.contains("am") || timePattern.contains("pm") {
                return timePattern.uppercased()
            }
            return ""
        }
    }
    
    private func formatDateForDisplay(_ date: Date) -> String {
        let formatter = DateFormatter()
        
        if Calendar.current.isDateInToday(date) {
            return "today"
        } else if Calendar.current.isDateInTomorrow(date) {
            return "tomorrow"
        } else if Calendar.current.isDate(date, equalTo: Date(), toGranularity: .weekOfYear) {
            formatter.dateFormat = "EEEE"
            return formatter.string(from: date)
        } else {
            formatter.dateStyle = .medium
            return formatter.string(from: date)
        }
    }
    
    // MARK: - Voice Input Processing
    
    func processVoiceInput(_ audioData: Data) async -> String {
        // In a real implementation, this would use Speech Recognition
        // For now, return a placeholder
        return "Sample voice input processed"
    }
    
    // MARK: - Smart Suggestions
    
    func generateSmartSuggestions(basedOn userHistory: [TaskReminder]) -> [AISuggestion] {
        var suggestions: [AISuggestion] = []
        
        // Analyze user patterns
        let frequentCategories = analyzeFrequentCategories(from: userHistory)
        let commonTimes = analyzeCommonTimes(from: userHistory)
        // let preferredPriorities = analyzePreferredPriorities(from: userHistory)
        
        // Generate suggestions based on patterns
        if let topCategory = frequentCategories.first {
            suggestions.append(AISuggestion(
                type: .category,
                text: topCategory.name,
                confidence: 0.6,
                metadata: [
                    "name": topCategory.name,
                    "icon": topCategory.iconName,
                    "color": topCategory.color
                ]
            ))
        }
        
        if let commonTime = commonTimes.first {
            suggestions.append(AISuggestion(
                type: .time,
                text: "At \(commonTime)",
                confidence: 0.5,
                metadata: ["time": commonTime]
            ))
        }
        
        return suggestions
    }
    
    private func analyzeFrequentCategories(from history: [TaskReminder]) -> [Category] {
        let categoryCounts = Dictionary(grouping: history.compactMap { $0.category }) { $0.name }
        return categoryCounts.sorted { $0.value.count > $1.value.count }.compactMap { $0.value.first }
    }
    
    private func analyzeCommonTimes(from history: [TaskReminder]) -> [String] {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        
        let times = history.compactMap { $0.dueDate }.map { formatter.string(from: $0) }
        let timeCounts = Dictionary(grouping: times) { $0 }
        return timeCounts.sorted { $0.value.count > $1.value.count }.map { $0.key }
    }
    
    private func analyzePreferredPriorities(from history: [TaskReminder]) -> [PriorityLevel] {
        let priorityCounts = Dictionary(grouping: history.map { $0.priority }) { $0 }
        return priorityCounts.sorted { $0.value.count > $1.value.count }.map { $0.key }
    }
} 