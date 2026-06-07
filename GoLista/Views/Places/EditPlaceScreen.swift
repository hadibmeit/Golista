import SwiftUI
import PhotosUI

struct EditPlaceScreen: View {
    @EnvironmentObject private var viewModel: PlaceViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    // Original place to edit
    let place: Place
    
    // Editable state
    @State private var name: String
    @State private var locationText: String
    @State private var category: PlaceCategory
    @State private var status: PlaceStatus
    @State private var rating: Int
    @State private var budgetText: String
    @State private var season: String
    @State private var currencyCode: String
    @State private var notes: [String]
    @State private var links: [String]
    @State private var imageData: Data?
    
    // Photo picker
    @State private var photoItem: PhotosPickerItem?
    
    init(place: Place) {
        self.place = place
        // Seed @State from incoming place
        _name = State(initialValue: place.name)
        _locationText = State(initialValue: place.locationText)
        _category = State(initialValue: place.category)
        _status = State(initialValue: place.status)
        _rating = State(initialValue: place.rating)
        _budgetText = State(initialValue: place.budget == 0 ? "" : String(Int(place.budget)))
        _season = State(initialValue: place.season)
        _currencyCode = State(initialValue: place.currencyCode)
        _notes = State(initialValue: place.notes.isEmpty ? [""] : place.notes)
        _links = State(initialValue: place.links.isEmpty ? [""] : place.links)
        _imageData = State(initialValue: place.imageData)
    }
    
    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !locationText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var availableCurrencyCodes: [String] {
        let codes = Locale.commonISOCurrencyCodes
        return codes.sorted { lhs, rhs in
            let ln = Locale.current.localizedString(forCurrencyCode: lhs) ?? lhs
            let rn = Locale.current.localizedString(forCurrencyCode: rhs) ?? rhs
            return ln.localizedCaseInsensitiveCompare(rn) == .orderedAscending
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                photoCard
                basicInfoCard
                detailsCard
                // When the user sets status to Visited, show the previously added planning info
                if status == .visited {
                    planningSummaryCard
                    checklistSummaryCard
                }
                extrasCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Edit Place")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.appNavBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .tint(Color.appToolbarTint)
        .toolbar {
            // Removed Cancel button per request
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(!canSave)
                    .foregroundStyle(Color.toolbarTextDarkPurple)
                    .fontWeight(.semibold)
            }
        }
        .onChange(of: photoItem) { _, newItem in
            // Use a single onChange overload to avoid the iOS 17 deprecation.
            if #available(iOS 17.0, *) {
                loadPhotoData(from: newItem)
            } else {
                loadPhotoData(from: newItem)
            }
        }
    }
    
    // MARK: - Sections
    
    private var photoCard: some View {
        SectionCard {
            Label("Photo", systemImage: "photo")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            Group {
                if let data = imageData, let ui = UIImage(data: data) {
                    Image(uiImage: ui)
                        .resizable()
                        .scaledToFill()
                } else {
                    Rectangle()
                        .fill(Color.secondary.opacity(colorScheme == .dark ? 0.2 : 0.1))
                        .overlay(
                            Image(systemName: "photo")
                                .imageScale(.large)
                                .foregroundStyle(.secondary)
                        )
                }
            }
            .frame(height: 180)
            .frame(maxWidth: .infinity)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            
            PhotosPicker(selection: $photoItem, matching: .images) {
                Text("Choose Photo")
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.cardBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.cardStroke.opacity(colorScheme == .dark ? 0.45 : 0.6), lineWidth: 1)
                    )
            }
        }
    }
    
    private var basicInfoCard: some View {
        SectionCard {
            Label("Basic Info", systemImage: "info.circle")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            VStack(spacing: 10) {
                TextField("Name", text: $name)
                    .textInputAutocapitalization(.words)
                    .disableAutocorrection(true)
                TextField("Location", text: $locationText)
                    .textInputAutocapitalization(.words)
                    .disableAutocorrection(true)
            }
        }
    }
    
    private var detailsCard: some View {
        SectionCard {
            Label("Details", systemImage: "slider.horizontal.3")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            // Category
            Picker("Category", selection: $category) {
                ForEach(PlaceCategory.allCases) { c in
                    Text(c.rawValue).tag(c)
                }
            }
            .pickerStyle(.menu)
            .tint(Color.appToolbarTint)
            
            // Status
            Picker("Status", selection: $status) {
                ForEach(PlaceStatus.allCases) { s in
                    Text(s.displayName).tag(s)
                }
            }
            .pickerStyle(.segmented)
            .tint(Color.appToolbarTint)
            
            // Rating
            HStack {
                Text("Rating")
                Spacer()
                StarRating(value: $rating, range: 1...5)
            }
            
            // Budget + Currency
            HStack(spacing: 12) {
                VStack(alignment: .leading) {
                    Text("Budget")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    TextField("0", text: $budgetText)
                        .keyboardType(.numberPad)
                }
                VStack(alignment: .leading) {
                    Text("Currency")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Picker("Currency", selection: $currencyCode) {
                        ForEach(availableCurrencyCodes, id: \.self) { code in
                            let name = Locale.current.localizedString(forCurrencyCode: code) ?? code
                            Text("\(name) (\(code))").tag(code)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Color.appToolbarTint)
                }
            }
            
            // Season
            VStack(alignment: .leading) {
                Text("Season")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                TextField("e.g. Spring, Summer", text: $season)
            }
        }
    }
    
    // Read-only summaries of planning data when marking as Visited
    private var planningSummaryCard: some View {
        SectionCard {
            Label("Planning Summary", systemImage: "calendar")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            if place.plannedDates.isEmpty {
                Text("No planned days were added.")
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(sortedDates(Array(place.plannedDates)), id: \.self) { comps in
                        if let date = Calendar.current.date(from: comps) {
                            Text(date.formatted(date: .abbreviated, time: .omitted))
                                .font(.subheadline).bold()
                        } else {
                            Text("Planned Day").font(.subheadline).bold()
                        }
                        let items = place.dayPlans[comps] ?? []
                        if items.isEmpty {
                            Text("No items").foregroundStyle(.secondary)
                        } else {
                            ForEach(items) { it in
                                HStack {
                                    Text(it.title.isEmpty ? "Untitled" : it.title)
                                    Spacer()
                                    Text(it.estimatedCost.formattedCurrency(code: place.currencyCode, fallbackCode: place.currencyCode, fractionDigits: 0, allowGrouping: true))
                                        .foregroundStyle(.secondary)
                                }
                                .font(.body)
                            }
                        }
                        Divider()
                    }
                }
            }
        }
    }
    
    private var checklistSummaryCard: some View {
        SectionCard {
            Label("Checklist Summary", systemImage: "checklist")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            if place.checklist.isEmpty {
                Text("No checklist items.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(place.checklist) { item in
                    HStack {
                        Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isDone ? Color.appToolbarTint : .secondary)
                        Text(item.title)
                        Spacer()
                    }
                    .font(.body)
                }
            }
        }
    }
    
    private var extrasCard: some View {
        SectionCard {
            Label("Notes & Links", systemImage: "square.and.pencil")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            // Notes
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Notes").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        notes.append("")
                    } label: {
                        Label("Add Note", systemImage: "plus.circle")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.appToolbarTint)
                }
                ForEach(notes.indices, id: \.self) { idx in
                    HStack(spacing: 8) {
                        TextField("Note", text: Binding(
                            get: { notes[idx] },
                            set: { notes[idx] = $0 }
                        ))
                        Button {
                            notes.remove(at: idx)
                        } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            
            Divider()
                .opacity(0.5)
            
            // Links
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Links").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        links.append("")
                    } label: {
                        Label("Add Link", systemImage: "plus.circle")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.appToolbarTint)
                }
                ForEach(links.indices, id: \.self) { idx in
                    HStack(spacing: 8) {
                        TextField("https://example.com", text: Binding(
                            get: { links[idx] },
                            set: { links[idx] = $0 }
                        ))
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled(true)
                        Button {
                            links.remove(at: idx)
                        } label: {
                            Image(systemName: "trash")
                                .foregroundStyle(.red)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func save() {
        // Sanitize inputs
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLocation = locationText.trimmingCharacters(in: .whitespacesAndNewlines)
        let sanitizedNotes = notes.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let sanitizedLinks = links.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let budgetValue: Double = {
            let raw = budgetText.replacingOccurrences(of: ",", with: ".")
            return Double(raw) ?? 0
        }()
        
        var updated = place
        updated.name = trimmedName
        updated.locationText = trimmedLocation
        updated.category = category
        updated.status = status
        updated.rating = rating
        updated.budget = budgetValue
        updated.season = season
        updated.currencyCode = currencyCode
        updated.notes = sanitizedNotes
        updated.links = sanitizedLinks
        updated.imageData = imageData
        
        viewModel.updatePlace(updated)
        dismiss()
    }
    
    private func loadPhotoData(from item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self) {
                await MainActor.run {
                    self.imageData = data
                }
            }
        }
    }
    
    // MARK: - Helpers used by summaries
    
    private func sortedDates(_ dates: [DateComponents]) -> [DateComponents] {
        dates.sorted { a, b in
            guard
                let d0 = Calendar.current.date(from: a),
                let d1 = Calendar.current.date(from: b)
            else { return false }
            return d0 < d1
        }
    }
}

// MARK: - Local SectionCard for this screen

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
