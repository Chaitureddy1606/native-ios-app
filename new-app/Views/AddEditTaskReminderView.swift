import SwiftUI
import AVFoundation
import CoreLocation

struct AddEditTaskReminderView: View {
    @ObservedObject var store: TaskReminderStore
    @ObservedObject var aiService: AIParsingService
    
    let editingItem: TaskReminder?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    // Form state
    @State private var title = ""
    @State private var notes = ""
    @State private var type: TaskReminderType = .task
    @State private var priority: PriorityLevel = .medium
    @State private var selectedCategory: Category?
    @State private var dueDate: Date?
    @State private var hasDueDate = false
    @State private var locationReminder: LocationReminder?
    @State private var recurrencePattern: RecurrencePattern = .none
    
    // AI and Voice
    @State private var naturalLanguageInput = ""
    @State private var isRecording = false
    @State private var suggestions: [AISuggestion] = []
    @State private var appliedSuggestions: Set<UUID> = []
    
    // UI State
    @State private var showingDatePicker = false
    @State private var showingCategoryPicker = false
    @State private var showingLocationPicker = false
    @State private var isProcessingInput = false
    
    init(store: TaskReminderStore, aiService: AIParsingService, editingItem: TaskReminder? = nil) {
        self.store = store
        self.aiService = aiService
        self.editingItem = editingItem
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Natural Language Input Section
                    naturalLanguageSection
                    
                    // AI Suggestions
                    if !suggestions.isEmpty {
                        suggestionsSection
                    }
                    
                    // Form Fields
                    formFieldsSection
                    
                    // Advanced Options
                    advancedOptionsSection
                }
                .padding(20)
                .padding(.bottom, 100) // Account for save button
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(editingItem == nil ? "New Item" : "Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveItem()
                    }
                    .fontWeight(.semibold)
                    .disabled(!isFormValid)
                }
            }
            .overlay(alignment: .bottom) {
                if !naturalLanguageInput.isEmpty || isFormValid {
                    saveButtonOverlay
                }
            }
        }
        .onAppear {
            setupForEditing()
        }
        .onChange(of: naturalLanguageInput) { _, newValue in
            if !newValue.isEmpty {
                processNaturalLanguage(newValue)
            }
        }
    }
    
    // MARK: - Natural Language Section
    
    private var naturalLanguageSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("What do you need to do?")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 12) {
                // Text Input
                HStack(spacing: 12) {
                    TextField("e.g., 'Call dentist tomorrow at 2pm'", text: $naturalLanguageInput, axis: .vertical)
                        .textFieldStyle(PlainTextFieldStyle())
                        .font(.body)
                        .lineLimit(3...6)
                    
                    // Voice Input Button
                    Button(action: toggleRecording) {
                        Image(systemName: isRecording ? "stop.circle.fill" : "mic.circle")
                            .font(.title2)
                            .foregroundColor(isRecording ? .red : .blue)
                            .scaleEffect(isRecording ? 1.2 : 1.0)
                            .animation(reduceMotion ? .none : .spring(response: 0.3), value: isRecording)
                    }
                    .accessibilityLabel(isRecording ? "Stop recording" : "Start voice input")
                    .frame(width: 44, height: 44)
                }
                .padding(16)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                
                // Processing Indicator
                if isProcessingInput {
                    HStack(spacing: 8) {
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Processing with AI...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }
    
    // MARK: - Suggestions Section
    
    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AI Suggestions")
                .font(.headline)
                .fontWeight(.semibold)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(suggestions) { suggestion in
                        SuggestionChipView(
                            suggestion: suggestion,
                            isApplied: appliedSuggestions.contains(suggestion.id)
                        ) {
                            applySuggestion(suggestion)
                        }
                    }
                }
                .padding(.horizontal, 1)
            }
        }
    }
    
    // MARK: - Form Fields Section
    
    private var formFieldsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Details")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 16) {
                // Title Field
                VStack(alignment: .leading, spacing: 8) {
                    Text("Title")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    TextField("Enter title", text: $title)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                
                // Type Picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("Type")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    Picker("Type", selection: $type) {
                        ForEach(TaskReminderType.allCases, id: \.self) { type in
                            HStack {
                                Image(systemName: type.iconName)
                                Text(type.displayName)
                            }
                            .tag(type)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                // Priority Picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("Priority")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    Picker("Priority", selection: $priority) {
                        ForEach(PriorityLevel.allCases, id: \.self) { priority in
                            HStack {
                                Image(systemName: priority.iconName)
                                    .foregroundColor(Color(priority.color))
                                Text(priority.displayName)
                            }
                            .tag(priority)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                // Notes Field
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    
                    TextField("Additional details...", text: $notes, axis: .vertical)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .lineLimit(3...6)
                }
            }
        }
    }
    
    // MARK: - Advanced Options Section
    
    private var advancedOptionsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Options")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 16) {
                // Due Date Toggle and Picker
                VStack(alignment: .leading, spacing: 12) {
                    Toggle("Set due date", isOn: $hasDueDate)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    if hasDueDate {
                        DatePicker(
                            "Due date",
                            selection: Binding(
                                get: { dueDate ?? Date() },
                                set: { dueDate = $0 }
                            ),
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .datePickerStyle(CompactDatePickerStyle())
                    }
                }
                .padding(16)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                
                // Category Picker
                Button(action: { showingCategoryPicker = true }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Category")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                            
                            if let category = selectedCategory {
                                HStack(spacing: 8) {
                                    Image(systemName: category.iconName)
                                        .foregroundColor(Color(category.color))
                                    Text(category.name)
                                        .foregroundColor(.primary)
                                }
                            } else {
                                Text("Select category")
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(16)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
                
                // Location Reminder (for reminders only)
                if type == .reminder {
                    Button(action: { showingLocationPicker = true }) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Location Reminder")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(.secondary)
                                
                                if let location = locationReminder {
                                    Text(location.locationName)
                                        .foregroundColor(.primary)
                                } else {
                                    Text("Add location")
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(16)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                
                // Recurrence Picker
                if hasDueDate {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Repeat")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                        
                        Picker("Recurrence", selection: $recurrencePattern) {
                            ForEach(RecurrencePattern.allCases, id: \.self) { pattern in
                                Text(pattern.displayName).tag(pattern)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .padding(12)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            }
        }
    }
    
    // MARK: - Save Button Overlay
    
    private var saveButtonOverlay: some View {
        Button(action: saveItem) {
            HStack {
                if isProcessingInput {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.white)
                } else {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                }
                
                Text(editingItem == nil ? "Add Item" : "Save Changes")
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.blue, in: RoundedRectangle(cornerRadius: 12))
            .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .disabled(!isFormValid || isProcessingInput)
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
        .background(.ultraThinMaterial)
    }
    
    // MARK: - Computed Properties
    
    private var isFormValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Methods
    
    private func setupForEditing() {
        guard let item = editingItem else { return }
        
        title = item.title
        notes = item.notes
        type = item.type
        priority = item.priority
        selectedCategory = item.category
        dueDate = item.dueDate
        hasDueDate = item.dueDate != nil
        locationReminder = item.locationReminder
        recurrencePattern = item.recurrencePattern
    }
    
    private func processNaturalLanguage(_ input: String) {
        isProcessingInput = true
        
        Task {
            let newSuggestions = await aiService.parseInput(input)
            
            await MainActor.run {
                suggestions = newSuggestions
                isProcessingInput = false
                
                // Auto-fill title if empty
                if title.isEmpty && !input.isEmpty {
                    title = input
                }
            }
        }
    }
    
    private func applySuggestion(_ suggestion: AISuggestion) {
        withAnimation(reduceMotion ? .none : .easeInOut(duration: 0.3)) {
            appliedSuggestions.insert(suggestion.id)
            
            switch suggestion.type {
            case .dueDate:
                if let dateString = suggestion.metadata["date"],
                   let date = ISO8601DateFormatter().date(from: dateString) {
                    dueDate = date
                    hasDueDate = true
                }
            case .time:
                if let timeString = suggestion.metadata["time"],
                   let existingDate = dueDate {
                    // Parse and combine time with existing date
                    let formatter = DateFormatter()
                    formatter.timeStyle = .short
                    if let time = formatter.date(from: timeString) {
                        let calendar = Calendar.current
                        let dateComponents = calendar.dateComponents([.year, .month, .day], from: existingDate)
                        let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
                        var newComponents = dateComponents
                        newComponents.hour = timeComponents.hour
                        newComponents.minute = timeComponents.minute
                        dueDate = calendar.date(from: newComponents)
                    }
                }
            case .category:
                if let categoryName = suggestion.metadata["name"],
                   let iconName = suggestion.metadata["icon"],
                   let color = suggestion.metadata["color"] {
                    selectedCategory = Category(name: categoryName, iconName: iconName, color: color)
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
            case .notes:
                notes = suggestion.text
            }
        }
    }
    
    private func toggleRecording() {
        // Placeholder for voice recording implementation
        isRecording.toggle()
        
        if isRecording {
            // Start recording
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                isRecording = false
                naturalLanguageInput = "Call dentist tomorrow at 2pm"
            }
        }
    }
    
    private func saveItem() {
        var newItem = TaskReminder(
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            type: type,
            isCompleted: false,
            priority: priority,
            category: selectedCategory,
            dueDate: hasDueDate ? dueDate : nil,
            recurrencePattern: recurrencePattern,
            locationReminder: locationReminder
        )
        newItem.originalInput = naturalLanguageInput
        
        if let editingItem = editingItem {
            let updatedItem = TaskReminder(
                id: editingItem.id,
                title: newItem.title,
                notes: newItem.notes,
                type: newItem.type,
                isCompleted: editingItem.isCompleted,
                priority: newItem.priority,
                category: newItem.category,
                createdAt: editingItem.createdAt,
                updatedAt: Date(),
                dueDate: newItem.dueDate,
                completedAt: editingItem.completedAt,
                recurrencePattern: newItem.recurrencePattern,
                locationReminder: newItem.locationReminder
            )
            var finalItem = updatedItem
            finalItem.originalInput = newItem.originalInput
            store.updateItem(finalItem)
        } else {
            store.addItem(newItem)
        }
        
        dismiss()
    }
}

// MARK: - Suggestion Chip View

struct SuggestionChipView: View {
    let suggestion: AISuggestion
    let isApplied: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: suggestion.type.iconName)
                    .font(.caption)
                
                Text(suggestion.text)
                    .font(.caption)
                    .fontWeight(.medium)
                
                if isApplied {
                    Image(systemName: "checkmark")
                        .font(.caption2)
                        .foregroundColor(.white)
                        .padding(2)
                        .background(.green, in: Circle())
                }
            }
            .foregroundColor(isApplied ? .white : .blue)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                isApplied ? .blue : .blue.opacity(0.1),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .stroke(.blue.opacity(0.3), lineWidth: 1)
            )
        }
        .disabled(isApplied)
        .scaleEffect(isApplied ? 0.95 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isApplied)
    }
}

#Preview {
    AddEditTaskReminderView(
        store: TaskReminderStore(),
        aiService: AIParsingService()
    )
} 