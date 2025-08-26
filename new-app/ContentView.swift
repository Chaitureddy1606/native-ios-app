//
//  ContentView.swift
//  new-app
//
//  Created by chaitu  on 21/08/25.
//

import SwiftUI

// MARK: - Tab Definition

enum AppTab: String, CaseIterable, Identifiable {
    case home = "Home"
    case tasks = "Tasks"
    case fitness = "Fitness"
    case study = "Study"
    case more = "More"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .home: return "house.fill"
        case .tasks: return "checkmark.circle.fill"
        case .fitness: return "figure.walk.circle.fill"
        case .study: return "book.circle.fill"
        case .more: return "ellipsis.circle.fill"
        }
    }
    
    var accessibilityLabel: String {
        "\(rawValue) tab"
    }
}

// MARK: - Main Tab Bar View

struct MainTabBarView: View {
    @State private var selectedTab: AppTab = .home
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                // Tab Content
                Group {
                    switch selectedTab {
                    case .home:
                        HomeView()
                    case .tasks:
                        TasksRemindersView()
                    case .fitness:
                        FitnessView()
                    case .study:
                        StudyView()
                    case .more:
                        MoreView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Custom Liquid Glass Tab Bar
                LiquidGlassTabBar(
                    selectedTab: $selectedTab,
                    geometry: geometry
                )
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
    }
}

// MARK: - Liquid Glass Tab Bar

struct LiquidGlassTabBar: View {
    @Binding var selectedTab: AppTab
    let geometry: GeometryProxy
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    private var safeAreaBottom: CGFloat {
        geometry.safeAreaInsets.bottom
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Tab Items Container
            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    TabBarItem(
                        tab: tab,
                        isSelected: selectedTab == tab,
                        reduceMotion: reduceMotion
                    ) {
                        withAnimation(
                            reduceMotion ? .none : .easeInOut(duration: 0.25)
                        ) {
                            selectedTab = tab
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .padding(.bottom, max(8, safeAreaBottom))
            .background(
                // Liquid Glass Background
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .clipShape(
                        UnevenRoundedRectangle(
                            topLeadingRadius: 24,
                            bottomLeadingRadius: 0,
                            bottomTrailingRadius: 0,
                            topTrailingRadius: 24
                        )
                    )
            )
            .shadow(
                color: .black.opacity(0.1),
                radius: 8,
                x: 0,
                y: -4
            )
        }
    }
}

// MARK: - Individual Tab Bar Item

struct TabBarItem: View {
    let tab: AppTab
    let isSelected: Bool
    let reduceMotion: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                // Icon
                Image(systemName: tab.iconName)
                    .font(.system(size: 28))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                    .scaleEffect(isSelected ? 1.15 : 1.0)
                    .animation(
                        reduceMotion ? .none : .spring(response: 0.3, dampingFraction: 0.7),
                        value: isSelected
                    )
                
                // Label
                Text(tab.rawValue)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(isSelected ? .accentColor : .secondary)
                    .animation(
                        reduceMotion ? .none : .easeInOut(duration: 0.25),
                        value: isSelected
                    )
            }
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel(tab.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Placeholder Content Views

struct HomeView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "house.fill")
                            .font(.system(size: 64))
                            .foregroundColor(.accentColor)
                        
                        Text("Welcome Home")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Your productivity dashboard")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 40)
                    
