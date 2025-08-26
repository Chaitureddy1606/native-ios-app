import SwiftUI

struct TasksRemindersView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 16) {
                    Image(systemName: "checklist")
                        .symbolRenderingMode(.hierarchical)
                        .font(.system(size: 48, weight: .semibold))
                        .foregroundStyle(.secondary)
                    
                    Text("Tasks & Reminders")
                        .font(.title2)
                        .bold()
                    
                    Text("No items yet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .padding(24)
            }
            .navigationTitle("Tasks")
        }
    }
} 