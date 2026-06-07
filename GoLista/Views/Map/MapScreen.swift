//
//  MapScreen.swift
//  GoLista
//
//  Created by Fatemeh Pourebrahim on 18/02/26.
//
import SwiftUI
import MapKit
import Combine
import UIKit
import CoreLocation

final class SearchCompleter: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    @Published var results: [MKLocalSearchCompletion] = []
    let completer: MKLocalSearchCompleter
    
    override init() {
        let c = MKLocalSearchCompleter()
        c.resultTypes = [.address, .pointOfInterest]
        self.completer = c
        super.init()
        self.completer.delegate = self
    }
    
    func update(query: String) {
        completer.queryFragment = query
    }
    
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        results = completer.results
    }
    
    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        results = []
    }
}

struct MapScreen: View {
    @EnvironmentObject var viewModel: PlaceViewModel
    
    // iOS 17 camera position (kept for future)
    @State private var cameraPosition: MapCameraPosition = .automatic
    
    // iOS 16 SceneKit globe pins and focus
    @State private var globePins: [GlobeView.Pin] = []
    @State private var globeFocus: CLLocationCoordinate2D? = nil
    
    // Legacy region for iOS 16 if we ever need Map fallback (not used now)
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 20, longitude: 0),
        span: MKCoordinateSpan(latitudeDelta: 120, longitudeDelta: 120)
    )
    
    // Search state
    @State private var searchText: String = ""
    @StateObject private var search = SearchCompleter()
    @FocusState private var isSearchFocused: Bool
    
    // Modal sheet state
    @State private var showingSheet = false
    
    // Precomputed, explicitly-typed projections to simplify body
    private var placesForMap: [Place] {
        filteredMappablePlaces(from: viewModel.places)
    }
    // Replace stored computed property with a function to avoid deep inference in the view tree
    private func pinsForGlobeArray(from places: [Place]) -> [GlobeView.Pin] {
        pinsFromPlacesArray(places)
    }
    
    var body: some View {
        // Compute outside of the large ZStack to keep inference simple
        let mappedPlaces: [Place] = placesForMap
        let pinsForGlobe: [GlobeView.Pin] = pinsForGlobeArray(from: mappedPlaces)
        
        MapScreenContent(
            cameraPosition: $cameraPosition,
            globePins: $globePins,
            globeFocus: $globeFocus,
            mappedPlaces: mappedPlaces,
            pinsForGlobe: pinsForGlobe,
            searchText: $searchText,
            search: search,
            isSearchFocused: $isSearchFocused, // pass FocusState<Bool>.Binding
            showingSheet: $showingSheet,
            onDismissKeyboardOrSearch: { dismissKeyboardOrSearch() },
            onPerformSearchText: { text in performSearch(for: text) },
            onPerformSearchCompletion: { completion in performSearch(for: completion) }
        )
        .onAppear {
            // Seed pins once for iOS 16 globe
            if #unavailable(iOS 17.0) {
                globePins = pinsFromPlaces()
            }
        }
        // Use an Equatable token (array of IDs) to track changes instead of [Place]
        .onChange(of: viewModel.places.map { $0.id }) { _, _ in
            if #unavailable(iOS 17.0) {
                globePins = pinsFromPlaces()
            }
        }
        .onChange(of: viewModel.selectedPlaceID) { _, newID in
            guard
                let id = newID,
                let selected = viewModel.places.first(where: { $0.id == id }),
                let coord = selected.coordinate
            else { return }

            withAnimation {
                if #available(iOS 17.0, *) {
                    cameraPosition = .camera(
                        MapCamera(
                            centerCoordinate: coord,
                            distance: 300_000,
                            heading: 0,
                            pitch: 0
                        )
                    )
                } else {
                    globeFocus = coord
                }
            }
        }
    }
    
    // MARK: - Helpers
    
    // Keep original function for iOS 16 path updates
    private func pinsFromPlaces() -> [GlobeView.Pin] {
        viewModel.places.compactMap { place in
            guard let coord = place.coordinate else { return nil }
            return GlobeView.Pin(
                coordinate: coord,
                color: UIColor(pinColor(for: place.status)),
                id: place.id.uuidString
            )
        }
    }
    
    // New: Build pins from already-filtered places to reduce work in body
    private func pinsFromPlacesArray(_ places: [Place]) -> [GlobeView.Pin] {
        places.compactMap { place in
            guard let coord = place.coordinate else { return nil }
            return GlobeView.Pin(
                coordinate: coord,
                color: UIColor(pinColor(for: place.status)),
                id: place.id.uuidString
            )
        }
    }
    
    private func filteredMappablePlaces(from places: [Place]) -> [Place] {
        places.filter { $0.coordinate != nil }
    }
    
    private func pinColor(for status: PlaceStatus) -> Color {
        switch status {
        case .wantToVisit: return .statusWishlist
        case .planning:    return .statusPlanning
        case .visited:     return .statusVisited
        }
    }
    
    private func dismissKeyboardOrSearch() {
        if #available(iOS 17.0, *) {
            // FocusState binding on iOS 17 path
            _isSearchFocused.wrappedValue = false
        } else {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
    }
    
    // MARK: - Search
    
    private func performSearch(for text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        let search = MKLocalSearch(request: request)
        Task {
            if let coord = await firstResultCoordinate(from: search) {
                withAnimation {
                    if #available(iOS 17.0, *) {
                        cameraPosition = .camera(
                            MapCamera(
                                centerCoordinate: coord,
                                distance: 300_000,
                                heading: 0,
                                pitch: 0
                            )
                        )
                    } else {
                        globeFocus = coord
                    }
                }
            }
        }
    }
    
    private func performSearch(for completion: MKLocalSearchCompletion) {
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        Task {
            if let coord = await firstResultCoordinate(from: search) {
                withAnimation {
                    if #available(iOS 17.0, *) {
                        cameraPosition = .camera(
                            MapCamera(
                                centerCoordinate: coord,
                                distance: 300_000,
                                heading: 0,
                                pitch: 0
                            )
                        )
                    } else {
                        globeFocus = coord
                    }
                }
            }
        }
    }
    
    private func firstResultCoordinate(from search: MKLocalSearch) async -> CLLocationCoordinate2D? {
        do {
            let response = try await search.start()
            if #available(iOS 26.0, *) {
                return response.mapItems.first?.location.coordinate
            } else {
                return response.mapItems.first?.placemark.location?.coordinate
            }
        } catch {
            return nil
        }
    }
}

