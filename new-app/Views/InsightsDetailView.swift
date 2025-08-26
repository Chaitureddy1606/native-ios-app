import SwiftUI

struct InsightsDetailView: View {
    let insights: [BehavioralInsight]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 20) {
                    ForEach(insights) { insight in
                        DetailedInsightCardView(insight: insight)
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Productivity Insights")
            .navigationBarTitleDisplayMode(.large)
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

struct DetailedInsightCardView: View {
    let insight: BehavioralInsight
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                HStack(spacing: 12) {
                    Image(systemName: insight.type.iconName)
                        .font(.title2)
                        .foregroundColor(Color(insight.type.color))
                        .frame(width: 40, height: 40)
                        .background(Color(insight.type.color).opacity(0.1), in: Circle())
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(insight.title)
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        Text(formattedValue(insight.value, for: insight.type))
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(Color(insight.type.color))
                    }
                }
                
                Spacer()
                
                HStack(spacing: 4) {
                    Image(systemName: insight.trend.iconName)
                        .font(.caption)
                    Text(insight.trend.rawValue.capitalized)
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .foregroundColor(Color(insight.trend.color))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color(insight.trend.color).opacity(0.1), in: Capsule())
            }
            
            // Description
            Text(insight.description)
                .font(.body)
                .foregroundColor(.secondary)
            
            // Action Suggestion
            if let actionSuggestion = insight.actionSuggestion {
                HStack(spacing: 12) {
                    Image(systemName: "lightbulb")
                        .font(.system(size: 16))
                        .foregroundColor(.orange)
                    
                    Text(actionSuggestion)
                        .font(.callout)
                        .foregroundColor(.primary)
                }
                .padding(12)
                .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
            }
            
            // Visual representation based on type
            if insight.type == .completionRate {
                ProgressView(value: insight.value)
                    .tint(Color(insight.type.color))
                    .scaleEffect(y: 2)
            } else if insight.type == .streak && insight.value > 0 {
                HStack(spacing: 4) {
                    ForEach(0..<min(Int(insight.value), 7), id: \.self) { _ in
                        Circle()
                            .fill(.orange)
                            .frame(width: 8, height: 8)
                    }
                    if insight.value > 7 {
                        Text("+\(Int(insight.value) - 7)")
                            .font(.caption)
                            .foregroundColor(.orange)
                            .fontWeight(.semibold)
                    }
                }
            }
        }
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    private func formattedValue(_ value: Double, for type: BehavioralInsight.InsightType) -> String {
        switch type {
        case .completionRate:
            return "\(Int(value * 100))%"
        case .streak:
            return "\(Int(value))"
        case .productivity:
            return "\(Int(value))"
        default:
            return String(format: "%.1f", value)
        }
    }
}

#Preview {
    InsightsDetailView(insights: [
        BehavioralInsight(
            type: .completionRate,
            title: "Task Completion",
            description: "85% of tasks completed this week",
            value: 0.85,
            trend: .up,
            actionSuggestion: "You're doing great! Keep it up."
        ),
        BehavioralInsight(
            type: .streak,
            title: "Current Streak",
            description: "5 days of productivity",
            value: 5.0,
            trend: .up
        )
    ])
} 