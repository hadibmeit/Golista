import SwiftUI
import Charts

struct VisualsScreen: View {
    @EnvironmentObject private var viewModel: PlaceViewModel
    @Environment(\.colorScheme) private var colorScheme
    
    enum Mode: String, CaseIterable, Identifiable {
        case all = "All Places"
        case perPlace = "Per Place"
        var id: String { rawValue }
    }
    
    @State private var mode: Mode = .all
    @State private var selectedPlaceID: UUID? = nil
    
    private var places: [Place] { viewModel.places }
    
    // Buckets for legend colors
    private struct Bucket: Hashable, Identifiable {
        let id: String
        let title: String
        let systemImage: String
        let color: Color
        init(_ title: String, systemImage: String, color: Color) {
            self.id = title; self.title = title; self.systemImage = systemImage; self.color = color
        }
    }
    private let buckets: [Bucket] = [
        Bucket("Ticket",     systemImage: "airplane",           color: .blue),
        Bucket("Hotel",      systemImage: "bed.double.fill",    color: .purple),
        Bucket("Food/Drink", systemImage: "fork.knife",         color: .orange),
        Bucket("Taxi/Metro", systemImage: "tram.fill",          color: .green),
        Bucket("Museum",     systemImage: "building.columns",   color: .pink),
        Bucket("Other",      systemImage: "ellipsis.circle",    color: .gray)
    ]
    private func bucket(forTitle title: String) -> Bucket? {
        buckets.first { $0.title.caseInsensitiveCompare(title) == .orderedSame }
    }
    