private struct MapScreenContent: View {
    @Binding var cameraPosition: MapCameraPosition
    @Binding var globePins: [GlobeView.Pin]
    @Binding var globeFocus: CLLocationCoordinate2D?
    
    let mappedPlaces: [Place]
    let pinsForGlobe: [GlobeView.Pin]
    
    @Binding var searchText: String
    @ObservedObject var search: SearchCompleter
    // Accept FocusState binding directly
    var isSearchFocused: FocusState<Bool>.Binding
    @Binding var showingSheet: Bool
    
    var onDismissKeyboardOrSearch: () -> Void
    var onPerformSearchText: (String) -> Void
    var onPerformSearchCompletion: (MKLocalSearchCompletion) -> Void
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            BackgroundMapSwitcher(
                cameraPosition: $cameraPosition,
                globePins: $globePins,
                globeFocus: $globeFocus,
                placesForMap: mappedPlaces,
                pinsForGlobe: pinsForGlobe
            )
            .contentShape(Rectangle())
            .onTapGesture {
                onDismissKeyboardOrSearch()
            }
        }
        .searchable(
            text: $searchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search places"
        )
        // Use the modifier that bridges to searchFocused when available
        .modifier(SearchFocusModifier(isFocused: isSearchFocused))
        .onChange(of: searchText) { _, newValue in
            search.update(query: newValue)
        }
        .searchSuggestions {
            ForEach(search.results, id: \.selfIdentifier) { suggestion in
                Button {
                    searchText = suggestion.fullDisplayText
                    onPerformSearchCompletion(suggestion)
                    onDismissKeyboardOrSearch()
                } label: {
                    VStack(alignment: .leading) {
                        Text(suggestion.title)
                            .font(.body)
                        if !suggestion.subtitle.isEmpty {
                            Text(suggestion.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .onSubmit(of: .search) {
            onPerformSearchText(searchText)
            onDismissKeyboardOrSearch()
        }
        .navigationTitle("Map")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                PanelButton {
                    showingSheet = true
                    onDismissKeyboardOrSearch()
                }
            }
        }
        .toolbarBackground(Color.appNavBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .tint(Color.appToolbarTint)
        .ignoresSafeArea()
        .sheet(isPresented: $showingSheet) {
            SheetContent()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct SheetContent: View {
    @EnvironmentObject private var viewModel: PlaceViewModel
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Panel")
                    .font(.title2).bold()
                if viewModel.places.isEmpty {
                    Text("No places yet.")
                        .foregroundStyle(.secondary)
                } else {
                    List(viewModel.places) { place in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(place.name)
                                Text(place.locationText)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Circle()
                                .fill(pinColor(for: place.status))
                                .frame(width: 10, height: 10)
                        }
                    }
                    .listStyle(.plain)
                }
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("Places")
            .navigationBarTitleDisplayMode(.inline)
        }
        .tint(Color.appToolbarTint)
    }
    
    private func pinColor(for status: PlaceStatus) -> Color {
        switch status {
        case .wantToVisit: return .statusWishlist
        case .planning:    return .statusPlanning
        case .visited:     return .statusVisited
        }
    }
}

// Shared custom pin view (still used on iOS 17+ path)
private struct RingPin: View {
    let color: Color
    
    var body: some View {
        Image(systemName: "mappin.and.ellipse")
            .font(.system(size: 32, weight: .bold))
            .foregroundStyle(color)
            .accessibilityHidden(true)
    }
}

// iOS 17+ only: attach search focus binding when available
private struct SearchFocusModifier: ViewModifier {
    var isFocused: FocusState<Bool>.Binding
    
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.searchFocused(isFocused)
        } else {
            content
        }
    }
}

private extension MKLocalSearchCompletion {
    var fullDisplayText: String {
        if subtitle.isEmpty { return title }
        return "\(title), \(subtitle)"
    }
    var selfIdentifier: String { "\(title)|\(subtitle)" }
}

private struct ToolbarCircleButtonStyle: ButtonStyle {
    var diameter: CGFloat = 36
    var background: Color = Color.appToolbarTint
    var pressedBackground: Color = Color.appToolbarTint.opacity(0.85)
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: diameter, height: diameter)
            .background(
                Circle().fill(configuration.isPressed ? pressedBackground : background)
            )
            .contentShape(Circle())
    }
}

