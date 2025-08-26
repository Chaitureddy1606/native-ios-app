import Foundation
import CoreLocation
import UserNotifications

// MARK: - Task/Reminder Type
enum TaskReminderType: String, CaseIterable, Codable {
    case task = "task"
    case reminder = "reminder"
    
    var displayName: String {
        switch self {
        case .task: return "Task"
        case .reminder: return "Reminder"
        }
    }
    
    var iconName: String {
        switch self {
        case .task: return "checkmark.circle"
        case .reminder: return "bell"
        }
    }
    
    var color: String {
        switch self {
        case .task: return "blue"
        case .reminder: return "orange"
        }
    }
}

// MARK: - Priority Level
enum PriorityLevel: String, CaseIterable, Codable {
    case low = "low"
    case medium = "medium"
    case high = "high"
    
    var displayName: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }
    
    var iconName: String {
        switch self {
        case .low: return "arrow.down"
        case .medium: return "minus"
        case .high: return "arrow.up"
        }
    }
    
    var color: String {
        switch self {
        case .low: return "green"
        case .medium: return "yellow"
        case .high: return "red"
        }
    }
}

// MARK: - Recurrence Pattern
enum RecurrencePattern: String, CaseIterable, Codable {
    case none = "none"
    case daily = "daily"
    case weekly = "weekly"
    case monthly = "monthly"
    case yearly = "yearly"
    case custom = "custom"
    
    var displayName: String {
        switch self {
        case .none: return "Never"
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .yearly: return "Yearly"
        case .custom: return "Custom"
        }
    }
}

// MARK: - Category
struct Category: Identifiable, Codable, Hashable {
    let id = UUID()
    var name: String
    var iconName: String
    var color: String
    var isSystemCategory: Bool = false
    
    static let defaultCategories = [
        Category(name: "Work", iconName: "briefcase.fill", color: "blue", isSystemCategory: true),
        Category(name: "Personal", iconName: "person.fill", color: "green", isSystemCategory: true),
        Category(name: "Shopping", iconName: "cart.fill", color: "orange", isSystemCategory: true),
        Category(name: "Health", iconName: "heart.fill", color: "red", isSystemCategory: true),
        Category(name: "Finance", iconName: "creditcard.fill", color: "purple", isSystemCategory: true)
    ]
}

// MARK: - Location Reminder
struct LocationReminder: Codable, Hashable {
    var coordinate: CLLocationCoordinate2D
    var radius: Double = 100.0 // meters
    var locationName: String
    var triggerOnEntry: Bool = true
    var triggerOnExit: Bool = false
    
    enum CodingKeys: String, CodingKey {
        case latitude, longitude, radius, locationName, triggerOnEntry, triggerOnExit
    }
    
    init(coordinate: CLLocationCoordinate2D, radius: Double = 100.0, locationName: String, triggerOnEntry: Bool = true, triggerOnExit: Bool = false) {
        self.coordinate = coordinate
        self.radius = radius
        self.locationName = locationName
        self.triggerOnEntry = triggerOnEntry
        self.triggerOnExit = triggerOnExit
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let latitude = try container.decode(Double.self, forKey: .latitude)
        let longitude = try container.decode(Double.self, forKey: .longitude)
        self.coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        self.radius = try container.decode(Double.self, forKey: .radius)
        self.locationName = try container.decode(String.self, forKey: .locationName)
        self.triggerOnEntry = try container.decode(Bool.self, forKey: .triggerOnEntry)
        self.triggerOnExit = try container.decode(Bool.self, forKey: .triggerOnExit)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(coordinate.latitude, forKey: .latitude)
        try container.encode(coordinate.longitude, forKey: .longitude)
        try container.encode(radius, forKey: .radius)
        try container.encode(locationName, forKey: .locationName)
        try container.encode(triggerOnEntry, forKey: .triggerOnEntry)
        try container.encode(triggerOnExit, forKey: .triggerOnExit)
    }
}

// MARK: - Attachment
struct TaskAttachment: Identifiable, Codable, Hashable {
    let id = UUID()
    var name: String
    var type: AttachmentType
    var data: Data?
    var url: URL?
    
    enum AttachmentType: String, CaseIterable, Codable {
        case photo = "photo"
        case document = "document"
        case audio = "audio"
        case link = "link"
        
        var iconName: String {
            switch self {
            case .photo: return "photo"
            case .document: return "doc"
            case .audio: return "mic"
            case .link: return "link"
            }
        }
    }
}