    // Aggregations
    private func totalForPlace(_ place: Place) -> Double {
        place.dayPlans.values.reduce(0.0) { sum, items in
            sum + items.reduce(0.0) { $0 + $1.estimatedCost }
        }
    }
    private func remainingForPlace(_ place: Place) -> Double { place.budget - totalForPlace(place) }
    private func monthKey(_ comps: DateComponents) -> Date? {
        Calendar.current.date(from: DateComponents(year: comps.year, month: comps.month, day: 1))
    }
    private var allPlacesTotals: [(place: Place, total: Double)] {
        viewModel.places.map { ($0, totalForPlace($0)) }.sorted { $0.total > $1.total }
    }
    private var allPlacesMonthlyTotals: [(month: Date, total: Double)] {
        var byMonth: [Date: Double] = [:]
        for place in places {
            for (comps, items) in place.dayPlans {
                guard let month = monthKey(comps) else { continue }
                let daySum = items.reduce(0.0) { $0 + $1.estimatedCost }
                byMonth[month, default: 0.0] += daySum
            }
        }
        return byMonth.map { ($0.key, $0.value) }.sorted { $0.0 < $1.0 }
    }
    private func movingAverage(_ series: [(Date, Double)], window: Int = 3) -> [(Date, Double)] {
        guard window > 1, series.count >= window else { return series }
        var result: [(Date, Double)] = []
        var sum: Double = 0
        var queue: [Double] = []
        for row in series {
            sum += row.1; queue.append(row.1)
            if queue.count > window { sum -= queue.removeFirst() }
            result.append((row.0, sum / Double(queue.count)))
        }
        return result
    }
    private func perPlaceDailyTotals(_ place: Place) -> [(date: Date, total: Double)] {
        var results: [(Date, Double)] = []
        for (comps, items) in place.dayPlans {
            if let d = Calendar.current.date(from: comps) {
                let sum = items.reduce(0.0) { $0 + $1.estimatedCost }
                results.append((d, sum))
            }
        }
        return results.sorted { $0.0 < $1.0 }
    }
    private func totalsByBucket(for place: Place) -> [(Bucket, Double)] {
        var sums: [String: Double] = [:]
        for items in place.dayPlans.values {
            for it in items {
                if let b = bucket(forTitle: it.title) { sums[b.title, default: 0] += it.estimatedCost }
            }
        }
        return buckets.compactMap { b in
            let val = sums[b.title] ?? 0
            return val > 0 ? (b, val) : nil
        }
    }
    private func totalsByBucketForAllPlaces() -> [(place: Place, bucket: Bucket, total: Double)] {
        var rows: [(Place, Bucket, Double)] = []
        for p in places {
            for (b, t) in totalsByBucket(for: p) { rows.append((p, b, t)) }
        }
        return rows
    }
    private func cumulativeSeries(for place: Place) -> [(date: Date, total: Double)] {
        let daily = perPlaceDailyTotals(place)
        var running: Double = 0
        return daily.map { running += $0.1; return ($0.0, running) }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    SectionCard {
                        Label("Mode", systemImage: "slider.horizontal.3")
                            .font(.headline)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(Color.appToolbarTint)
                        Picker("Mode", selection: $mode) {
                            ForEach(Mode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        .pickerStyle(.segmented)
                        .tint(Color.appToolbarTint)
                    }
                    
                    Group {
                        switch mode {
                        case .all:
                            allPlacesView
                        case .perPlace:
                            perPlaceView
                        }
                    }
                }
                // Remove horizontal padding from parent so cards can sit flush
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .background(Color.appBackground.ignoresSafeArea())
            .navigationTitle("Visuals")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.appNavBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .tint(Color.appToolbarTint)
        .onAppear {
            if selectedPlaceID == nil { selectedPlaceID = places.first?.id }
        }
    }
    
    // MARK: - All Places
    @ViewBuilder
    private var allPlacesView: some View {
        VStack(spacing: 16) {
            if places.isEmpty {
                SectionCard {
                    Text("Add some places to see analytics.")
                        .foregroundStyle(.secondary)
                }
                .cardHorizontalPadding()
            } else {
                SectionCard {
                    Label("Category Breakdown by Place", systemImage: "chart.bar.doc.horizontal")
                        .font(.headline)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.appToolbarTint)
                    Chart {
                        ForEach(totalsByBucketForAllPlaces(), id: \.place.id) { row in
                            BarMark(
                                x: .value("Total", row.total),
                                y: .value("Place", row.place.name),
                                stacking: .normalized
                            )
                            .foregroundStyle(by: .value("Category", row.bucket.title))
                        }
                    }
                    .chartForegroundStyleScale { category in
                        if let b = buckets.first(where: { $0.title == category }) { b.color } else { Color.gray }
                    }
                    .chartLegend(position: .bottom, alignment: .leading)
                    .frame(minHeight: max(220, CGFloat(allPlacesTotals.count) * 26))
                }
                .cardHorizontalPadding()
                
                SectionCard {
                    Label("Monthly Totals", systemImage: "calendar.badge.clock")
                        .font(.headline)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.appToolbarTint)
                    let series = allPlacesMonthlyTotals.map { ($0.month, $0.total) }
                    let avg = movingAverage(series, window: 3)
                    Chart {
                        ForEach(allPlacesMonthlyTotals, id: \.month) { row in
                            LineMark(x: .value("Month", row.month), y: .value("Total", row.total))
                                .interpolationMethod(.catmullRom)
                            PointMark(x: .value("Month", row.month), y: .value("Total", row.total))
                                .foregroundStyle(Color.appToolbarTint)
                        }
                        ForEach(avg, id: \.0) { row in
                            LineMark(x: .value("Month", row.0), y: .value("3-mo Avg", row.1))
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(.secondary)
                                .lineStyle(StrokeStyle(lineWidth: 2, dash: [6, 4]))
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .month)) { value in
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.month(.abbreviated).year())
                        }
                    }
                    .frame(height: 240)
                }
                .cardHorizontalPadding()
                
