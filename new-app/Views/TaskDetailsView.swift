import SwiftUI
import MapKit

// MARK: - Task Details/Add/Edit View (iOS Reminders style)
struct TaskDetailsView: View {
    @Binding var task: TaskReminder
    @Environment(\.dismiss) private var dismiss
    let isNewTask: Bool
    let onSave: (TaskReminder) -> Void
    
    @State private var showingDatePicker = false
    @State private var showingTimePicker = false
    @State private var showingLocationPicker = false
    @State private var showingTagsPicker = false
    @State private var showingImagePicker = false
    
    // Focus state for title field
    @FocusState private var isTitleFocused: Bool
    
    init(task: Binding<TaskReminder>, isNewTask: Bool = false, onSave: @escaping (TaskReminder) -> Void) {
        self._task = task
        self.isNewTask = isNewTask
        self.onSave = onSave
    }
    
    var body: some View {
        NavigationView {
            Form {
                // MARK: - Main Content Section
                Section {
                    // Task title field - using native TextField with full accessibility
                    TextField("Title", text: $task.title, axis: .vertical)
                        .focused($isTitleFocused)
                        .accessibilityLabel("Task title")
                        .accessibilityHint("Enter the main title for your task")
                        .font(.body) // Supports Dynamic Type automatically
                    
                    // Notes field - using native TextField with axis for multiline
                    TextField("Notes", text: $task.notes, axis: .vertical)
                        .lineLimit(3...6)
                        .accessibilityLabel("Task notes")
                        .accessibilityHint("Add additional notes or details for your task")
                        .font(.body) // Supports Dynamic Type
                    
                    // URL field
                    TextField("URL", text: $task.url)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .accessibilityLabel("Task URL")
                        .accessibilityHint("Add a website link related to this task")
                        .font(.body) // Supports Dynamic Type
                }
                
                // MARK: - Options Section
                Section {
                    // Date toggle with expandable picker
                    VStack(alignment: .leading, spacing: 0) {
                        Toggle(isOn: $task.hasDate) {
                            Label("Date", systemImage: "calendar")
                                .font(.body) // Dynamic Type support
                        }
                        .accessibilityLabel("Add due date")
                        .accessibilityHint("Toggle to add a due date to this task")
                        .accessibilityValue(task.hasDate ? "Date enabled" : "Date disabled")
                        .onChange(of: task.hasDate) { _, newValue in
                            if newValue && task.dueDate == nil {
                                task.dueDate = Date()
                            }
                        }
                        
                        // Show date picker when toggled on - native SwiftUI approach
                        if task.hasDate {
                            DatePicker("Due Date", 
                                     selection: Binding(
                                        get: { task.dueDate ?? Date() },
                                        set: { task.dueDate = $0 }
                                     ),
                                     displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .accessibilityLabel("Select due date")
                        }
                    }
                    
                    // Time toggle with expandable picker
                    VStack(alignment: .leading, spacing: 0) {
                        Toggle(isOn: $task.hasTime) {
                            Label("Time", systemImage: "clock")
                                .accessibilityLabel("Add time")
                        }
                        .onChange(of: task.hasTime) { _, newValue in
                            if newValue && task.dueTime == nil {
                                task.dueTime = Date()
                            }
                        }
                        
                        // Show time picker when toggled on
                        if task.hasTime {
                            DatePicker("Due Time",
                                     selection: Binding(
                                        get: { task.dueTime ?? Date() },
                                        set: { task.dueTime = $0 }
                                     ),
                                     displayedComponents: .hourAndMinute)
                                .datePickerStyle(.compact)
                                .accessibilityLabel("Select due time")
                        }
                    }
                    
                    // Tags toggle with navigation to picker
                    Toggle(isOn: .constant(!task.tags.isEmpty)) {
                        Label("Tags", systemImage: "tag")
                            .accessibilityLabel("Add tags")
                    }
                    .onTapGesture {
                        showingTagsPicker = true
                    }
                    
                    // Location toggle with navigation to map picker
                    Toggle(isOn: $task.hasLocation) {
                        Label("Location", systemImage: "location")
                            .accessibilityLabel("Add location")
                    }
                    .onTapGesture {
                        if task.hasLocation {
                            showingLocationPicker = true
                        }
                    }
                    
                    // Messaging toggle
                    Toggle(isOn: $task.hasMessaging) {
                        Label("Messaging", systemImage: "message")
                            .accessibilityLabel("Add messaging reminder")
                    }
                    
                    // Flag toggle
                    Toggle(isOn: $task.isFlagged) {
                        Label("Flag", systemImage: task.isFlagged ? "flag.fill" : "flag")
                            .accessibilityLabel("Flag task")
                    }
                }
                
                // MARK: - Priority Section
                Section("Priority") {
                    Picker("Priority", selection: $task.priority) {
                        ForEach(PriorityLevel.allCases, id: \.self) { priority in
                            HStack {
                                if priority != .none {
                                    // Show exclamation marks for visual priority indication
                                    HStack(spacing: 1) {
                                        ForEach(0..<priority.exclamationCount, id: \.self) { _ in
                                            Image(systemName: "exclamationmark")
                                                .foregroundStyle(.red)
                                                .font(.caption)
                                        }
                                    }
                                }
                                Text(priority.displayName)
                            }
                            .tag(priority)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityLabel("Select priority level")
                }
                
                // MARK: - List Section
                Section("List") {
                    Picker("List", selection: $task.list) {
                        ForEach(TaskList.defaultLists, id: \.self) { list in
                            Label(list.name, systemImage: list.iconName)
                                .tag(list)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityLabel("Select list")
                }
                
                // MARK: - Add Image Section
                Section {
                    Button {
                        showingImagePicker = true
                    } label: {
                        Label("Add Image", systemImage: "camera")
                            .foregroundStyle(.blue)
                    }
                    .accessibilityLabel("Add image to task")
                }
            }
            // Use native .background for proper system appearance
            .background(.secondarySystemBackground)
            .navigationTitle(isNewTask ? "New Reminder" : "Edit Reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Native toolbar with Cancel and Done buttons
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .accessibilityLabel("Cancel editing")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        task.updatedAt = Date()
                        onSave(task)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(task.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Save task")
                }
            }
        }
        .onAppear {
            // Auto-focus title field for new tasks
            if isNewTask {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    isTitleFocused = true
                }
            }
        }
        // Native sheet presentations for pickers
        .sheet(isPresented: $showingLocationPicker) {
            LocationPickerView(task: $task)
        }
        .sheet(isPresented: $showingTagsPicker) {
            TagsPickerView(task: $task)
        }
        .sheet(isPresented: $showingImagePicker) {
            ImagePickerView(task: $task)
        }
    }
}

// MARK: - Location Picker View
struct LocationPickerView: View {
    @Binding var task: TaskReminder
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            VStack {
                // Simple location search for demo - in real app would use MapKit
                Form {
                    Section("Search Locations") {
                        TextField("Search for a location", text: $searchText)
                            .accessibilityLabel("Location search field")
                    }
                    
                    Section {
                        Button("Current Location") {
                            // In real implementation, would use CoreLocation
                            task.hasLocation = true
                            dismiss()
                        }
                        .accessibilityLabel("Use current location")
                        
                        Button("Home") {
                            task.hasLocation = true
                            dismiss()
                        }
                        .accessibilityLabel("Use home location")
                        
                        Button("Work") {
                            task.hasLocation = true
                            dismiss()
                        }
                        .accessibilityLabel("Use work location")
                    }
                }
            }
            .navigationTitle("Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityLabel("Done selecting location")
                }
            }
        }
    }
}

// MARK: - Tags Picker View
struct TagsPickerView: View {
    @Binding var task: TaskReminder
    @Environment(\.dismiss) private var dismiss
    @State private var newTag = ""
    
