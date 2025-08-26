import Foundation
import SwiftUI
import CoreLocation
import UserNotifications

@MainActor
class TaskReminderStore: ObservableObject {
    @Published var items: [TaskReminder] = []
    @Published var categories: [Category] = Category.defaultCategories
    @Published var insights: [BehavioralInsight] = []
    @Published var isLoading = false
    @Published var error: TaskReminderError?
    
    // Filtering and sorting
    @Published var showCompleted = false
    @Published var selectedCategory: Category?
    @Published var sortOption: SortOption = .dueDate
    @Published var searchText = ""
    
    private let userDefaults = UserDefaults.standard
    private let itemsKey = "TaskReminderItems"
    private let categoriesKey = "TaskReminderCategories"
    private let insightsKey = "BehavioralInsights"
    
    init() {
        loadData()
        generateSampleData()
        updateInsights()
    }
    
    // MARK: - Data Persistence
    
    private func loadData() {
        loadItems()
        loadCategories()
        loadInsights()
    }
    
    private func loadItems() {
        guard let data = userDefaults.data(forKey: itemsKey),
              let decodedItems = try? JSONDecoder().decode([TaskReminder].self, from: data) else {
            return
        }
        items = decodedItems
    }
    
    private func loadCategories() {
        guard let data = userDefaults.data(forKey: categoriesKey),
              let decodedCategories = try? JSONDecoder().decode([Category].self, from: data) else {
            return
        }
        categories = decodedCategories
    }
    
    private func loadInsights() {
        guard let data = userDefaults.data(forKey: insightsKey),
              let decodedInsights = try? JSONDecoder().decode([BehavioralInsight].self, from: data) else {
            return
        }
        insights = decodedInsights
    }
    