                SectionCard {
                    Label("Budgets vs Totals", systemImage: "creditcard.trianglebadge.exclamationmark")
                        .font(.headline)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.appToolbarTint)
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(places) { p in
                            let total = totalForPlace(p)
                            let remaining = p.budget - total
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(p.name).bold()
                                    Text(p.locationText).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text("Total: " + total.formattedCurrency(code: p.currencyCode, fallbackCode: p.currencyCode, fractionDigits: 0, allowGrouping: true))
                                    Text("Budget: " + p.budget.formattedCurrency(code: p.currencyCode, fallbackCode: p.currencyCode, fractionDigits: 0, allowGrouping: true))
                                        .foregroundStyle(.secondary)
                                    Text("Remaining: " + remaining.formattedCurrency(code: p.currencyCode, fallbackCode: p.currencyCode, fractionDigits: 0, allowGrouping: true))
                                        .foregroundStyle(remaining < 0 ? .red : .secondary)
                                }
                            }
                            Divider()
                        }
                    }
                }
                .cardHorizontalPadding()
            }
        }
    }
    
    // MARK: - Per Place
    @ViewBuilder
    private var perPlaceView: some View {
        VStack(spacing: 16) {
            if places.isEmpty {
                SectionCard {
                    Text("No places yet.").foregroundStyle(.secondary)
                }
                .cardHorizontalPadding()
            } else {
                SectionCard {
                    Label("Choose Place", systemImage: "mappin.circle")
                        .font(.headline)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.appToolbarTint)
                    Picker("Place", selection: Binding(
                        get: { selectedPlaceID ?? places.first!.id },
                        set: { selectedPlaceID = $0 }
                    )) {
                        ForEach(places) { p in Text(p.name).tag(p.id) }
                    }
                    .pickerStyle(.menu)
                    .tint(Color.appToolbarTint)
                }
                .cardHorizontalPadding() // ensures identical left/right inset as others
                
                if let pid = selectedPlaceID, let place = places.first(where: { $0.id == pid }) {
                    let total = totalForPlace(place)
                    let remaining = place.budget - total
                    let perBucket = totalsByBucket(for: place)
                    let cum = cumulativeSeries(for: place)
                    
                    if !perBucket.isEmpty {
                        SectionCard {
                            Label("Category Share", systemImage: "chart.pie.fill")
                                .font(.headline)
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(Color.appToolbarTint)
                            Chart {
                                ForEach(perBucket, id: \.0.id) { row in
                                    SectorMark(angle: .value("Total", row.1))
                                        .foregroundStyle(row.0.color)
                                }
                            }
                            .chartLegend(position: .bottom, spacing: 8)
                            .frame(height: 220)
                        }
                        .cardHorizontalPadding()
                    }
                    
                    SectionCard {
                        Label("Budget vs Total", systemImage: "gauge")
                            .font(.headline)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(Color.appToolbarTint)
                        VStack(alignment: .leading) {
                            HStack { Text("Budget"); Spacer(); Text(place.budget.formattedCurrency(code: place.currencyCode, fallbackCode: place.currencyCode, fractionDigits: 0, allowGrouping: true)) }
                            HStack { Text("Total"); Spacer(); Text(total.formattedCurrency(code: place.currencyCode, fallbackCode: place.currencyCode, fractionDigits: 0, allowGrouping: true)) }
                            HStack {
                                Text("Remaining"); Spacer()
                                Text(remaining.formattedCurrency(code: place.currencyCode, fallbackCode: place.currencyCode, fractionDigits: 0, allowGrouping: true))
                                    .foregroundStyle(remaining < 0 ? .red : .primary)
                            }
                            GeometryReader { geo in
                                let width = geo.size.width
                                let ratio = place.budget > 0 ? min(max(total / place.budget, 0), 1) : 0
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.2))
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.appToolbarTint)
                                        .frame(width: width * CGFloat(ratio))
                                }
                            }
                            .frame(height: 14)
                        }
                    }
                    .cardHorizontalPadding()
                    
                    if !cum.isEmpty {
                        SectionCard {
                            Label("Cumulative Spend (Burnup)", systemImage: "chart.line.uptrend.xyaxis")
                                .font(.headline)
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(Color.appToolbarTint)
                            Chart {
                                ForEach(cum, id: \.date) { row in
                                    LineMark(x: .value("Date", row.date), y: .value("Cumulative", row.total))
                                        .interpolationMethod(.catmullRom)
                                        .foregroundStyle(Color.appToolbarTint)
                                }
                                if let first = cum.first?.date, let last = cum.last?.date {
                                    let ideal: [(Date, Double)] = [(first, 0), (last, place.budget)]
                                    ForEach(ideal, id: \.0) { row in
                                        LineMark(x: .value("Date", row.0), y: .value("Ideal", row.1))
                                            .foregroundStyle(.secondary)
                                            .lineStyle(StrokeStyle(lineWidth: 2, dash: [6, 4]))
                                    }
                                }
                            }
                            .chartXAxis {
                                AxisMarks(values: .automatic(desiredCount: 6)) { value in
                                    AxisGridLine()
                                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                                }
                            }
                            .frame(height: 240)
                        }
                        .cardHorizontalPadding()
                    }
                }
            }
        }
    }
}

// SectionCard helper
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

// Consistent horizontal inset for all cards
private extension View {
    func cardHorizontalPadding(_ amount: CGFloat = 16) -> some View {
        self.padding(.horizontal, amount)
    }
}
