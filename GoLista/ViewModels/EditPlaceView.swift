import SwiftUI
import PhotosUI

// MARK: - Temporary stubs used only in this file for the preview/demo.
// TODO: Replace with your real app models and remove these stubs.

private enum StubStatus: String, CaseIterable, Identifiable {
    case wantToVisit = "Wishlist"
    case planning = "Planning"
    case visited = "Visited"
    var id: String { rawValue }
}

private enum StubCategory: String, CaseIterable, Identifiable {
    case city = "City"
    case festival = "Festival"
    case museum = "Museum"
    case other = "Other"
    var id: String { rawValue }
}

private struct StubPlannedItem: Identifiable, Hashable {
    var id = UUID()
    var title: String
    var amount: Double
    var currencyCode: String
}

private struct StubChecklistItem: Identifiable {
    var id = UUID()
    var title: String
    var isDone: Bool = false
}

private struct StubPlace: Identifiable {
    var id = UUID()
    var name: String
    var locationText: String
    var category: StubCategory
    var status: StubStatus
    var rating: Int
    var budget: Double
    var currencyCode: String
    var image: UIImage?
    var plannedDays: [(date: Date, items: [StubPlannedItem])]
    var checklist: [StubChecklistItem] = []
}

// Small pill used in Details section (scoped to this file)
private struct TagPill: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(0.12))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}

// MARK: - Edit Place

struct EditPlaceView: View {
    // TODO: Replace StubPlace with your real Place model and pass a Binding<Place>
    @Binding fileprivate var place: StubPlace
    
    // Photo picker
    @State private var photosPickerItem: PhotosPickerItem?
    
    // Calendar month (simple)
    @State private var currentMonth: Date = Date()
    