    private func saveItems() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        userDefaults.set(data, forKey: itemsKey)
    }
    
    private func saveCategories() {
        guard let data = try? JSONEncoder().encode(categories) else { return }
        userDefaults.set(data, forKey: categoriesKey)
    }
    
    private func saveInsights() {
        guard let data = try? JSONEncoder().encode(insights) else { return }
        userDefaults.set(data, forKey: insightsKey)
    }
    
    // MARK: - CRUD Operations
    
    func addItem(_ item: TaskReminder) {
        var newItem = item
        newItem.updatedAt = Date()
        items.append(newItem)
        saveItems()
        updateInsights()
        scheduleNotificationIfNeeded(for: newItem)
    }
    
    func updateItem(_ item: TaskReminder) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        var updatedItem = item
        updatedItem.updatedAt = Date()
        items[index] = updatedItem
        saveItems()
        updateInsights()
        scheduleNotificationIfNeeded(for: updatedItem)
    }
    
    func deleteItem(_ item: TaskReminder) {
        items.removeAll { $0.id == item.id }
        saveItems()
        updateInsights()
        cancelNotification(for: item)
    }
    
    func toggleCompletion(for item: TaskReminder) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            if items[index].isCompleted {
                items[index].markIncomplete()
            } else {
                items[index].markCompleted()
            }
        }
        
        saveItems()
        updateInsights()
        
        if items[index].isCompleted {
            cancelNotification(for: items[index])
        } else {
            scheduleNotificationIfNeeded(for: items[index])
        }
    }
    
    func snoozeItem(_ item: TaskReminder, by timeInterval: TimeInterval) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].snooze(by: timeInterval)
        saveItems()
        scheduleNotificationIfNeeded(for: items[index])
    }
    
    func addCategory(_ category: Category) {
        categories.append(category)
        saveCategories()
    }
    
    // MARK: - Computed Properties
    
    var filteredItems: [TaskReminder] {
        var filtered = items
        
        // Filter by completion status
        if !showCompleted {
            filtered = filtered.filter { !$0.isCompleted }
        }
        
        // Filter by category
        if let selectedCategory = selectedCategory {
            filtered = filtered.filter { $0.category?.id == selectedCategory.id }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            filtered = filtered.filter { item in
                item.title.localizedCaseInsensitiveContains(searchText) ||
                item.notes.localizedCaseInsensitiveContains(searchText) ||
                item.category?.name.localizedCaseInsensitiveContains(searchText) == true
            }
        }
        
        // Sort
        return filtered.sorted { sortOption.compare($0, $1) }
    }
    
    var groupedItems: [ItemGroup] {
        let filtered = filteredItems
        var groups: [ItemGroup] = []
        
        // Overdue items
        let overdue = filtered.filter { $0.isOverdue }
        if !overdue.isEmpty {
            groups.append(ItemGroup(title: "Overdue", items: overdue, color: .red))
        }
        
        // Today's items
        let today = filtered.filter { $0.isDueToday && !$0.isOverdue }
        if !today.isEmpty {
            groups.append(ItemGroup(title: "Today", items: today, color: .blue))
        }
        
        // Tomorrow's items
        let tomorrow = filtered.filter { $0.isDueTomorrow }
        if !tomorrow.isEmpty {
            groups.append(ItemGroup(title: "Tomorrow", items: tomorrow, color: .orange))
        }
        
        // Upcoming items
        let upcoming = filtered.filter { item in
            guard let dueDate = item.dueDate else { return false }
            return !item.isDueToday && !item.isDueTomorrow && !item.isOverdue && dueDate > Calendar.current.startOfDay(for: Date().addingTimeInterval(86400))
        }
        if !upcoming.isEmpty {
            groups.append(ItemGroup(title: "Upcoming", items: upcoming, color: .green))
        }
        
        // No due date
        let noDueDate = filtered.filter { $0.dueDate == nil }
        if !noDueDate.isEmpty {
            groups.append(ItemGroup(title: "No Due Date", items: noDueDate, color: .gray))
        }
        
        // Completed items (if showing completed)
        if showCompleted {
            let completed = filtered.filter { $0.isCompleted }
            if !completed.isEmpty {
                groups.append(ItemGroup(title: "Completed", items: completed, color: .secondary))
            }
        }
        
        return groups
    }
    
    var completionRate: Double {
        guard !items.isEmpty else { return 0 }
        let completed = items.filter { $0.isCompleted }.count
        return Double(completed) / Double(items.count)
    }
    
    var currentStreak: Int {
        let calendar = Calendar.current
        var streak = 0
        var currentDate = calendar.startOfDay(for: Date())
        
        while true {
            let dayItems = items.filter { item in
                guard let completedAt = item.completedAt else { return false }
                return calendar.isDate(completedAt, inSameDayAs: currentDate)
            }
            
            if dayItems.isEmpty {
                break
            }
            
            streak += 1
            currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate) ?? currentDate
        }
        
        return streak
    }
    
    // MARK: - Behavioral Insights
    
    private func updateInsights() {
        insights.removeAll()
        
        // Completion Rate Insight
        let completionInsight = BehavioralInsight(
            type: .completionRate,
            title: "Task Completion",
            description: "\(Int(completionRate * 100))% of tasks completed",
            value: completionRate,
            trend: calculateTrend(for: .completionRate),
            actionSuggestion: completionRate < 0.7 ? "Try breaking large tasks into smaller ones" : nil
        )
        insights.append(completionInsight)
        
        // Streak Insight
        let streakInsight = BehavioralInsight(
            type: .streak,
            title: "Current Streak",
            description: "\(currentStreak) day\(currentStreak == 1 ? "" : "s") of productivity",
            value: Double(currentStreak),
            trend: .up,
            actionSuggestion: currentStreak == 0 ? "Complete a task today to start your streak!" : nil
        )
        insights.append(streakInsight)
        
        // Productivity Insight
        let thisWeekCount = items.filter { item in
            guard let completedAt = item.completedAt else { return false }
            return Calendar.current.isDate(completedAt, equalTo: Date(), toGranularity: .weekOfYear)
        }.count
        
        let productivityInsight = BehavioralInsight(
            type: .productivity,
            title: "This Week",
            description: "\(thisWeekCount) tasks completed",
            value: Double(thisWeekCount),
            trend: calculateTrend(for: .productivity),
            actionSuggestion: thisWeekCount < 5 ? "Aim for at least one task per day" : nil
        )
        insights.append(productivityInsight)
        
        saveInsights()
    }
    
    private func calculateTrend(for type: BehavioralInsight.InsightType) -> BehavioralInsight.TrendDirection {
        // Simplified trend calculation - in a real app, this would compare with historical data
        switch type {
        case .completionRate:
            return completionRate > 0.8 ? .up : completionRate > 0.5 ? .stable : .down
        case .productivity:
            return .stable // Would need historical data for proper trend
        default:
            return .stable
        }
    }
    
    // MARK: - Notification Management
    
    private func scheduleNotificationIfNeeded(for item: TaskReminder) {
        guard let dueDate = item.dueDate, !item.isCompleted else { return }
        
        let content = UNMutableNotificationContent()
        content.title = item.type == .task ? "Task Due" : "Reminder"
        content.body = item.title
        content.sound = .default
        content.categoryIdentifier = "TASK_REMINDER"
        
        // Add action buttons
        let completeAction = UNNotificationAction(
            identifier: "COMPLETE_ACTION",
            title: "Mark Complete",
            options: []
        )
        
        let snoozeAction = UNNotificationAction(
            identifier: "SNOOZE_ACTION",
            title: "Snooze 1 Hour",
            options: []
        )
        
        let category = UNNotificationCategory(
            identifier: "TASK_REMINDER",
            actions: [completeAction, snoozeAction],
            intentIdentifiers: [],
            options: []
        )
        
        UNUserNotificationCenter.current().setNotificationCategories([category])
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: dueDate),
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: item.id.uuidString,
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    private func cancelNotification(for item: TaskReminder) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [item.id.uuidString])
    }
    
    // MARK: - Sample Data
    
    private func generateSampleData() {
        guard items.isEmpty else { return }
        
        let sampleItems = [
            TaskReminder(
                title: "Review project proposal",
                type: .task,
                priority: .high,
                category: categories.first { $0.name == "Work" },
                dueDate: Calendar.current.date(byAdding: .hour, value: 2, to: Date())
            ),
            TaskReminder(
                title: "Buy groceries",
                notes: "Milk, bread, eggs, apples",
                type: .reminder,
                priority: .medium,
                category: categories.first { $0.name == "Personal" },
                dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Date())
            ),
            TaskReminder(
                title: "Call dentist for appointment",
                type: .task,
                isCompleted: true,
                priority: .low,
                category: categories.first { $0.name == "Health" },
                completedAt: Calendar.current.date(byAdding: .hour, value: -2, to: Date())
            ),
            TaskReminder(
                title: "Submit expense report",
                type: .task,
                priority: .high,
                category: categories.first { $0.name == "Work" },
                dueDate: Calendar.current.date(byAdding: .day, value: -1, to: Date()) // Overdue
            ),
            TaskReminder(
                title: "Weekly team meeting",
                type: .reminder,
                priority: .medium,
                category: categories.first { $0.name == "Work" },
                dueDate: Calendar.current.date(byAdding: .day, value: 7, to: Date()),
                recurrencePattern: .weekly
            )
        ]
        
        items = sampleItems
        saveItems()
    }
}

