//
//  PlacesListScreen.swift
//  GoLista
//
//  Created by Fatemeh Pourebrahim on 18/02/26.
//

import SwiftUI

private enum StatusFilter: Hashable, Identifiable {
    case all
    case status(PlaceStatus)
    
    var id: String {
        switch self {
        case .all: return "all"
        case .status(let s): return s.rawValue
        }
    }
    
    var title: String {
        switch self {
        case .all: return "All"
        case .status(let s):
            switch s {
            case .wantToVisit: return "Wishlist"
            default: return s.rawValue
            }
        }
    }
}

// Global sort options for the main Places list
enum PlacesSortOption: String, CaseIterable, Identifiable {
    case newestFirst = "Newest → Oldest"
    case oldestFirst = "Oldest → Newest"
    case nameAZ = "Alphabetical (A → Z)"
    case nameZA = "Alphabetical (Z → A)"
    case highestRating = "Highest Rating"
    case lowestRating = "Lowest Rating"
    
    var id: String { rawValue }
}

struct PlacesListScreen: View {
    @EnvironmentObject var viewModel: PlaceViewModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var filter: StatusFilter = .all
    @State private var editPlaceID: UUID? = nil
    @State private var showingAdd = false
    @State private var showingSettings = false
    
    @State private var path = NavigationPath()
    
    // Delete confirmation state
    @State private var pendingDeletePlaceID: UUID? = nil
    @State private var showingDeleteConfirm = false
    
    // Search
    @State private var searchText: String = ""
    
    // Persisted settings
    @AppStorage("places.sortOption") private var sortOptionRaw: String = PlacesSortOption.newestFirst.rawValue
    
    private var sortOption: PlacesSortOption {
        PlacesSortOption(rawValue: sortOptionRaw) ?? .newestFirst
    }
    
    private var filtered: [Place] {
        let base: [Place]
        switch filter {
        case .all:
            base = viewModel.places
        case .status(let s):
            base = viewModel.places.filter { $0.status == s }
        }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let searched = q.isEmpty ? base : base.filter {
            $0.name.localizedCaseInsensitiveContains(q) ||
            $0.locationText.localizedCaseInsensitiveContains(q)
        }
        return applySort(searched, by: sortOption)
    }
    
