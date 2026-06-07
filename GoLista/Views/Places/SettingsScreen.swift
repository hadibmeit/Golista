import SwiftUI
import UniformTypeIdentifiers

struct SettingsScreen: View {
    @EnvironmentObject private var viewModel: PlaceViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    // Persisted preferences
    @Binding var sortOptionRaw: String
    
    private var sortOptions: [PlacesSortOption] { PlacesSortOption.allCases }
    private var selectedSort: PlacesSortOption {
        get { PlacesSortOption(rawValue: sortOptionRaw) ?? .newestFirst }
        set { sortOptionRaw = newValue.rawValue }
    }
    
    // Counts by status
    private var countWishlist: Int { viewModel.places.filter { $0.status == .wantToVisit }.count }
    private var countPlanning: Int { viewModel.places.filter { $0.status == .planning }.count }
    private var countVisited: Int  { viewModel.places.filter { $0.status == .visited }.count }
    
    // Standard leading/trailing inset used by List rows on iOS
    private let standardLeading: CGFloat = 16
    private let standardTrailing: CGFloat = 16
    
    var body: some View {
        List {
            Section {
                // Row 1: Total Places (uses default row insets)
                HStack {
                    Text("Total Places")
                    Spacer()
                    Text("\(viewModel.places.count)").bold()
                }
                .padding(.vertical, 12) // breathing room
                
                // Row 2: Breakdown header (make it its own row with same insets)
                Text("Breakdown")
                    .font(.body)
                    .foregroundStyle(.primary)
                    .padding(.vertical, 4)
                    .listRowInsets(EdgeInsets(top: 0, leading: standardLeading, bottom: 0, trailing: standardTrailing))
                
                // Rows 3–5: Each breakdown row is its own list row with the same insets
                breakdownRow(title: PlaceStatus.wantToVisit.displayName, count: countWishlist, color: .statusWishlist, systemImage: "heart")
                    .padding(.vertical, 12)
                    .listRowInsets(EdgeInsets(top: 0, leading: standardLeading, bottom: 0, trailing: standardTrailing))
                
                breakdownRow(title: PlaceStatus.planning.displayName, count: countPlanning, color: .statusPlanning, systemImage: "calendar")
                    .padding(.vertical, 12)
                    .listRowInsets(EdgeInsets(top: 0, leading: standardLeading, bottom: 0, trailing: standardTrailing))
                
                breakdownRow(title: PlaceStatus.visited.displayName, count: countVisited, color: .statusVisited, systemImage: "checkmark.seal")
                    .padding(.vertical, 12)
                    .listRowInsets(EdgeInsets(top: 0, leading: standardLeading, bottom: 0, trailing: standardTrailing))
                
            } header: {
                Label("Statistics", systemImage: "chart.bar.fill")
            }
            
            Section {
                Picker("Sort by", selection: Binding<PlacesSortOption>(
                    get: { PlacesSortOption(rawValue: sortOptionRaw) ?? .newestFirst },
                    set: { sortOptionRaw = $0.rawValue }
                )) {
                    ForEach(sortOptions) { opt in
                        Text(opt.rawValue).tag(opt)
                    }
                }
            } header: {
                Label("Sorting Options", systemImage: "arrow.up.arrow.down.circle")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.appNavBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") { dismiss() }
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.toolbarTextDarkPurple)
            }
        }
        .tint(Color.appToolbarTint)
    }
    
    // MARK: - Row builder
    
    private func breakdownRow(title: String, count: Int, color: Color, systemImage: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(color)
                .imageScale(.medium)
                .frame(width: 22, alignment: .leading)
            Text(title)
                .font(.body)
            Spacer(minLength: 12)
            Text("\(count)")
                .bold()
                .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(count)")
    }
}