// MARK: - AI Suggestion
struct AISuggestion: Identifiable, Codable, Hashable {
    let id = UUID()
    var type: SuggestionType
    var text: String
    var confidence: Double
    var metadata: [String: String] = [:]
    
    enum SuggestionType: String, CaseIterable, Codable {
        case dueDate = "dueDate"
        case time = "time"
        case location = "location"
        case category = "category"
        case priority = "priority"
        case recurrence = "recurrence"
        case notes = "notes"
        
        var displayName: String {
            switch self {
            case .dueDate: return "Due Date"
            case .time: return "Time"
            case .location: return "Location"
            case .category: return "Category"
            case .priority: return "Priority"
            case .recurrence: return "Repeat"
            case .notes: return "Notes"
            }
        }
        
        var iconName: String {
            switch self {
            case .dueDate: return "calendar"
            case .time: return "clock"
            case .location: return "location"
            case .category: return "folder"
            case .priority: return "exclamationmark"
            case .recurrence: return "repeat"
            case .notes: return "note.text"
            }
        }
    }
}

// MARK: - Main Task/Reminder Model
struct TaskReminder: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var notes: String = ""
    var type: TaskReminderType
    var isCompleted: Bool = false
    var priority: PriorityLevel = .medium
    var category: Category?
    
    // Date and Time
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var dueDate: Date?
    var completedAt: Date?
    
    // Recurrence
    var recurrencePattern: RecurrencePattern = .none
    var recurrenceInterval: Int = 1
    var recurrenceEndDate: Date?
    
    // Location-based reminders
    var locationReminder: LocationReminder?
    
    // Attachments
    var attachments: [TaskAttachment] = []
    
    // AI-powered features
    var aiSuggestions: [AISuggestion] = []
    var originalInput: String = "" // Store original voice/text input
    
    // Custom initializer
    init(id: UUID = UUID(), title: String, notes: String = "", type: TaskReminderType, isCompleted: Bool = false, priority: PriorityLevel = .medium, category: Category? = nil, createdAt: Date = Date(), updatedAt: Date = Date(), dueDate: Date? = nil, completedAt: Date? = nil, recurrencePattern: RecurrencePattern = .none, locationReminder: LocationReminder? = nil) {
        self.id = id
        self.title = title
        self.notes = notes
        self.type = type
        self.isCompleted = isCompleted
        self.priority = priority
        self.category = category
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.dueDate = dueDate
        self.completedAt = completedAt
        self.recurrencePattern = recurrencePattern
        self.locationReminder = locationReminder
    }
    
    // Notification
    var notificationId: String?
    
    // Computed properties
    var isOverdue: Bool {
        guard let dueDate = dueDate, !isCompleted else { return false }
        return dueDate < Date()
    }
    
    var isDueToday: Bool {
        guard let dueDate = dueDate else { return false }
        return Calendar.current.isDateInToday(dueDate)
    }
    
    var isDueTomorrow: Bool {
        guard let dueDate = dueDate else { return false }
        return Calendar.current.isDateInTomorrow(dueDate)
    }
    
    var timeUntilDue: String? {
        guard let dueDate = dueDate, !isCompleted else { return nil }
        
        let now = Date()
        let interval = dueDate.timeIntervalSince(now)
        
        if interval < 0 {
            return "Overdue"
        } else if interval < 3600 { // Less than 1 hour
            let minutes = Int(interval / 60)
            return "\(minutes)m"
        } else if interval < 86400 { // Less than 1 day
            let hours = Int(interval / 3600)
            return "\(hours)h"
        } else {
            let days = Int(interval / 86400)
            return "\(days)d"
        }
    }
    
    // Mutating functions
    mutating func markCompleted() {
        isCompleted = true
        completedAt = Date()
        updatedAt = Date()
    }
    
    mutating func markIncomplete() {
        isCompleted = false
        completedAt = nil
        updatedAt = Date()
    }
    
    mutating func snooze(by timeInterval: TimeInterval) {
        guard let currentDueDate = dueDate else { return }
        dueDate = currentDueDate.addingTimeInterval(timeInterval)
        updatedAt = Date()
    }
    
    mutating func addAISuggestion(_ suggestion: AISuggestion) {
        // Remove existing suggestion of same type
        aiSuggestions.removeAll { $0.type == suggestion.type }
        aiSuggestions.append(suggestion)
    }
    
    mutating func applyAISuggestion(_ suggestion: AISuggestion) {
        switch suggestion.type {
        case .dueDate:
            if let dateString = suggestion.metadata["date"],
               let date = ISO8601DateFormatter().date(from: dateString) {
                dueDate = date
            }
        case .time:
            if let timeString = suggestion.metadata["time"],
               let dueDate = dueDate {
                // Combine existing date with new time
                let formatter = DateFormatter()
                formatter.timeStyle = .short
                if let time = formatter.date(from: timeString) {
                    let calendar = Calendar.current
                    let dateComponents = calendar.dateComponents([.year, .month, .day], from: dueDate)
                    let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
                    var newComponents = dateComponents
                    newComponents.hour = timeComponents.hour
                    newComponents.minute = timeComponents.minute
                    self.dueDate = calendar.date(from: newComponents)
                }
            }
        case .location:
            if let locationName = suggestion.metadata["name"],
               let latString = suggestion.metadata["latitude"],
               let lonString = suggestion.metadata["longitude"],
               let lat = Double(latString),
               let lon = Double(lonString) {
                locationReminder = LocationReminder(
                    coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon),
                    locationName: locationName
                )
            }
        case .category:
            if let categoryName = suggestion.metadata["name"],
               let iconName = suggestion.metadata["icon"],
               let color = suggestion.metadata["color"] {
                category = Category(name: categoryName, iconName: iconName, color: color)
            }
        case .priority:
            if let priorityString = suggestion.metadata["level"],
               let priorityLevel = PriorityLevel(rawValue: priorityString) {
                priority = priorityLevel
            }
        case .recurrence:
            if let patternString = suggestion.metadata["pattern"],
               let pattern = RecurrencePattern(rawValue: patternString) {
                recurrencePattern = pattern
                if let intervalString = suggestion.metadata["interval"],
                   let interval = Int(intervalString) {
                    recurrenceInterval = interval
                }
            }
        case .notes:
            notes = suggestion.text
        }
        
        // Remove the applied suggestion
        aiSuggestions.removeAll { $0.id == suggestion.id }
        updatedAt = Date()
    }
}