// MARK: - Extracted containers to reduce type-checking complexity

@available(iOS 17.0, *)
private struct MapContainer: View {
    @Binding var cameraPosition: MapCameraPosition
    let places: [Place]
    
    var body: some View {
        Map(position: $cameraPosition, interactionModes: [.pan, .zoom, .rotate]) {
            ForEach(places) { place in
                if let coord = place.coordinate {
                    Annotation("", coordinate: coord, anchor: .bottom) {
                        RingPin(color: pinColor(for: place.status))
                    }
                    .annotationTitles(.hidden)
                }
            }
        }
    }
    
    private func pinColor(for status: PlaceStatus) -> Color {
        switch status {
        case .wantToVisit: return .statusWishlist
        case .planning:    return .statusPlanning
        case .visited:     return .statusVisited
        }
    }
}

private struct GlobeContainer: View {
    @Binding var pins: [GlobeView.Pin]
    @Binding var focusCoordinate: CLLocationCoordinate2D?
    
    var body: some View {
        GlobeView(
            pins: $pins,
            focusCoordinate: $focusCoordinate,
            sphereRadius: 1.0,
            showsAtmosphere: true
        )
    }
}

// MARK: - Extracted small pieces to simplify MapScreen body

private struct PanelButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "line.3.horizontal")
                .imageScale(.large)
                .foregroundStyle(Color.dynamicWhite)
        }
        .buttonStyle(ToolbarCircleButtonStyle())
        .accessibilityLabel("Panel")
    }
}

private struct BackgroundMapSwitcher: View {
    @Binding var cameraPosition: MapCameraPosition
    @Binding var globePins: [GlobeView.Pin]
    @Binding var globeFocus: CLLocationCoordinate2D?
    let placesForMap: [Place]
    let pinsForGlobe: [GlobeView.Pin]
    
    var body: some View {
        Group {
            if #available(iOS 17.0, *) {
                MapContainer(cameraPosition: $cameraPosition, places: placesForMap)
                    .mapStyle(.standard) // removed equator/tropic lines
                    .mapControls {
                        MapCompass().hidden()
                        MapPitchToggle().hidden()
                        MapScaleView().hidden()
                    }
            } else {
                // Bind the computed pins into state to satisfy the UIViewRepresentable binding
                GlobeContainer(
                    pins: $globePins,
                    focusCoordinate: $globeFocus
                )
                .onAppear {
                    globePins = pinsForGlobe
                }
                .onChange(of: pinsForGlobe) { _, newPins in
                    globePins = newPins
                }
            }
        }
    }
}
