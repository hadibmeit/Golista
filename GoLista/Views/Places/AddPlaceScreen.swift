import SwiftUI
import Foundation
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct AddPlaceScreen: View {
    @EnvironmentObject var viewModel: PlaceViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    
    // Top-level status/category selector (Wishlist, Planning, Visited)
    @State private var status: PlaceStatus = .wantToVisit
    
    // Editable state for a new place
    @State private var name: String = ""
    @State private var location: String = ""
    @State private var category: PlaceCategory = .city
    @State private var rating: Int = 3
    @State private var budgetText: String = ""
    @State private var season: String = "Summer"
    @State private var notes: [String] = [""]
    @State private var links: [String] = [""]
    @State private var currencyCode: String = "EUR"
    
    @State private var plannedDates: Set<DateComponents> = []
    @State private var dayPlans: [DateComponents: [PlannedItem]] = [:]
    // Seed with requested default checklist items
    @State private var checklist: [ChecklistItem] = [
        ChecklistItem(title: "Passport & ID"),
        ChecklistItem(title: "Phone & Charger"),
        ChecklistItem(title: "Cash & Cards"),
        ChecklistItem(title: "Check-in Tickets"),
        ChecklistItem(title: "Medications"),
        ChecklistItem(title: "Travel Insurance"),
        ChecklistItem(title: "Accommodation Details"),
        ChecklistItem(title: "Itinerary & Addresses")
    ]
    
    // Attachments
    @State private var attachments: [PlaceAttachment] = []
    @State private var showDocumentPicker = false
    @State private var previewURL: URL? = nil
    
    // Photo editing (mandatory for all three flows per spec)
    @State private var placePhotoItem: PhotosPickerItem?
    @State private var placePhotoData: Data?
    
    // Currency picker
    @State private var isCurrencyPickerPresented = false
    
    // Delete confirmations (alerts)
    @State private var pendingChecklistDeleteIndex: Int? = nil
    @State private var showingChecklistDeleteAlert = false
    @State private var pendingAttachmentID: UUID? = nil
    @State private var showingAttachmentDeleteAlert = false
    
    private var seasons = ["Spring", "Summer", "Fall", "Winter"]
    
    private var currencySymbol: String {
        symbolForCurrency(code: currencyCode) ?? "¤"
    }
    
    private var currencyDisplayName: String {
        let name = Locale.current.localizedString(forCurrencyCode: currencyCode) ?? currencyCode
        let symbol = symbolForCurrency(code: currencyCode) ?? currencyCode
        return "\(name) (\(symbol))"
    }
    
    private var availableCurrencyCodes: [String] {
        let codes = Locale.commonISOCurrencyCodes
        return codes.sorted { lhs, rhs in
            let ln = Locale.current.localizedString(forCurrencyCode: lhs) ?? lhs
            let rn = Locale.current.localizedString(forCurrencyCode: rhs) ?? rhs
            return ln.localizedCaseInsensitiveCompare(rn) == .orderedAscending
        }
    }
    
    // Validation: required fields
    private var isPhotoProvided: Bool { placePhotoData != nil }
    private var isNameProvided: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var isLocationProvided: Bool { !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var canSubmit: Bool {
        // Photo required for all three categories per spec; also require name and location
        return isPhotoProvided && isNameProvided && isLocationProvided
    }
    
    // Previously-added Planning content for this place (used for Visited)
    private var planningMatch: Place? {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedLoc = location.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmedName.isEmpty, !trimmedLoc.isEmpty else { return nil }
        
        return viewModel.places.first { place in
            guard place.status == .planning else { return false }
            let normalizedName = place.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let normalizedLoc = place.locationText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return normalizedName == trimmedName && normalizedLoc == trimmedLoc
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // 1) Initial Display: Status/Category selector FIRST
                statusSelectorCard
                
                // For all categories, the exact ordered fields begin here:
                // Name -> Location -> Type -> Photo (mandatory) -> Interest Level -> Best Season
                basicInfoCard
                photoCard // tappable in both cases; removes separate button
                detailsCard_base // Interest Level + Best Season (+ Budget/Currency when Planning)
                
                // 2) Wishlist: hide calendar, per-day plan, checklist, links/notes/docs
                if status == .planning {
                    // 4) Planning extras in order: Calendar -> Per-day Plans -> Checklist -> Links/Notes/Documents
                    calendarCard
                    perDayPlansCard
                    checklistCard
                    extraCard
                } else if status == .visited {
                    // 3) Visited: also display previously-added Links/Notes/Documents
                    visitedExtrasIfAvailable
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(KeyboardDismissTapArea())
        .scrollDismissesKeyboard(.interactively)
        .onDisappear {
            #if canImport(UIKit)
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            #endif
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Add Place")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.appNavBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .tint(Color.toolbarItemTint)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button { addPlace() } label: {
                    Text("Add")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.toolbarTextDarkPurple)
                }
                .disabled(!canSubmit)
            }
        }
        .sheet(isPresented: .init(
            get: { previewURL != nil },
            set: { presented in if !presented { previewURL = nil } }
        )) {
            if let url = previewURL {
                QuickLookAttachmentView(url: url).ignoresSafeArea()
            }
        }
        .sheet(isPresented: $showDocumentPicker) {
            DocumentPicker { urls in
                let imported = viewModel.importDocuments(urls: urls)
                attachments.append(contentsOf: imported)
            }
        }
        .alert("Delete this checklist item?", isPresented: $showingChecklistDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let idx = pendingChecklistDeleteIndex, checklist.indices.contains(idx) {
                    checklist.remove(at: idx)
                }
                pendingChecklistDeleteIndex = nil
            }
            Button("Cancel", role: .cancel) {
                pendingChecklistDeleteIndex = nil
            }
        }
        .alert("Delete this document?", isPresented: $showingAttachmentDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let id = pendingAttachmentID, let att = attachments.first(where: { $0.id == id }) {
                    viewModel.deleteAttachmentFile(relativePath: att.relativePath)
                    attachments.removeAll { $0.id == id }
                }
                pendingAttachmentID = nil
            }
            Button("Cancel", role: .cancel) {
                pendingAttachmentID = nil
            }
        }
        .onChange(of: status) {
            // When switching categories, enforce dynamic rules:
            // - For Wishlist/Visited: clear calendar/per-day plan/checklist UI if present
            if status != .planning {
                plannedDates.removeAll()
                dayPlans.removeAll()
                checklist = checklist // keep, but it won’t be shown
            }
            // - For Visited: attempt to pull planning content if name/location match
            if status == .visited, let p = planningMatch {
                // Don’t overwrite what the user already typed unless still empty
                if links == [""] || links.isEmpty { links = p.links.isEmpty ? [""] : p.links }
                if notes == [""] || notes.isEmpty { notes = p.notes.isEmpty ? [""] : p.notes }
                if attachments.isEmpty { attachments = p.attachments }
            }
        }
        .onChange(of: placePhotoItem) {
            if #unavailable(iOS 17.0) {
                Task { await loadPlacePhotoData(placePhotoItem) }
            }
        }
        .onChange(of: placePhotoItem) { _, newItem in
            if #available(iOS 17.0, *) {
                Task { await loadPlacePhotoData(newItem) }
            }
        }
    }
    
    // MARK: - Cards
    
    private var statusSelectorCard: some View {
        SectionCard {
            Label("Status", systemImage: "heart.fill")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            Picker("Status", selection: $status) {
                ForEach(PlaceStatus.allCases) { s in
                    Text(s.displayName).tag(s)
                }
            }
            .pickerStyle(.segmented)
            .tint(Color.appToolbarTint)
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
                TextField("Location", text: $location)
                    .textInputAutocapitalization(.words)
                    .disableAutocorrection(true)
                
                Picker("Type", selection: $category) {
                    ForEach(PlaceCategory.allCases) { c in
                        Text(c.rawValue).tag(c)
                    }
                }
                .pickerStyle(.menu)
                .tint(Color.appToolbarTint)
            }
        }
    }
    
    private var photoCard: some View {
        SectionCard {
            Label("Photo (required)", systemImage: "photo")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            Group {
                if let data = placePhotoData, let ui = UIImage(data: data) {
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
            
            PhotosPicker(selection: $placePhotoItem, matching: .images) {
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
    
    private var detailsCard_base: some View {
        SectionCard {
            Label("Details", systemImage: "slider.horizontal.3")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            // Rating
            HStack {
                Text("Interest Level")
                Spacer()
                StarRating(value: $rating, range: 1...5)
            }
            
            // Season
            VStack(alignment: .leading) {
                Text("Best Season")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Picker("Best Season", selection: $season) {
                    ForEach(seasons, id: \.self) { s in
                        Text(s).tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .tint(Color.appToolbarTint)
            }
            
            if status == .planning {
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
                        Button {
                            isCurrencyPickerPresented = true
                        } label: {
                            HStack {
                                Text(currencyDisplayName)
                                Spacer()
                                Text(currencySymbol)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.cardBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.cardStroke.opacity(colorScheme == .dark ? 0.45 : 0.6), lineWidth: 1)
                            )
                        }
                        .sheet(isPresented: $isCurrencyPickerPresented) {
                            CurrencyPickerView(selectedCode: $currencyCode, codes: availableCurrencyCodes)
                        }
                    }
                }
            }
        }
    }
    
    private var calendarCard: some View {
        SectionCard {
            Label("Plan Days (Calendar)", systemImage: "calendar")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            MonthToggleGrid(selectedDates: $plannedDates)
        }
    }
    
    private var perDayPlansCard: some View {
        SectionCard {
            Label("Per-day Plans", systemImage: "list.bullet.rectangle")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            PerDayPlansSection(
                plannedDates: plannedDates,
                dayPlans: $dayPlans,
                currencySymbol: currencySymbol,
                addItem: { comps in
                    var items = dayPlans[comps] ?? []
                    items.append(PlannedItem(title: "", estimatedCost: 0))
                    dayPlans[comps] = items
                },
                updateItemTitle: { comps, id, newTitle in
                    guard var items = dayPlans[comps], let idx = items.firstIndex(where: { $0.id == id }) else { return }
                    items[idx].title = newTitle
                    dayPlans[comps] = items
                },
                updateItemCost: { comps, id, newCost in
                    guard var items = dayPlans[comps], let idx = items.firstIndex(where: { $0.id == id }) else { return }
                    items[idx].estimatedCost = newCost
                    dayPlans[comps] = items
                },
                deleteItem: { comps, id in
                    guard var items = dayPlans[comps] else { return }
                    items.removeAll { $0.id == id }
                    dayPlans[comps] = items
                },
                addTemplatedItem: { comps, title, defaultCost in
                    var items = dayPlans[comps] ?? []
                    items.append(PlannedItem(title: title, estimatedCost: defaultCost))
                    dayPlans[comps] = items
                }
            )
        }
    }
    
    private var checklistCard: some View {
        SectionCard {
            Label("Checklist", systemImage: "checklist")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            ForEach(checklist.indices, id: \.self) { idx in
                HStack {
                    Button {
                        checklist[idx].isDone.toggle()
                    } label: {
                        Image(systemName: checklist[idx].isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(checklist[idx].isDone ? Color.appToolbarTint : .secondary)
                    }
                    .buttonStyle(.plain)
                    
                    TextField("Item", text: Binding(
                        get: { checklist[idx].title },
                        set: { checklist[idx].title = $0 }
                    ))
                    
                    Spacer()
                    
                    Button(role: .destructive) {
                        pendingChecklistDeleteIndex = idx
                        showingChecklistDeleteAlert = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                }
            }
            Button {
                checklist.append(ChecklistItem(title: "New item"))
            } label: {
                Label("Add Checklist Item", systemImage: "plus.circle")
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.appToolbarTint)
        }
    }
    
    private var extraCard: some View {
        SectionCard {
            Label("Links, Notes & Documents", systemImage: "square.and.pencil")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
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
            
            Divider().opacity(0.5)
            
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
            
            Divider().opacity(0.5)
            
            // Attachments
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Documents").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        showDocumentPicker = true
                    } label: {
                        Label("Import", systemImage: "doc.badge.plus")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.appToolbarTint)
                }
                
                if attachments.isEmpty {
                    Text("No documents attached.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(attachments) { att in
                        HStack {
                            Image(systemName: "doc.text")
                            VStack(alignment: .leading, spacing: 2) {
                                Text(att.fileName)
                                if let size = att.fileSize {
                                    Text(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Button {
                                let url = viewModel.absoluteURL(for: att)
                                previewURL = url
                            } label: {
                                Image(systemName: "eye")
                            }
                            .buttonStyle(.plain)
                            Button(role: .destructive) {
                                pendingAttachmentID = att.id
                                showingAttachmentDeleteAlert = true
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.red)
                        }
                    }
                }
            }
        }
    }
    
    private var visitedExtrasIfAvailable: some View {
        SectionCard {
            Label("Extras", systemImage: "square.and.pencil")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            if !(notes.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }).isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Notes").font(.subheadline).foregroundStyle(.secondary)
                    ForEach(notes.indices, id: \.self) { i in
                        let t = notes[i].trimmingCharacters(in: .whitespacesAndNewlines)
                        if !t.isEmpty { Text("• " + t) }
                    }
                }
            }
            
            if !(links.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }).isEmpty {
                Divider().opacity(0.5)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Links").font(.subheadline).foregroundStyle(.secondary)
                    ForEach(links.indices, id: \.self) { i in
                        let t = links[i].trimmingCharacters(in: .whitespacesAndNewlines)
                        if !t.isEmpty {
                            if let url = URL(string: t) {
                                Link(t, destination: url)
                            } else {
                                Text(t)
                            }
                        }
                    }
                }
            }
            
            if !attachments.isEmpty {
                Divider().opacity(0.5)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Documents").font(.subheadline).foregroundStyle(.secondary)
                    ForEach(attachments) { att in
                        HStack {
                            Image(systemName: "doc.text")
                            Text(att.fileName)
                            Spacer()
                            Button {
                                previewURL = viewModel.absoluteURL(for: att)
                            } label: {
                                Image(systemName: "eye")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Actions
    
    private func addPlace() {
        // Sanitize inputs
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLocation = location.trimmingCharacters(in: .whitespacesAndNewlines)
        let sanitizedNotes = notes.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let sanitizedLinks = links.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let budgetValue: Double = {
            let raw = budgetText.replacingOccurrences(of: ",", with: ".")
            return Double(raw) ?? 0
        }()
        
        let place = Place(
            name: trimmedName,
            locationText: trimmedLocation,
            category: category,
            rating: rating,
            budget: budgetValue,
            season: season,
            notes: sanitizedNotes,
            links: sanitizedLinks,
            status: status,
            currencyCode: currencyCode,
            plannedDates: plannedDates,
            dayPlans: dayPlans,
            expenses: [],
            checklist: checklist,
            attachments: attachments,
            imageData: placePhotoData,
            coordinate: nil
        )
        viewModel.addPlace(place)
        dismiss()
    }
    
    private func loadPlacePhotoData(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self) {
            await MainActor.run {
                self.placePhotoData = data
            }
        }
    }
}

// MARK: - Small helpers used in this file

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

// Simple month grid that toggles DateComponents(day) in plannedDates
private struct MonthToggleGrid: View {
    @Binding var selectedDates: Set<DateComponents>
    @State private var currentMonth: Date = Date()
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(currentMonth, format: .dateTime.month().year())
                    .font(.headline)
                Spacer()
                Button {
                    withAnimation {
                        currentMonth = Calendar.current.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth
                    }
                } label: { Image(systemName: "chevron.left") }
                Button {
                    withAnimation {
                        currentMonth = Calendar.current.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth
                    }
                } label: { Image(systemName: "chevron.right") }
            }
            HStack {
                ForEach(["MON","TUE","WED","THU","FRI","SAT","SUN"], id: \.self) { d in
                    Text(d).font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            let cal = Calendar.current
            let comps = cal.dateComponents([.year, .month], from: currentMonth)
            let firstOfMonth = cal.date(from: comps)!
            let range = cal.range(of: .day, in: .month, for: firstOfMonth)!
            let firstWeekday = cal.component(.weekday, from: firstOfMonth) // 1..7 (Sun=1)
            let leadingBlanks = (firstWeekday + 5) % 7 // shift so Monday first
            let days = Array(repeating: 0, count: leadingBlanks) + range.map { $0 }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(0..<days.count, id: \.self) { idx in
                    let day = days[idx]
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(day == 0 ? Color.clear : Color(UIColor.secondarySystemGroupedBackground))
                            .frame(height: 32)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(isSelected(day: day, monthComps: comps) ? Color.appToolbarTint : Color.clear, lineWidth: 2)
                            )
                        Text(day == 0 ? "" : String(day))
                            .font(.caption)
                            .foregroundStyle(.primary)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        guard day != 0 else { return }
                        var dc = DateComponents()
                        dc.year = comps.year
                        dc.month = comps.month
                        dc.day = day
                        if selectedDates.contains(dc) {
                            selectedDates.remove(dc)
                        } else {
                            selectedDates.insert(dc)
                        }
                    }
                }
            }
        }
    }
    
    private func isSelected(day: Int, monthComps: DateComponents) -> Bool {
        guard day != 0 else { return false }
        var dc = DateComponents()
        dc.year = monthComps.year
        dc.month = monthComps.month
        dc.day = day
        return selectedDates.contains(dc)
    }
}

// MARK: - Local DocumentPicker

private struct DocumentPicker: UIViewControllerRepresentable {
    var completion: ([URL]) -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion)
    }
    
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let completion: ([URL]) -> Void
        init(completion: @escaping ([URL]) -> Void) {
            self.completion = completion
        }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            completion(urls)
        }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            completion([])
        }
    }
}