// MARK: - Behavioral Insights
struct BehavioralInsight: Identifiable, Codable {
    let id = UUID()
    var type: InsightType
    var title: String
    var description: String
    var value: Double
    var trend: TrendDirection
    var actionSuggestion: String?
    var generatedAt: Date = Date()
    
    enum InsightType: String, CaseIterable, Codable {
        case completionRate = "completionRate"
        case productivity = "productivity"
        case streak = "streak"
        case timeOfDay = "timeOfDay"
        case category = "category"
        case procrastination = "procrastination"
        
        var iconName: String {
            switch self {
            case .completionRate: return "chart.pie"
            case .productivity: return "gauge"
            case .streak: return "flame"
            case .timeOfDay: return "clock"
            case .category: return "folder"
            case .procrastination: return "clock.arrow.circlepath"
            }
        }
        
        var color: String {
            switch self {
            case .completionRate: return "blue"
            case .productivity: return "green"
            case .streak: return "orange"
            case .timeOfDay: return "purple"
            case .category: return "indigo"
            case .procrastination: return "red"
            }
        }
    }
    
    enum TrendDirection: String, CaseIterable, Codable {
        case up = "up"
        case down = "down"
        case stable = "stable"
        
        var iconName: String {
            switch self {
            case .up: return "arrow.up.right"
            case .down: return "arrow.down.right"
            case .stable: return "arrow.right"
            }
        }
        
        var color: String {
            switch self {
            case .up: return "green"
            case .down: return "red"
            case .stable: return "gray"
            }
        }
    }
} 

// MARK: - CLLocationCoordinate2D Codable Extension
extension CLLocationCoordinate2D: Codable {
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(latitude, forKey: .latitude)
        try container.encode(longitude, forKey: .longitude)
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let latitude = try container.decode(Double.self, forKey: .latitude)
        let longitude = try container.decode(Double.self, forKey: .longitude)
        self.init(latitude: latitude, longitude: longitude)
    }
    
    private enum CodingKeys: String, CodingKey {
        case latitude, longitude
    }
}

extension CLLocationCoordinate2D: @retroactive Hashable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(latitude)
        hasher.combine(longitude)
    }
    
    public static func == (lhs: CLLocationCoordinate2D, rhs: CLLocationCoordinate2D) -> Bool {
        return lhs.latitude == rhs.latitude && lhs.longitude == rhs.longitude
    }
} 