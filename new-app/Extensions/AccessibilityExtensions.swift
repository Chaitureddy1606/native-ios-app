import SwiftUI

// MARK: - Accessibility Extensions for iOS Reminders App
extension View {
    /// Adds comprehensive accessibility support for task-related views
    func taskAccessibility(
        label: String,
        hint: String? = nil,
        value: String? = nil,
        traits: AccessibilityTraits = []
    ) -> some View {
        self
            .accessibilityLabel(label)
            .accessibilityHint(hint ?? "")
            .accessibilityValue(value ?? "")
            .accessibilityAddTraits(traits)
    }
    
    /// Ensures minimum 44pt touch target for accessibility
    func minimumTouchTarget() -> some View {
        self.frame(minWidth: 44, minHeight: 44)
    }
    
    /// Adds Dynamic Type support with proper scaling
    func dynamicTypeSupport() -> some View {
        self.font(.body) // Automatically scales with Dynamic Type
    }
}

// MARK: - Accessibility Identifiers for Testing
extension TaskReminder {
    var accessibilityIdentifier: String {
        "task_\(id.uuidString)"
    }
    
    var accessibilityDescription: String {
        var description = title
        
        if isCompleted {
            description += ", completed"
        }
        
        if priority != .none {
            description += ", \(priority.displayName) priority"
        }
        
        if isFlagged {
            description += ", flagged"
        }
        
        if let dueDate = dueDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            description += ", due \(formatter.string(from: dueDate))"
        }
        
        if !tags.isEmpty {
            description += ", tagged with \(tags.joined(separator: ", "))"
        }
        
        return description
    }
}

// MARK: - VoiceOver Support
struct VoiceOverAnnouncement {
    static func taskCompleted(_ task: TaskReminder) {
        let announcement = "\(task.title) marked as completed"
        AccessibilityNotification.Announcement(announcement).post()
    }
    
    static func taskIncomplete(_ task: TaskReminder) {
        let announcement = "\(task.title) marked as incomplete"
        AccessibilityNotification.Announcement(announcement).post()
    }
    
    static func taskDeleted(_ taskTitle: String) {
        let announcement = "\(taskTitle) deleted"
        AccessibilityNotification.Announcement(announcement).post()
    }
    
    static func taskAdded(_ task: TaskReminder) {
        let announcement = "New task \(task.title) added"
        AccessibilityNotification.Announcement(announcement).post()
    }
}

// MARK: - Dynamic Type Scale Detection
@available(iOS 14.0, *)
extension EnvironmentValues {
    var isLargeAccessibilitySize: Bool {
        self.dynamicTypeSize >= .accessibility1
    }
    
    var isExtraLargeAccessibilitySize: Bool {
        self.dynamicTypeSize >= .accessibility3
    }
}

// MARK: - Accessibility-Aware Layout
struct AccessibilityAwareVStack<Content: View>: View {
    let alignment: HorizontalAlignment
    let spacing: CGFloat?
    let content: Content
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    init(
        alignment: HorizontalAlignment = .center,
        spacing: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: alignment, spacing: adaptiveSpacing) {
            content
        }
    }
    
    private var adaptiveSpacing: CGFloat? {
        guard let spacing = spacing else { return nil }
        
        // Increase spacing for larger accessibility sizes
        if dynamicTypeSize >= .accessibility1 {
            return spacing * 1.5
        } else if dynamicTypeSize >= .xxLarge {
            return spacing * 1.25
        }
        
        return spacing
    }
}

struct AccessibilityAwareHStack<Content: View>: View {
    let alignment: VerticalAlignment
    let spacing: CGFloat?
    let content: Content
    
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    init(
        alignment: VerticalAlignment = .center,
        spacing: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.alignment = alignment
        self.spacing = spacing
        self.content = content()
    }
    
    var body: some View {
        HStack(alignment: alignment, spacing: adaptiveSpacing) {
            content
        }
    }
    
    private var adaptiveSpacing: CGFloat? {
        guard let spacing = spacing else { return nil }
        
        // Increase spacing for larger accessibility sizes
        if dynamicTypeSize >= .accessibility1 {
            return spacing * 1.5
        } else if dynamicTypeSize >= .xxLarge {
            return spacing * 1.25
        }
        
        return spacing
    }
}