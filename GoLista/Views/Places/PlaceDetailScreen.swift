import SwiftUI

struct PlaceDetailScreen: View {
    @EnvironmentObject private var viewModel: PlaceViewModel
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    
    let placeID: UUID
    
    @State private var showingEdit = false
    @State private var showingDeleteConfirm = false
    @State private var showingAttachmentsPreviewURL: URL? = nil
    
    private var place: Place? {
        viewModel.places.first(where: { $0.id == placeID })
    }
    
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            
            if let place {
                ScrollView {
                    // Outer container that wraps the entire "Place box"
                    VStack(spacing: 16) {
                        heroHeader(for: place)
                            .cardHorizontalPadding()
                        
                        // Left-aligned tags row above Budget
                        TagsRow(place: place)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .cardHorizontalPadding()
                        
                        // Sections shown based on status
                        if shouldShowBudgetRating(for: place) {
                            budgetRatingCard(for: place)
                                .cardHorizontalPadding()
                        }
                        
                        if shouldShowWhatYouDo(for: place) {
                            whatYouDoCard(for: place)
                                .cardHorizontalPadding()
                        }
                        
                        if shouldShowDetails(for: place) {
                            detailsCard(for: place)
                                .cardHorizontalPadding()
                        }
                        
                        if shouldShowChecklist(for: place) {
                            checklistCard(for: place)
                                .cardHorizontalPadding()
                        }
                        
                        if shouldShowPlans(for: place) {
                            plansCard(for: place)
                                .cardHorizontalPadding()
                        }
                        
                        if shouldShowAttachments(for: place) {
                            attachmentsCard(for: place)
                                .cardHorizontalPadding()
                        }
                        
                        if shouldShowNotes(for: place) {
                            notesCard(for: place)
                                .cardHorizontalPadding()
                        }
                        
                        if shouldShowLinks(for: place) {
                            linksCard(for: place)
                                .cardHorizontalPadding()
                        }
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                    
                }
            } else {
                VStack(spacing: 12) {
                    Text("Place not found")
                        .font(.title3).bold()
                    Text("It may have been deleted.")
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
        }
        .navigationTitle(place?.name ?? "Place")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.appNavBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .tint(Color.appToolbarTint)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if place != nil {
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    Button {
                        showingEdit = true
                    } label: {
                        Image(systemName: "pencil")
                    }
                }
            }
        }
        .alert("Delete this place?", isPresented: $showingDeleteConfirm) {
            Button("Delete", role: .destructive) {
                viewModel.deletePlace(id: placeID)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
        .sheet(isPresented: $showingEdit) {
            NavigationStack {
                if let place {
                    EditPlaceScreen(place: place)
                        .environmentObject(viewModel)
                        .navigationTitle("Edit Place")
                        .navigationBarTitleDisplayMode(.inline)
                } else {
                    Text("Place not found")
                        .padding()
                }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .interactiveDismissDisabled(false)
        }
        .sheet(isPresented: .init(
            get: { showingAttachmentsPreviewURL != nil },
            set: { presented in if !presented { showingAttachmentsPreviewURL = nil } }
        )) {
            if let url = showingAttachmentsPreviewURL {
                QuickLookAttachmentView(url: url).ignoresSafeArea()
            }
        }
    }
    
    // MARK: - Visibility rules
    
    private func hasAnyDayPlanItems(_ place: Place) -> Bool {
        place.dayPlans.values.contains { !$0.isEmpty }
    }
    private func hasAnyPlannedDates(_ place: Place) -> Bool {
        !place.plannedDates.isEmpty
    }
    private func hasAnyChecklist(_ place: Place) -> Bool {
        !place.checklist.isEmpty
    }
    private func hasAnyAttachments(_ place: Place) -> Bool {
        !place.attachments.isEmpty
    }
    private func hasAnyNotes(_ place: Place) -> Bool {
        !place.notes.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.isEmpty
    }
    private func hasAnyLinks(_ place: Place) -> Bool {
        !place.links.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.isEmpty
    }
    
    // Wishlist: show Hero, Tags, Details, Notes, Links (hide the rest)
    // Planning: show everything planning-related if present + budget/rating + details, notes, links
    // Visited: show summary-oriented sections (budget/rating, what you do, attachments, details, notes, links)
    private func shouldShowBudgetRating(for place: Place) -> Bool {
        switch place.status {
        case .wantToVisit:
            return false
        case .planning, .visited:
            return true
        }
    }
    private func shouldShowWhatYouDo(for place: Place) -> Bool {
        switch place.status {
        case .wantToVisit:
            return false
        case .planning, .visited:
            return hasAnyDayPlanItems(place)
        }
    }
    private func shouldShowDetails(for place: Place) -> Bool {
        true // always show core details
    }
    private func shouldShowChecklist(for place: Place) -> Bool {
        switch place.status {
        case .wantToVisit:
            return false
        case .planning:
            return hasAnyChecklist(place)
        case .visited:
            return false
        }
    }
    private func shouldShowPlans(for place: Place) -> Bool {
        switch place.status {
        case .wantToVisit:
            return false
        case .planning:
            return hasAnyPlannedDates(place)
        case .visited:
            return false
        }
    }
    private func shouldShowAttachments(for place: Place) -> Bool {
        switch place.status {
        case .wantToVisit:
            return false
        case .planning, .visited:
            return hasAnyAttachments(place)
        }
    }
    private func shouldShowNotes(for place: Place) -> Bool {
        switch place.status {
        case .wantToVisit, .planning, .visited:
            return hasAnyNotes(place)
        }
    }
    private func shouldShowLinks(for place: Place) -> Bool {
        switch place.status {
        case .wantToVisit, .planning, .visited:
            return hasAnyLinks(place)
        }
    }
    
    // MARK: - Hero Header
    
    private func heroHeader(for place: Place) -> some View {
        ZStack(alignment: .bottomLeading) {
            Group {
                if let uiImage = place.image {
                    Image(uiImage: uiImage)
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
            .frame(height: 220)
            .frame(maxWidth: .infinity)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                // Status-colored thin stroke (outer) for hero
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(statusColor(for: place.status).opacity(0.95), lineWidth: 2)
                    .opacity(0.95)
            )
            .overlay(
                // Subtle inner stroke to keep definition
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.cardStroke.opacity(0.6), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 6)
            
            // Removed title overlay from the image to improve readability
            // Intentionally left empty overlay alignment
            Color.clear
        }
        .accessibilityElement(children: .combine)
    }
    
    private func chip(text: String, systemImage: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
            Text(text)
                .font(.subheadline).bold()
        }
        .foregroundStyle(colorScheme == .dark ? Color.appToolbarTint.opacity(0.95) : Color.appToolbarTint)
    }
    
    // MARK: - Budget + Rating
    
    private func budgetRatingCard(for place: Place) -> some View {
        SectionCard {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Budget")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    let spent = totalSpent(for: place)
                    let budget = place.budget
                    let over = spent > budget && budget > 0
                    
                    HStack(spacing: 8) {
                        Text(spent.formattedCurrency(code: place.currencyCode, fallbackCode: place.currencyCode, fractionDigits: 0, allowGrouping: true))
                            .font(.title3).bold()
                        Text("/")
                            .foregroundStyle(.secondary)
                        Text(budget.formattedCurrency(code: place.currencyCode, fallbackCode: place.currencyCode, fractionDigits: 0, allowGrouping: true))
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        if over {
                            Text("Over")
                                .font(.caption).bold()
                                .padding(.vertical, 2)
                                .padding(.horizontal, 6)
                                .background(Capsule().fill(Color.red))
                                .foregroundStyle(.white)
                        }
                    }
                    
                    GeometryReader { geo in
                        let width = geo.size.width
                        let ratio = budget > 0 ? min(max(spent / budget, 0), 1) : 0
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.secondary.opacity(0.2))
                            RoundedRectangle(cornerRadius: 6)
                                .fill(over ? Color.red : Color.appToolbarTint)
                                .frame(width: width * CGFloat(ratio))
                        }
                    }
                    .frame(height: 10)
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 6) {
                    Text("Rating")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    StarRating(value: .constant(place.rating), range: 1...5)
                        .allowsHitTesting(false)
                }
            }
        }
    }
    
    // MARK: - What you'll do (bucket grid)
    
    private struct Bucket: Hashable, Identifiable {
        let id: String
        let title: String
        let systemImage: String
        let color: Color
        init(_ title: String, systemImage: String, color: Color) {
            self.id = title; self.title = title; self.systemImage = systemImage; self.color = color
        }
    }
    private var buckets: [Bucket] {
        [
            Bucket("Ticket",     systemImage: "airplane",           color: .blue),
            Bucket("Hotel",      systemImage: "bed.double.fill",    color: .purple),
            Bucket("Food/Drink", systemImage: "fork.knife",         color: .orange),
            Bucket("Taxi/Metro", systemImage: "tram.fill",          color: .green),
            Bucket("Museum",     systemImage: "building.columns",   color: .pink),
            Bucket("Other",      systemImage: "ellipsis.circle",    color: .gray)
        ]
    }
    private func bucket(forTitle title: String) -> Bucket? {
        buckets.first { $0.title.caseInsensitiveCompare(title) == .orderedSame }
    }
    private func totalsByBucket(for place: Place) -> [(Bucket, Double)] {
        var sums: [String: Double] = [:]
        for items in place.dayPlans.values {
            for it in items {
                if let b = bucket(forTitle: it.title) {
                    sums[b.title, default: 0] += it.estimatedCost
                } else {
                    sums["Other", default: 0] += it.estimatedCost
                }
            }
        }
        return buckets.map { b in (b, sums[b.title] ?? 0) }
    }
    
    private func whatYouDoCard(for place: Place) -> some View {
        SectionCard {
            Label("You Paid!", systemImage: "banknote")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            let rows = totalsByBucket(for: place)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(rows, id: \.0.id) { row in
                    ActivityCard(icon: row.0.systemImage,
                                 title: row.0.title,
                                 amount: row.1,
                                 code: place.currencyCode,
                                 accent: row.0.color)
                }
            }
        }
    }
    
    private struct ActivityCard: View {
        let icon: String
        let title: String
        let amount: Double
        let code: String
        let accent: Color
        var body: some View {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(accent)
                Text(title).font(.subheadline)
                Text(amount.formattedCurrency(code: code, fallbackCode: code, fractionDigits: 0, allowGrouping: true))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 90)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(UIColor.secondarySystemGroupedBackground)))
        }
    }
    
    private func totalSpent(for place: Place) -> Double {
        place.dayPlans.values.reduce(0.0) { sum, items in
            sum + items.reduce(0.0) { $0 + $1.estimatedCost }
        }
    }
    
    // MARK: - Cards
    
    private func detailsCard(for place: Place) -> some View {
        SectionCard {
            Label("Details", systemImage: "slider.horizontal.3")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)

            VStack(alignment: .leading, spacing: 8) {
                Text("Location: \(place.locationText)")
                Text("Type: \(place.category.rawValue)")
                Text("Season: \(place.season)")
                Text("Currency: \(place.currencyCode)")
                Text("Status: \(place.status.displayName)")
            }
            .font(.body)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func checklistCard(for place: Place) -> some View {
        SectionCard {
            Label("Checklist", systemImage: "checklist")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            if place.checklist.isEmpty {
                Text("No checklist items.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(place.checklist) { item in
                    Button {
                        toggleChecklistItem(placeID: place.id, itemID: item.id)
                    } label: {
                        HStack {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.isDone ? Color.appToolbarTint : .secondary)
                            Text(item.title)
                                .foregroundStyle(.primary)
                            Spacer()
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private func plansCard(for place: Place) -> some View {
        SectionCard {
            Label("Planned Days", systemImage: "calendar")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            if place.plannedDates.isEmpty {
                Text("No planned days yet.")
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(sortedDates(place.plannedDates), id: \.self) { comps in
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
    
    private func attachmentsCard(for place: Place) -> some View {
        SectionCard {
            Label("Attachments", systemImage: "doc")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)

            if place.attachments.isEmpty {
                Text("No attachments.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(place.attachments) { att in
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
                                showingAttachmentsPreviewURL = viewModel.absoluteURL(for: att)
                            } label: {
                                Image(systemName: "eye")
                            }
                            .buttonStyle(.plain)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func notesCard(for place: Place) -> some View {
        SectionCard {
            Label("Notes", systemImage: "note.text")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)

            if place.notes.isEmpty {
                Text("No notes.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(place.notes.indices, id: \.self) { idx in
                        Text("• " + place.notes[idx])
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func linksCard(for place: Place) -> some View {
        SectionCard {
            Label("Links", systemImage: "link")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)

            if place.links.isEmpty {
                Text("No links.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(place.links, id: \.self) { link in
                        if let url = URL(string: link) {
                            Link(destination: url) {
                                Text(link).underline()
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        } else {
                            Text(link)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    
    // MARK: - Helpers
    
    private func sortedDates(_ dates: Set<DateComponents>) -> [DateComponents] {
        dates.sorted { a, b in
            guard
                let d0 = Calendar.current.date(from: a),
                let d1 = Calendar.current.date(from: b)
            else { return false }
            return d0 < d1
        }
    }
    
    private func statusColor(for status: PlaceStatus) -> Color {
        switch status {
        case .wantToVisit: return .statusWishlist
        case .planning:    return .statusPlanning
        case .visited:     return .statusVisited
        }
    }
    
    // Toggle helper: mutate the checklist and persist via view model
    private func toggleChecklistItem(placeID: UUID, itemID: UUID) {
        guard let idx = viewModel.places.firstIndex(where: { $0.id == placeID }) else { return }
        var updated = viewModel.places[idx]
        if let itemIdx = updated.checklist.firstIndex(where: { $0.id == itemID }) {
            updated.checklist[itemIdx].isDone.toggle()
            viewModel.updatePlace(updated)
        }
    }
}

// Reuse the glass card style used elsewhere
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

// Consistent card horizontal inset
private extension View {
    func cardHorizontalPadding(_ amount: CGFloat = 16) -> some View {
        self.padding(.horizontal, amount)
    }
}

// MARK: - Tags Row placed above Budget
private struct TagsRow: View {
    @Environment(\.colorScheme) private var colorScheme
    let place: Place
    
    var body: some View {
        HStack(spacing: 8) {
            chip(text: place.category.rawValue, systemImage: "tag.fill")
            chip(text: place.status.displayName, systemImage: "heart.fill")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .stroke(Color.cardStroke.opacity(colorScheme == .dark ? 0.45 : 0.6), lineWidth: 1)
        )
    }
    
    private func chip(text: String, systemImage: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
            Text(text)
                .font(.subheadline).bold()
        }
        .foregroundStyle(colorScheme == .dark ? Color.appToolbarTint.opacity(0.95) : Color.appToolbarTint)
    }
}

