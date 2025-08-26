import SwiftUI

struct FilterSheetView: View {
    @ObservedObject var store: TaskReminderStore
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Display Options") {
                    Toggle("Show Completed Items", isOn: $store.showCompleted)
                        .tint(.green)
                }
                
                Section("Sort By") {
                    Picker("Sort Option", selection: $store.sortOption) {
                        ForEach(SortOption.allCases, id: \.self) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(InlinePickerStyle())
                }
                
                Section("Category") {
                    VStack(alignment: .leading, spacing: 12) {
                        Button(action: {
                            store.selectedCategory = nil
                        }) {
                            HStack {
                                Image(systemName: "square.grid.2x2")
                                    .foregroundColor(.gray)
                                Text("All Categories")
                                    .foregroundColor(.primary)
                                Spacer()
                                if store.selectedCategory == nil {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        
                        ForEach(store.categories, id: \.id) { category in
                            Button(action: {
                                store.selectedCategory = category
                            }) {
                                HStack {
                                    Image(systemName: category.iconName)
                                        .foregroundColor(Color(category.color))
                                    Text(category.name)
                                        .foregroundColor(.primary)
                                    Spacer()
                                    if store.selectedCategory?.id == category.id {
                                        Image(systemName: "checkmark")
                                            .foregroundColor(.blue)
                                    }
                                }
                            }
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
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

#Preview {
    FilterSheetView(store: TaskReminderStore())
} 