    // New per-day quick add
    @State private var quickAddTitle: String = ""
    @State private var quickAddAmount: String = ""
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            headerBar
            ScrollView {
                VStack(spacing: 16) {
                    photoCard
                    basicInfoCard
                    detailsCard
                    calendarCard
                    // Moved Per-day Plans directly under Plan Days (Calendar)
                    perDayPlansCard
                    checklistCard
                    extraCard
                }
                .padding(.vertical, 16)
            }
            .background(Color(UIColor.systemGroupedBackground))
        }
        .onChange(of: photosPickerItem) { _, newValue in
            Task { await loadSelectedPhoto(newValue) }
        }
    }
    
    // MARK: Header
    private var headerBar: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.appToolbarTint.opacity(0.95))
                .frame(height: 64)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
            HStack {
                Text("Edit Place")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Button {
                    // TODO: Wire to PlaceViewModel.updatePlace(updatedPlace)
                    dismiss()
                } label: {
                    Text("Save")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.18)))
                }
            }
            .padding(.horizontal)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }
    
    // MARK: Photo
    private var photoCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                Label("Photo", systemImage: "photo")
                    .font(.headline)
                if let img = place.image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 180)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(UIColor.secondarySystemBackground))
                        .frame(height: 180)
                        .overlay(
                            Image(systemName: "photo.on.rectangle")
                                .imageScale(.large)
                                .foregroundStyle(.secondary)
                        )
                }
                PhotosPicker(selection: $photosPickerItem, matching: .images) {
                    Text("Choose Place Photo")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color(UIColor.tertiarySystemFill)))
                }
            }
        }
    }
    
    // MARK: Basic Info
    private var basicInfoCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                Label("Basic Info", systemImage: "info.circle")
                    .font(.headline)
                TextField("Name", text: $place.name)
                    .textFieldStyle(.roundedBorder)
                TextField("Location", text: $place.locationText)
                    .textFieldStyle(.roundedBorder)
            }
        }
    }
    
    // MARK: Details
    private var detailsCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Label("Details", systemImage: "slider.horizontal.3")
                    .font(.headline)
                
                // Rating
                HStack {
                    Text("Interest Level")
                    Spacer()
                    StarsEditor(rating: $place.rating)
                }
                
                // Budget + Currency
                HStack(spacing: 12) {
                    VStack(alignment: .leading) {
                        Text("Budget")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        TextField("0", text: Binding(
                            get: { place.budget == 0 ? "" : String(Int(place.budget)) },
                            set: { place.budget = Double($0.replacingOccurrences(of: ",", with: ".")) ?? 0 }
                        ))
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 120)
                    }
                    VStack(alignment: .leading) {
                        Text("Currency")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        HStack {
                            Text(Locale.current.localizedString(forCurrencyCode: place.currencyCode) ?? place.currencyCode)
                            Spacer()
                            Text(symbolForCurrency(code: place.currencyCode) ?? "")
                                .foregroundStyle(.secondary)
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color(UIColor.secondarySystemBackground)))
                    }
                }
                
                // Chips/pills (examples)
                HStack(spacing: 8) {
                    TagPill(text: "Spring", color: .blue)
                    TagPill(text: place.status.rawValue, color: place.status == .planning ? .statusPlanning : (place.status == .visited ? .statusVisited : .statusWishlist))
                    TagPill(text: place.category.rawValue, color: .purple)
                }
            }
        }
    }
    
    // MARK: Calendar
    private var calendarCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Plan Days (Calendar)", systemImage: "calendar")
                        .font(.headline)
                    Spacer()
                    Button {
                        withAnimation { currentMonth = Calendar.current.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth }
                    } label: { Image(systemName: "chevron.left") }
                    Button {
                        withAnimation { currentMonth = Calendar.current.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth }
                    } label: { Image(systemName: "chevron.right") }
                }
                monthGrid
            }
        }
    }
    
    private var monthGrid: some View {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: currentMonth)
        let firstOfMonth = cal.date(from: comps)!
        let range = cal.range(of: .day, in: .month, for: firstOfMonth)!
        let firstWeekday = cal.component(.weekday, from: firstOfMonth) // 1..7
        let leadingBlanks = (firstWeekday + 6) % 7
        
        return VStack(spacing: 8) {
            HStack {
                Text(currentMonth, format: .dateTime.month().year())
                    .font(.headline)
                Spacer()
            }
            HStack {
                ForEach(["MON","TUE","WED","THU","FRI","SAT","SUN"], id: \.self) { d in
                    Text(d).font(.caption2).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            let days = Array(repeating: "", count: leadingBlanks) + range.map { String($0) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(0..<days.count, id: \.self) { idx in
                    let label = days[idx]
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(label.isEmpty ? Color.clear : Color(UIColor.secondarySystemGroupedBackground))
                            .frame(height: 32)
                        Text(label)
                            .font(.caption)
                            .foregroundStyle(.primary)
                    }
                }
            }
        }
    }
    
    // MARK: Per-day Plans
    private var perDayPlansCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Label("Per-day Plans", systemImage: "list.bullet.rectangle")
                    .font(.headline)
                ForEach(place.plannedDays.indices, id: \.self) { i in
                    let day = place.plannedDays[i]
                    VStack(alignment: .leading, spacing: 6) {
                        Text(day.date.formatted(date: .abbreviated, time: .omitted)).bold().font(.subheadline)
                        ForEach(day.items) { item in
                            HStack {
                                Text(item.title)
                                Spacer()
                                Text(item.amount.formattedCurrency(code: item.currencyCode, fractionDigits: 0))
                                Button {
                                    // delete
                                    if let idx = place.plannedDays[i].items.firstIndex(of: item) {
                                        place.plannedDays[i].items.remove(at: idx)
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(.red)
                                }
                            }
                            .font(.callout)
                        }
                        HStack(spacing: 8) {
                            TextField("Quick Add", text: $quickAddTitle)
                                .textFieldStyle(.roundedBorder)
                            TextField("0", text: $quickAddAmount)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 80)
                            Button {
                                let amount = Double(quickAddAmount.replacingOccurrences(of: ",", with: ".")) ?? 0
                                guard !quickAddTitle.trimmingCharacters(in: .whitespaces).isEmpty, amount > 0 else { return }
                                place.plannedDays[i].items.append(StubPlannedItem(title: quickAddTitle, amount: amount, currencyCode: place.currencyCode))
                                quickAddTitle = ""; quickAddAmount = ""
                            } label: {
                                Text("Quick Add")
                            }
                        }
                        .padding(.top, 4)
                        HStack {
                            Spacer()
                            let total = day.items.reduce(0) { $0 + $1.amount }
                            Text("Day total: \(total.formattedCurrency(code: place.currencyCode, fractionDigits: 0))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
        }
    }
    
    // MARK: Checklist
    private var checklistCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Label("Checklist", systemImage: "checklist")
                    .font(.headline)
                ForEach($place.checklist) { $item in
                    HStack {
                        Button {
                            item.isDone.toggle()
                        } label: {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.isDone ? .green : .secondary)
                        }
                        TextField("Item", text: $item.title)
                    }
                }
                Button {
                    place.checklist.append(StubChecklistItem(title: "New item"))
                } label: {
                    Label("Add Checklist Item", systemImage: "plus.circle")
                }
            }
        }
    }
    
    // MARK: Extra (links/notes/documents)
    private var extraCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                Label("Extra", systemImage: "square.and.pencil")
                    .font(.headline)
                // Placeholders to mirror your screenshot
                Button { } label: { Label("Add Link", systemImage: "link") }
                Button { } label: { Label("Add Note", systemImage: "note.text") }
                Button { } label: { Label("Add Document", systemImage: "doc") }
                    .foregroundStyle(Color.appToolbarTint)
            }
        }
    }
    
    // MARK: Card wrapper
    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            content()
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.cardBackground))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cardStroke.opacity(0.6), lineWidth: 1))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 4)
        .padding(.horizontal)
    }
    
    // MARK: - Photo loading
    private func loadSelectedPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self),
           let ui = UIImage(data: data) {
            place.image = ui
        }
    }
}

// MARK: - Stars editor
private struct StarsEditor: View {
    @Binding var rating: Int
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .foregroundStyle(i <= rating ? Color.yellow : .secondary)
                    .onTapGesture { rating = i }
            }
        }
    }
}

// MARK: - Preview/demo
private struct DemoEditLauncher: View {
    @State private var place = StubPlace(
        name: "Venice",
        locationText: "Veneto, Italy",
        category: .city,
        status: .planning,
        rating: 4,
        budget: 500,
        currencyCode: "EUR",
        image: UIImage(named: "SampleHeader"),
        plannedDays: [
            (Date(timeIntervalSince1970: 1771459200), [
                StubPlannedItem(title: "Ticket", amount: 50, currencyCode: "EUR"),
                StubPlannedItem(title: "Hotel", amount: 80, currencyCode: "EUR"),
                StubPlannedItem(title: "Food/Drink", amount: 30, currencyCode: "EUR"),
                StubPlannedItem(title: "Taxi/Metro", amount: 50, currencyCode: "EUR"),
            ]),
            (Date(timeIntervalSince1970: 1771545600), [
                StubPlannedItem(title: "Hotel", amount: 100, currencyCode: "EUR"),
                StubPlannedItem(title: "Food/Drink", amount: 60, currencyCode: "EUR"),
                StubPlannedItem(title: "Taxi/Metro", amount: 30, currencyCode: "EUR"),
                StubPlannedItem(title: "Ticket", amount: 90, currencyCode: "EUR"),
            ])
        ]
    )
    @State private var show = true
    var body: some View {
        EditPlaceView(place: $place)
    }
}

#Preview {
    DemoEditLauncher()
}
