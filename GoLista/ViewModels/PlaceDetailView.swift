import SwiftUI

// MARK: - Temporary helpers and stubs used only in this file.
// TODO: Replace with your real helpers and models, then remove these stubs.

// Note: Theme colors and currency helpers are provided globally in Theme.swift and CurrencyFormatting.swift.
// Avoid redeclaring them here to prevent "Invalid redeclaration" errors.

private extension Double {
    func formattedCurrency(code: String, fractionDigits: Int = 0) -> String {
        let fmt = NumberFormatter()
        fmt.numberStyle = .currency
        fmt.currencyCode = code
        fmt.maximumFractionDigits = fractionDigits
        fmt.minimumFractionDigits = fractionDigits
        return fmt.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}

private enum StubStatus: String, CaseIterable {
    case wantToVisit = "Wishlist"
    case planning = "Planning"
    case visited = "Visited"
}

private enum StubCategory: String, CaseIterable {
    case city = "City"
    case festival = "Festival"
    case museum = "Museum"
    case other = "Other"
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
}

// MARK: - Reusable small views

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

private struct StarRatingView: View {
    let rating: Int
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .foregroundStyle(i <= rating ? Color.yellow : .secondary)
            }
        }
    }
}

private struct BudgetBar: View {
    let spent: Double
    let total: Double
    let currencyCode: String
    
    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(1.0, spent / total)
    }
    private var isOver: Bool {
        total > 0 && spent > total
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(spent.formattedCurrency(code: currencyCode, fractionDigits: 0))")
                Spacer()
                Text("\(total.formattedCurrency(code: currencyCode, fractionDigits: 0))")
            }
            .font(.footnote)
            
            GeometryReader { proxy in
                let fullWidth = proxy.size.width
                let barWidth = max(8, CGFloat(progress) * fullWidth)
                
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.secondary.opacity(0.15))
                        .frame(height: 8)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.appToolbarTint)
                        .frame(width: barWidth, height: 8)
                }
            }
            .frame(height: 8) // constrain GeometryReader to the bar height
            
            if isOver {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                    Text("Over")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
    }
}

// MARK: - Place Detail Screen

struct PlaceDetailView: View {
    // TODO: Replace StubPlace with your real Place and pass it in
    fileprivate var place: StubPlace
    
    @State private var showEditor = false
    
    var body: some View {
        ScrollView {
            header
            content
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationBarHidden(true)
    }
    
    private var header: some View {
        ZStack(alignment: .bottomLeading) {
            if let img = place.image {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 220)
                    .clipped()
            } else {
                Rectangle().fill(Color.gray.opacity(0.2))
                    .frame(height: 220)
            }
            LinearGradient(colors: [.black.opacity(0.0), .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
                .frame(height: 220)
            
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    TagPill(text: place.category.rawValue, color: .blue)
                    TagPill(text: place.status.rawValue, color: place.status == .planning ? .statusPlanning : (place.status == .visited ? .statusVisited : .statusWishlist))
                }
                Text(place.name)
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)
                Text(place.locationText)
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding()
        }
        .overlay(alignment: .topTrailing) {
            Button {
                showEditor = true
            } label: {
                Image(systemName: "pencil")
                    .padding(10)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .padding()
        }
    }
    
    private var content: some View {
        VStack(spacing: 16) {
            // Budget + Rating + Currency row styled like screenshot card
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Budget")
                        .font(.headline)
                    Spacer()
                    HStack(spacing: 8) {
                        StarRatingView(rating: place.rating)
                        Text(place.currencyCode)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                BudgetBar(spent: totalSpent, total: place.budget, currencyCode: place.currencyCode)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.cardBackground))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cardStroke.opacity(0.6), lineWidth: 1))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 4)
            .padding(.horizontal)
            
            // What you'll do grid
            VStack(alignment: .leading, spacing: 12) {
                Text("What you’ll do")
                    .font(.headline)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                    ActivityCard(icon: "airplane", title: "Ticket", amount: 70, code: place.currencyCode)
                    ActivityCard(icon: "bed.double", title: "Hotel", amount: 140, code: place.currencyCode)
                    ActivityCard(icon: "fork.knife", title: "Food/Drink", amount: 60, code: place.currencyCode)
                    ActivityCard(icon: "tram", title: "Taxi/Metro", amount: 20, code: place.currencyCode)
                    ActivityCard(icon: "building.columns", title: "Museum", amount: 20, code: place.currencyCode)
                    ActivityCard(icon: "ellipsis", title: "Other", amount: 0, code: place.currencyCode)
                }
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.cardBackground))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cardStroke.opacity(0.6), lineWidth: 1))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 4)
            .padding(.horizontal)
            
            // Planned Days card
            VStack(alignment: .leading, spacing: 12) {
                Text("Planned Days")
                    .font(.headline)
                ForEach(place.plannedDays, id: \.date) { day in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(day.date.formatted(date: .abbreviated, time: .omitted))
                            .font(.subheadline).bold()
                        ForEach(day.items) { it in
                            HStack {
                                Text(it.title)
                                Spacer()
                                Text(it.amount.formattedCurrency(code: it.currencyCode, fractionDigits: 0))
                            }
                            .font(.callout)
                        }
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
            .padding()
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.cardBackground))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.cardStroke.opacity(0.6), lineWidth: 1))
            .shadow(color: .black.opacity(0.04), radius: 8, y: 4)
            .padding(.horizontal)
        }
        .padding(.bottom, 24)
    }
    
    private var totalSpent: Double {
        place.plannedDays.flatMap { $0.items }.reduce(0) { $0 + $1.amount }
    }
    
    private struct ActivityCard: View {
        let icon: String
        let title: String
        let amount: Double
        let code: String
        var body: some View {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(.primary)
                Text(title).font(.subheadline)
                Text(amount.formattedCurrency(code: code, fractionDigits: 0))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 90)
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(UIColor.secondarySystemGroupedBackground)))
        }
    }
}

// MARK: - Quick demo preview
#Preview {
    NavigationView {
        PlaceDetailView(place: StubPlace(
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
        ))
    }
}