    // Sample tags for demo
    private let availableTags = ["Important", "Work", "Personal", "Urgent", "Shopping", "Health"]
    
    var body: some View {
        NavigationView {
            Form {
                Section("Add New Tag") {
                    HStack {
                        TextField("New tag", text: $newTag)
                            .accessibilityLabel("New tag name")
                        
                        Button("Add") {
                            if !newTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                task.tags.append(newTag.trimmingCharacters(in: .whitespacesAndNewlines))
                                newTag = ""
                            }
                        }
                        .disabled(newTag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityLabel("Add new tag")
                    }
                }
                
                Section("Available Tags") {
                    ForEach(availableTags, id: \.self) { tag in
                        HStack {
                            Text(tag)
                            Spacer()
                            if task.tags.contains(tag) {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if task.tags.contains(tag) {
                                task.tags.removeAll { $0 == tag }
                            } else {
                                task.tags.append(tag)
                            }
                        }
                        .accessibilityLabel("\(tag) tag")
                        .accessibilityValue(task.tags.contains(tag) ? "Selected" : "Not selected")
                    }
                }
                
                if !task.tags.isEmpty {
                    Section("Selected Tags") {
                        ForEach(task.tags, id: \.self) { tag in
                            HStack {
                                Text(tag)
                                Spacer()
                                Button {
                                    task.tags.removeAll { $0 == tag }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundStyle(.red)
                                }
                                .accessibilityLabel("Remove \(tag) tag")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Tags")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .accessibilityLabel("Done selecting tags")
                }
            }
        }
    }
}

// MARK: - Image Picker View (Placeholder)
struct ImagePickerView: View {
    @Binding var task: TaskReminder
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Image(systemName: "camera")
                    .font(.system(size: 60))
                    .foregroundStyle(.gray)
                
                Text("Camera Access")
                    .font(.title2)
                    .bold()
                
                Text("Image picker would be implemented here using PHPickerViewController or Camera")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .navigationTitle("Add Image")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Preview
#Preview {
    TaskDetailsView(
        task: .constant(TaskReminder(title: "Sample Task")),
        isNewTask: true
    ) { _ in }
}