                    // Quick Actions
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 16) {
                        QuickActionCard(
                            icon: "checkmark.circle.fill",
                            title: "Tasks",
                            subtitle: "3 pending",
                            color: .green
                        )
                        
                        QuickActionCard(
                            icon: "figure.walk.circle.fill",
                            title: "Fitness",
                            subtitle: "Today's goal",
                            color: .red
                        )
                        
                        QuickActionCard(
                            icon: "book.circle.fill",
                            title: "Study",
                            subtitle: "2 sessions",
                            color: .blue
                        )
                        
                        QuickActionCard(
                            icon: "chart.line.uptrend.xyaxis",
                            title: "Progress",
                            subtitle: "Weekly report",
                            color: .orange
                        )
                    }
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct TasksView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 64))
                            .foregroundColor(.green)
                        
                        Text("Tasks & Reminders")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Stay organized and productive")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 40)
                    
                    // Sample Tasks
                    VStack(spacing: 12) {
                        TaskRow(title: "Review project proposal", isCompleted: false)
                        TaskRow(title: "Call dentist for appointment", isCompleted: true)
                        TaskRow(title: "Buy groceries", isCompleted: false)
                        TaskRow(title: "Submit expense report", isCompleted: false)
                    }
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
            .navigationTitle("Tasks")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct FitnessView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "figure.walk.circle.fill")
                            .font(.system(size: 64))
                            .foregroundColor(.red)
                        
                        Text("Fitness & Health")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Track your wellness journey")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 40)
                    
                    // Stats Cards
                    VStack(spacing: 16) {
                        FitnessStatCard(
                            icon: "heart.fill",
                            title: "Heart Rate",
                            value: "72 BPM",
                            color: .red
                        )
                        
                        FitnessStatCard(
                            icon: "figure.walk",
                            title: "Steps Today",
                            value: "8,432",
                            color: .green
                        )
                        
                        FitnessStatCard(
                            icon: "flame.fill",
                            title: "Calories Burned",
                            value: "245 kcal",
                            color: .orange
                        )
                    }
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
            .navigationTitle("Fitness")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct StudyView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "book.circle.fill")
                            .font(.system(size: 64))
                            .foregroundColor(.blue)
                        
                        Text("Study & Learning")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Expand your knowledge")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 40)
                    
                    // Study Sessions
                    VStack(spacing: 12) {
                        StudySessionCard(
                            subject: "Swift Programming",
                            duration: "45 min",
                            progress: 0.7,
                            color: .blue
                        )
                        
                        StudySessionCard(
                            subject: "UI/UX Design",
                            duration: "30 min",
                            progress: 0.4,
                            color: .purple
                        )
                        
                        StudySessionCard(
                            subject: "Data Structures",
                            duration: "60 min",
                            progress: 0.9,
                            color: .green
                        )
                    }
                    .padding(.horizontal, 20)
                    
                    Spacer()
                }
            }
            .navigationTitle("Study")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct MoreView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    MoreMenuItem(icon: "person.circle.fill", title: "Profile", color: .blue)
                    MoreMenuItem(icon: "gear", title: "Settings", color: .gray)
                    MoreMenuItem(icon: "chart.bar.fill", title: "Analytics", color: .green)
                }
                
                Section {
                    MoreMenuItem(icon: "questionmark.circle.fill", title: "Help & Support", color: .orange)
                    MoreMenuItem(icon: "star.fill", title: "Rate App", color: .yellow)
                    MoreMenuItem(icon: "square.and.arrow.up", title: "Share App", color: .blue)
                }
                
                Section {
                    MoreMenuItem(icon: "info.circle.fill", title: "About", color: .purple)
                }
            }
            .navigationTitle("More")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Supporting Views

struct QuickActionCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(color)
            
            VStack(spacing: 4) {
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct TaskRow: View {
    let title: String
    let isCompleted: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundColor(isCompleted ? .green : .secondary)
            
            Text(title)
                .font(.body)
                .strikethrough(isCompleted)
                .foregroundColor(isCompleted ? .secondary : .primary)
            
            Spacer()
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct FitnessStatCard: View {
    let icon: String
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.title3)
                    .fontWeight(.semibold)
            }
            
            Spacer()
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct StudySessionCard: View {
    let subject: String
    let duration: String
    let progress: Double
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(subject)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text(duration)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            ProgressView(value: progress)
                .tint(color)
        }
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct MoreMenuItem: View {
    let icon: String
    let title: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
                .frame(width: 24)
            
            Text(title)
                .font(.body)
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Main Content View

struct ContentView: View {
    var body: some View {
        MainTabBarView()
    }
}

#Preview {
    ContentView()
}
