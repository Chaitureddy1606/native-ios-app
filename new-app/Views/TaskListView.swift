import SwiftUI

// MARK: - Task List View (iOS Reminders style)
struct TaskListView: View {
    @StateObject private var viewModel = TaskViewModel()
    @State private var editingTask: TaskReminder?
    @State private var showingAddTask = false
    @State private var showingFilters = false
    
    var body: some View {
        NavigationView {
            List {
                // MARK: - Today Section (Collapsible)
                if !todayTasks.isEmpty {
                    Section {
                        ForEach(todayTasks) { task in
                            TaskRowView(task: task, viewModel: viewModel)
                        }
                        .onDelete { indexSet in
                            deleteTasks(from: todayTasks, at: indexSet)
                        }
                    } header: {
                        SectionHeaderView(title: "Today", count: todayTasks.count)
                    }
                }
                
                // MARK: - Scheduled Section (Collapsible)
                if !scheduledTasks.isEmpty {
                    Section {
                        ForEach(scheduledTasks) { task in
                            TaskRowView(task: task, viewModel: viewModel)
                        }
                        .onDelete { indexSet in
                            deleteTasks(from: scheduledTasks, at: indexSet)
                        }
                    } header: {
                        SectionHeaderView(title: "Scheduled", count: scheduledTasks.count)
                    }
                }
                
                // MARK: - All Section (Collapsible)
                if !allIncompleteTasks.isEmpty {
                    Section {
                        ForEach(allIncompleteTasks) { task in
                            TaskRowView(task: task, viewModel: viewModel)
                        }
                        .onDelete { indexSet in
                            deleteTasks(from: allIncompleteTasks, at: indexSet)
                        }
                    } header: {
                        SectionHeaderView(title: "All", count: allIncompleteTasks.count)
                    }
                }
                
                // MARK: - Completed Section (Collapsible)
                if viewModel.showCompletedTasks && !completedTasks.isEmpty {
                    Section {
                        ForEach(completedTasks) { task in
                            TaskRowView(task: task, viewModel: viewModel)
                        }
                        .onDelete { indexSet in
                            deleteTasks(from: completedTasks, at: indexSet)
                        }
                    } header: {
                        SectionHeaderView(title: "Completed", count: completedTasks.count)
                    }
                }
            }
            // Use native .insetGrouped style for iOS Reminders look
            .listStyle(.insetGrouped)
            .background(.background) // System background that adapts to Dark/Light mode
            .searchable(text: $viewModel.searchText, prompt: "Search tasks")
            .navigationTitle("Reminders")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showingFilters = true
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                    .accessibilityLabel("Filter tasks")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddTask = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add new task")
                }
            }
            .sheet(isPresented: $showingAddTask) {
                TaskDetailsView(
                    task: .constant(TaskReminder(title: "")),
                    isNewTask: true
                ) { newTask in
                    viewModel.addTask(newTask)
                }
            }
            .sheet(item: $editingTask) { task in
                TaskDetailsView(
                    task: .constant(task),
                    isNewTask: false
                ) { updatedTask in
                    viewModel.updateTask(updatedTask)
                }
            }
            .sheet(isPresented: $showingFilters) {
                FilterView(viewModel: viewModel)
            }
        }
    }
    
    // MARK: - Computed Properties for Task Grouping
    
    private var todayTasks: [TaskReminder] {
        let calendar = Calendar.current
        return viewModel.filteredTasks.filter { task in
            !task.isCompleted &&
            task.dueDate != nil &&
            calendar.isDateInToday(task.dueDate!)
        }
    }
    
    private var scheduledTasks: [TaskReminder] {
        let calendar = Calendar.current
        let today = Date()
        return viewModel.filteredTasks.filter { task in
            !task.isCompleted &&
            task.dueDate != nil &&
            !calendar.isDateInToday(task.dueDate!) &&
            task.dueDate! >= today
        }
    }
    
    private var allIncompleteTasks: [TaskReminder] {
        return viewModel.filteredTasks.filter { task in
            !task.isCompleted && task.dueDate == nil
        }
    }
    
    private var completedTasks: [TaskReminder] {
        return viewModel.filteredTasks.filter { $0.isCompleted }
    }
    
    private func deleteTasks(from taskArray: [TaskReminder], at indexSet: IndexSet) {
        for index in indexSet {
            let task = taskArray[index]
            viewModel.deleteTask(task)
        }
    }
}