    private func applySort(_ places: [Place], by option: PlacesSortOption) -> [Place] {
        switch option {
        case .nameAZ:
            return places.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .nameZA:
            return places.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedDescending }
        case .highestRating:
            return places.sorted { ($0.rating, $0.name) > ($1.rating, $1.name) }
        case .lowestRating:
            return places.sorted { ($0.rating, $0.name) < ($1.rating, $1.name) }
        case .newestFirst:
            // Without createdAt, approximate by id UUID compare is meaningless; keep insertion order reversed
            return places.reversed()
        case .oldestFirst:
            // Keep insertion order as-is
            return places
        }
    }
    
    private var allFilters: [StatusFilter] {
        var result: [StatusFilter] = [.all]
        result.append(contentsOf: PlaceStatus.allCases.map { .status($0) })
        return result
    }
    
    private var editPlaceBinding: Binding<Place?> {
        Binding<Place?>(
            get: {
                guard let id = editPlaceID else { return nil }
                return viewModel.places.first(where: { $0.id == id })
            },
            set: { _ in editPlaceID = nil }
        )
    }
    
    private var currentAccent: Color {
        switch filter {
        case .all: return .appToolbarTint
        case .status(let s):
            switch s {
            case .wantToVisit: return .statusWishlist
            case .planning:    return .statusPlanning
            case .visited:     return .statusVisited
            }
        }
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Color.appBackground.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        // Purple header cap with rounded bottom
                        HeaderCap()
                            .frame(height: 90)
                            .padding(.bottom, -36)
                        
                        // Search
                        SectionCard {
                            HStack(spacing: 10) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(.secondary)
                                TextField("Search places (name or location)", text: $searchText)
                                    .textInputAutocapitalization(.words)
                                    .disableAutocorrection(true)
                                if !searchText.isEmpty {
                                    Button {
                                        searchText = ""
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        
                        // Filter
                        SectionCard {
                            Label("Filter", systemImage: "line.3.horizontal.decrease.circle.fill")
                                .font(.headline)
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(currentAccent)
                            
                            Picker("Filter", selection: $filter) {
                                ForEach(allFilters) { f in
                                    Text(f.title).tag(f)
                                }
                            }
                            .pickerStyle(.segmented)
                            .tint(currentAccent)
                        }
                        .padding(.horizontal, 16)
                        
                        // Cards
                        VStack(spacing: 12) {
                            if filtered.isEmpty {
                                SectionCard {
                                    Text("No places match your search.")
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 16)
                            } else {
                                ForEach(filtered) { place in
                                    PlaceRow(place: place)
                                        .padding(.horizontal, 16)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            viewModel.selectedPlaceID = place.id
                                            path.append(place.id)
                                        }
                                        .contextMenu {
                                            Button {
                                                editPlaceID = place.id
                                            } label: {
                                                Label("Edit", systemImage: "pencil")
                                            }
                                            Button(role: .destructive) {
                                                pendingDeletePlaceID = place.id
                                                showingDeleteConfirm = true
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button(role: .destructive) {
                                                pendingDeletePlaceID = place.id
                                                showingDeleteConfirm = true
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                            Button {
                                                editPlaceID = place.id
                                            } label: {
                                                Label("Edit", systemImage: "pencil")
                                            }
                                        }
                                }
                            }
                        }
                        .padding(.bottom, 20)
                    }
                }
                .sheet(item: editPlaceBinding) { place in
                    NavigationStack {
                        EditPlaceScreen(place: place)
                            .environmentObject(viewModel)
                    }
                    .presentationDragIndicator(.visible)
                }
                .sheet(isPresented: $showingAdd) {
                    NavigationStack {
                        AddPlaceScreen()
                            .environmentObject(viewModel)
                    }
                    .presentationDragIndicator(.visible)
                }
                .sheet(isPresented: $showingSettings) {
                    NavigationStack {
                        SettingsScreen(sortOptionRaw: $sortOptionRaw)
                            .environmentObject(viewModel)
                    }
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                }
            }
            .navigationTitle("My Places")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.appNavBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .tint(currentAccent)
            .toolbar {
                // Replace Profile button with Settings button
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .imageScale(.large)
                            .foregroundStyle(.white)
                    }
                    .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Image(systemName: "plus")
                            .imageScale(.medium)
                            .foregroundStyle(.white)
                    }
                }
            }
            .navigationDestination(for: UUID.self) { id in
                PlaceDetailScreen(placeID: id)
                    .environmentObject(viewModel)
            }
            .alert("Delete this place?", isPresented: $showingDeleteConfirm) {
                Button("Delete", role: .destructive) {
                    if let id = pendingDeletePlaceID {
                        viewModel.deletePlace(id: id)
                    }
                    pendingDeletePlaceID = nil
                }
                Button("Cancel", role: .cancel) {
                    pendingDeletePlaceID = nil
                }
            } message: {
                Text("This action cannot be undone.")
            }
        }
    }
}

// Rounded purple cap at top
private struct HeaderCap: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.appNavBackground, Color.appToolbarTint.opacity(0.95)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .clipShape(RoundedCorner(corners: [.bottomLeft, .bottomRight], radius: 28))
        .shadow(color: .black.opacity(0.1), radius: 12, x: 0, y: 6)
    }
}

private struct RoundedCorner: Shape {
    var corners: UIRectCorner
    var radius: CGFloat
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

// Shared glass card
private struct SectionCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    @ViewBuilder var content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.cardStroke.opacity(colorScheme == .dark ? 0.45 : 0.6), lineWidth: 1)
            )
    }
}