// MARK: - Supporting Types

struct ItemGroup: Identifiable {
    let id = UUID()
    let title: String
    let items: [TaskReminder]
    let color: Color
}

enum SortOption: String, CaseIterable {
    case dueDate = "Due Date"
    case priority = "Priority"
    case created = "Created"
    case title = "Title"
    
    func compare(_ lhs: TaskReminder, _ rhs: TaskReminder) -> Bool {
        switch self {
        case .dueDate:
            if let lhsDate = lhs.dueDate, let rhsDate = rhs.dueDate {
                return lhsDate < rhsDate
            } else if lhs.dueDate != nil {
                return true
            } else if rhs.dueDate != nil {
                return false
            } else {
                return lhs.createdAt > rhs.createdAt
            }
        case .priority:
            let lhsPriority = priorityValue(lhs.priority)
            let rhsPriority = priorityValue(rhs.priority)
            if lhsPriority == rhsPriority {
                return lhs.dueDate ?? Date.distantFuture < rhs.dueDate ?? Date.distantFuture
            }
            return lhsPriority > rhsPriority
        case .created:
            return lhs.createdAt > rhs.createdAt
        case .title:
            return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
        }
    }
    
    private func priorityValue(_ priority: PriorityLevel) -> Int {
        switch priority {
        case .high: return 3
        case .medium: return 2
        case .low: return 1
        }
    }
}

enum TaskReminderError: LocalizedError {
    case failedToSave
    case failedToLoad
    case invalidData
    case notificationPermissionDenied
    
    var errorDescription: String? {
        switch self {
        case .failedToSave:
            return "Failed to save data"
        case .failedToLoad:
            return "Failed to load data"
        case .invalidData:
            return "Invalid data format"
        case .notificationPermissionDenied:
            return "Notification permission denied"
        }
    }
} 