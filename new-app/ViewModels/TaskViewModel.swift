import Foundation
import SwiftUI
import UserNotifications

// MARK: - Task View Model (MVVM Pattern)
@MainActor
class TaskViewModel: ObservableObject {
    // Published properties for UI binding
    @Published var tasks: [TaskReminder] = []
    @Published var lists: [TaskList] = TaskList.defaultLists
    @Published var selectedList: TaskList?
    @Published var searchText: String = ""
    @Published var showingAddTask: Bool = false
    @Published var editingTask: TaskReminder?
    
    // Filter states
    @Published var showCompletedTasks: Bool = true
    @Published var selectedPriority: PriorityLevel?
    @Published var selectedTags: Set<String> = []
    
    init() {
        loadSampleData()
        requestNotificationPermission()
    }
    
    // MARK: - Task Management
    
    func addTask(_ task: TaskReminder) {
        var newTask = task
        newTask.createdAt = Date()
        newTask.updatedAt = Date()
        tasks.append(newTask)
        
        // Schedule notification if task has date/time
        scheduleNotificationIfNeeded(for: newTask)
    }
    
    func updateTask(_ task: TaskReminder) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            var updatedTask = task
            updatedTask.updatedAt = Date()
            tasks[index] = updatedTask
            
            // Update notification
            scheduleNotificationIfNeeded(for: updatedTask)
        }
    }
    
    func deleteTask(_ task: TaskReminder) {
        tasks.removeAll { $0.id == task.id }
        
        // Remove any scheduled notifications
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [task.id.uuidString])
    }
    
    func deleteTasks(at offsets: IndexSet) {
        let tasksToDelete = offsets.map { filteredTasks[$0] }
        for task in tasksToDelete {
            deleteTask(task)
        }
    }
    
    func toggleTaskCompletion(_ task: TaskReminder) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].isCompleted.toggle()
            tasks[index].updatedAt = Date()
            
            if tasks[index].isCompleted {
                tasks[index].completedAt = Date()
            } else {
                tasks[index].completedAt = nil
            }
        }
    }
    
    func toggleTaskFlag(_ task: TaskReminder) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].isFlagged.toggle()
            tasks[index].updatedAt = Date()
        }
    }
    
    func updateTaskPriority(_ task: TaskReminder, priority: PriorityLevel) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].priority = priority
            tasks[index].updatedAt = Date()
        }
    }
    
    func moveTaskToList(_ task: TaskReminder, list: TaskList) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].list = list
            tasks[index].updatedAt = Date()
        }
    }
    
    // MARK: - Filtering and Grouping
    
    var filteredTasks: [TaskReminder] {
        var filtered = tasks
        
        // Filter by selected list
        if let selectedList = selectedList {
            filtered = filtered.filter { $0.list.id == selectedList.id }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            filtered = filtered.filter { task in
                task.title.localizedCaseInsensitiveContains(searchText) ||
                task.notes.localizedCaseInsensitiveContains(searchText) ||
                task.tags.contains { $0.localizedCaseInsensitiveContains(searchText) }
            }
        }
        
        // Filter by completion status
        if !showCompletedTasks {
            filtered = filtered.filter { !$0.isCompleted }
        }
        
        // Filter by priority
        if let selectedPriority = selectedPriority {
            filtered = filtered.filter { $0.priority == selectedPriority }
        }
        
        // Filter by tags
        if !selectedTags.isEmpty {
            filtered = filtered.filter { task in
                !Set(task.tags).isDisjoint(with: selectedTags)
            }
        }
        
        return filtered.sorted { task1, task2 in
            // Sort by completion status first (incomplete first)
            if task1.isCompleted != task2.isCompleted {
                return !task1.isCompleted
            }
            
            // Then by priority (high to low)
            if task1.priority != task2.priority {
                return task1.priority.exclamationCount > task2.priority.exclamationCount
            }
            
            // Then by due date (nearest first)
            if let date1 = task1.dueDate, let date2 = task2.dueDate {
                return date1 < date2
            } else if task1.dueDate != nil {
                return true
            } else if task2.dueDate != nil {
                return false
            }
            
            // Finally by creation date (newest first)
            return task1.createdAt > task2.createdAt
        }
    }
    
    var groupedTasks: [String: [TaskReminder]] {
        let calendar = Calendar.current
        let today = Date()
        
        var groups: [String: [TaskReminder]] = [:]
        
        for task in filteredTasks {
            var groupKey: String
            
            if task.isCompleted {
                groupKey = "Completed"
            } else if let dueDate = task.dueDate {
                if calendar.isDateInToday(dueDate) {
                    groupKey = "Today"
                } else if calendar.isDateInTomorrow(dueDate) {
                    groupKey = "Tomorrow"
                } else if dueDate < today {
                    groupKey = "Overdue"
                } else {
                    let formatter = DateFormatter()
                    formatter.dateStyle = .medium
                    groupKey = formatter.string(from: dueDate)
                }
            } else {
                groupKey = "No Due Date"
            }
            
            if groups[groupKey] == nil {
                groups[groupKey] = []
            }
            groups[groupKey]?.append(task)
        }
        
        return groups
    }
    
    var allTags: [String] {
        let allTaskTags = tasks.flatMap { $0.tags }
        return Array(Set(allTaskTags)).sorted()
    }
    
    // MARK: - Statistics
    
    var totalTasks: Int {
        tasks.count
    }
    
    var completedTasks: Int {
        tasks.filter { $0.isCompleted }.count
    }
    
    var pendingTasks: Int {
        tasks.filter { !$0.isCompleted }.count
    }
    
    var flaggedTasks: Int {
        tasks.filter { $0.isFlagged }.count
    }
    
    var overdueTasksCount: Int {
        let today = Date()
        return tasks.filter { task in
            !task.isCompleted &&
            task.dueDate != nil &&
            task.dueDate! < today
        }.count
    }
    
    var todayTasksCount: Int {
        let calendar = Calendar.current
        return tasks.filter { task in
            !task.isCompleted &&
            task.dueDate != nil &&
            calendar.isDateInToday(task.dueDate!)
        }.count
    }
    
    // MARK: - Notifications
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error = error {
                print("Notification permission error: \(error)")
            }
        }
    }
    
    private func scheduleNotificationIfNeeded(for task: TaskReminder) {
        // Remove existing notification
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [task.id.uuidString])
        
        // Only schedule if task has date/time and is not completed
        guard !task.isCompleted,
              let dueDate = task.dueDate else { return }
        
        let content = UNMutableNotificationContent()
        content.title = "Reminder"
        content.body = task.title
        content.sound = .default
        
        // Use due time if available, otherwise use due date at 9 AM
        let notificationDate: Date
        if let dueTime = task.dueTime {
            let calendar = Calendar.current
            let dateComponents = calendar.dateComponents([.year, .month, .day], from: dueDate)
            let timeComponents = calendar.dateComponents([.hour, .minute], from: dueTime)
            
            var combinedComponents = DateComponents()
            combinedComponents.year = dateComponents.year
            combinedComponents.month = dateComponents.month
            combinedComponents.day = dateComponents.day
            combinedComponents.hour = timeComponents.hour
            combinedComponents.minute = timeComponents.minute
            
            notificationDate = calendar.date(from: combinedComponents) ?? dueDate
        } else {
            let calendar = Calendar.current
            notificationDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: dueDate) ?? dueDate
        }
        
        // Only schedule future notifications
        guard notificationDate > Date() else { return }
        
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: notificationDate),
            repeats: false
        )
        
        let request = UNNotificationRequest(
            identifier: task.id.uuidString,
            content: content,
            trigger: trigger
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error)")
            }
        }
    }
    
    // MARK: - Sample Data
    
    private func loadSampleData() {
        let sampleTasks = [
            TaskReminder(
                title: "Review quarterly reports",
                notes: "Check sales figures and prepare summary",
                priority: .high,
                list: TaskList.defaultLists[1], // Work
                hasDate: true,
                dueDate: Date(),
                isFlagged: true,
                tags: ["Work", "Important"]
            ),
            TaskReminder(
                title: "Buy groceries",
                notes: "Milk, bread, eggs, and fruits",
                priority: .medium,
                list: TaskList.defaultLists[3], // Shopping
                hasDate: true,
                dueDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()),
                tags: ["Shopping", "Personal"]
            ),
            TaskReminder(
                title: "Call dentist for appointment",
                priority: .low,
                list: TaskList.defaultLists[2], // Personal
                hasDate: false,
                tags: ["Health", "Personal"]
            ),
            TaskReminder(
                title: "Finish project proposal",
                notes: "Include budget and timeline",
                isCompleted: true,
                priority: .high,
                list: TaskList.defaultLists[1], // Work
                completedAt: Calendar.current.date(byAdding: .day, value: -1, to: Date()),
                tags: ["Work", "Important"]
            )
        ]
        
        tasks = sampleTasks
    }
}