// MARK: - Section Header View
struct SectionHeaderView: View {
    let title: String
    let count: Int
    @State private var isExpanded = true
    
    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
            
            Spacer()
            
            Text("\(count)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(.regularMaterial, in: Capsule())
            
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityLabel(isExpanded ? "Collapse section" : "Expand section")
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                isExpanded.toggle()
            }
        }
    }
}

// MARK: - Task Row View with Context Menu
struct TaskRowView: View {
    let task: TaskReminder
    let viewModel: TaskViewModel
    @State private var showingDeadlinePicker = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Completion toggle button with full accessibility
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    viewModel.toggleTaskCompletion(task)
                }
            } label: {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.isCompleted ? .blue : .gray)
            }
            .accessibilityLabel(task.isCompleted ? "Mark as incomplete" : "Mark as complete")
            .accessibilityHint("Double tap to toggle completion status")
            .accessibilityRemoveTraits(.isImage)
            .accessibilityAddTraits(.isButton)
            .frame(minWidth: 44, minHeight: 44) // Minimum 44pt touch target
            .buttonStyle(.plain)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    // Task title with Dynamic Type support
                    Text(task.title)
                        .font(.body) // Automatic Dynamic Type scaling
                        .strikethrough(task.isCompleted)
                        .foregroundStyle(task.isCompleted ? .secondary : .primary)
                        .accessibilityLabel("Task: \(task.title)")
                        .accessibilityValue(task.isCompleted ? "Completed" : "Incomplete")
                    
                    Spacer()
                    
                    // Priority indicators (exclamation marks)
                    if task.priority != .none {
                        HStack(spacing: 1) {
                            ForEach(0..<task.priority.exclamationCount, id: \.self) { _ in
                                Image(systemName: "exclamationmark")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        }
                    }
                    
                    // Flag indicator
                    if task.isFlagged {
                        Image(systemName: "flag.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
                
                // Due date and additional info
                HStack(spacing: 8) {
                    if let dueDate = task.dueDate {
                        HStack(spacing: 2) {
                            Image(systemName: "calendar")
                                .font(.caption2)
                            Text(formattedDate(dueDate))
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                    }
                    
                    if let dueTime = task.dueTime {
                        HStack(spacing: 2) {
                            Image(systemName: "clock")
                                .font(.caption2)
                            Text(formattedTime(dueTime))
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                    }
                    
                    if !task.tags.isEmpty {
                        HStack(spacing: 2) {
                            Image(systemName: "tag")
                                .font(.caption2)
                            Text(task.tags.prefix(2).joined(separator: ", "))
                                .font(.caption)
                        }
                        .foregroundStyle(.blue)
                    }
                    
                    Spacer()
                    
                    if task.hasLocation {
                        Image(systemName: "location")
                            .font(.caption)
                            .foregroundStyle(.blue)
                    }
                    
                    if !task.notes.isEmpty {
                        Image(systemName: "note.text")
                            .font(.caption)
                            .foregroundStyle(.gray)
                    }
                }
                
                // Notes preview (if available)
                if !task.notes.isEmpty && !task.isCompleted {
                    Text(task.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            // Edit task on tap
            // This would be handled by the parent view
        }
        // Comprehensive accessibility for the entire row
        .accessibilityElement(children: .combine)
        .accessibilityLabel(task.accessibilityDescription)
        .accessibilityHint("Double tap to edit, or use context menu for more actions")
        .accessibilityActions {
            // Quick actions accessible via VoiceOver
            Button("Toggle completion") {
                withAnimation {
                    viewModel.toggleTaskCompletion(task)
                    if task.isCompleted {
                        VoiceOverAnnouncement.taskCompleted(task)
                    } else {
                        VoiceOverAnnouncement.taskIncomplete(task)
                    }
                }
            }
            
            if !task.isFlagged {
                Button("Flag task") {
                    viewModel.toggleTaskFlag(task)
                }
            } else {
                Button("Remove flag") {
                    viewModel.toggleTaskFlag(task)
                }
            }
            
            Button("Delete task") {
                withAnimation {
                    VoiceOverAnnouncement.taskDeleted(task.title)
                    viewModel.deleteTask(task)
                }
            }
        }
        // iOS Reminders style context menu
        .contextMenu {
            // Mark as Completed/Incomplete
            Button {
                withAnimation {
                    viewModel.toggleTaskCompletion(task)
                }
            } label: {
                Label(
                    task.isCompleted ? "Mark as Incomplete" : "Mark as Completed",
                    systemImage: task.isCompleted ? "circle" : "checkmark.circle"
                )
            }
            
            // Deadline
            Button {
                showingDeadlinePicker = true
            } label: {
                Label("Deadline", systemImage: "calendar")
            }
            
            Divider()
            
            // Flag
            Button {
                viewModel.toggleTaskFlag(task)
            } label: {
                Label(
                    task.isFlagged ? "Remove Flag" : "Flag",
                    systemImage: task.isFlagged ? "flag.slash" : "flag"
                )
            }
            
            // Priority Menu
            Menu {
                ForEach(PriorityLevel.allCases, id: \.self) { priority in
                    Button {
                        viewModel.updateTaskPriority(task, priority: priority)
                    } label: {
                        HStack {
                            if priority != .none {
                                HStack(spacing: 1) {
                                    ForEach(0..<priority.exclamationCount, id: \.self) { _ in
                                        Image(systemName: "exclamationmark")
                                    }
                                }
                            }
                            Text(priority.displayName)
                            if task.priority == priority {
                                Spacer()
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                Label("Priority", systemImage: "exclamationmark")
            }
            
            // Move to List Menu
            Menu {
                ForEach(TaskList.defaultLists, id: \.self) { list in
                    Button {
                        viewModel.moveTaskToList(task, list: list)
                    } label: {
                        HStack {
                            Image(systemName: list.iconName)
                            Text(list.name)
                            if task.list.id == list.id {
                                Spacer()
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                Label("Move to List", systemImage: "folder")
            }
            
            Divider()
            
            // Delete (destructive)
            Button(role: .destructive) {
                withAnimation {
                    viewModel.deleteTask(task)
                }
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .sheet(isPresented: $showingDeadlinePicker) {
            DeadlinePickerView(task: task, viewModel: viewModel)
        }
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        let calendar = Calendar.current
        
        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInTomorrow(date) {
            return "Tomorrow"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            formatter.dateStyle = .short
            return formatter.string(from: date)
        }
    }
    
    private func formattedTime(_ time: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: time)
    }
}

// MARK: - Deadline Picker View (for Context Menu)
struct DeadlinePickerView: View {
    let task: TaskReminder
    let viewModel: TaskViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDate = Date()
    @State private var hasTime = false
    @State private var selectedTime = Date()
    
    var body: some View {
        NavigationView {
            Form {
                Section("Deadline") {
                    DatePicker("Date", selection: $selectedDate, displayedComponents: .date)
                    
                    Toggle("Time", isOn: $hasTime)
                    
                    if hasTime {
                        DatePicker("Time", selection: $selectedTime, displayedComponents: .hourAndMinute)
                    }
                }
            }
            .navigationTitle("Set Deadline")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        var updatedTask = task
                        updatedTask.hasDate = true
                        updatedTask.dueDate = selectedDate
                        updatedTask.hasTime = hasTime
                        updatedTask.dueTime = hasTime ? selectedTime : nil
                        viewModel.updateTask(updatedTask)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            selectedDate = task.dueDate ?? Date()
            hasTime = task.hasTime
            selectedTime = task.dueTime ?? Date()
        }
    }
}

// MARK: - Filter View
struct FilterView: View {
    @ObservedObject var viewModel: TaskViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                Section("Display") {
                    Toggle("Show Completed Tasks", isOn: $viewModel.showCompletedTasks)
                }
                
                Section("Priority") {
                    Picker("Priority Filter", selection: $viewModel.selectedPriority) {
                        Text("All").tag(nil as PriorityLevel?)
                        ForEach(PriorityLevel.allCases, id: \.self) { priority in
                            Text(priority.displayName).tag(priority as PriorityLevel?)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                if !viewModel.allTags.isEmpty {
                    Section("Tags") {
                        ForEach(viewModel.allTags, id: \.self) { tag in
                            HStack {
                                Text(tag)
                                Spacer()
                                if viewModel.selectedTags.contains(tag) {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.blue)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if viewModel.selectedTags.contains(tag) {
                                    viewModel.selectedTags.remove(tag)
                                } else {
                                    viewModel.selectedTags.insert(tag)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Preview
#Preview {
    TaskListView()
}