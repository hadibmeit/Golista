import SwiftUI

struct PerDayPlansSection: View {
    let plannedDates: Set<DateComponents>
    @Binding var dayPlans: [DateComponents: [PlannedItem]]
    let currencySymbol: String
    
    // Callbacks to mutate data owned by the parent
    var addItem: (DateComponents) -> Void
    var updateItemTitle: (DateComponents, UUID, String) -> Void
    var updateItemCost: (DateComponents, UUID, Double) -> Void
    var deleteItem: (DateComponents, UUID) -> Void
    
    // Quick-pick predefined item callback
    var addTemplatedItem: (DateComponents, String, Double) -> Void = { _,_,_ in }
    
    @Environment(\.colorScheme) private var colorScheme
    
    private struct Template: Hashable {
        let title: String
        let defaultCost: Double
        let systemImage: String
    }
    private let templates: [Template] = [
        Template(title: "Ticket",     defaultCost: 0, systemImage: "airplane"),
        Template(title: "Hotel",      defaultCost: 0, systemImage: "bed.double.fill"),
        Template(title: "Food/Drink", defaultCost: 0, systemImage: "fork.knife"),
        Template(title: "Taxi/Metro", defaultCost: 0, systemImage: "tram.fill"),
        Template(title: "Museum",     defaultCost: 0, systemImage: "building.columns"),
        Template(title: "Other",      defaultCost: 0, systemImage: "ellipsis.circle")
    ]
    
    private func iconName(for title: String) -> String? {
        templates.first(where: { $0.title.caseInsensitiveCompare(title) == .orderedSame })?.systemImage
    }
    
    private func sortedDates(_ dates: Set<DateComponents>) -> [DateComponents] {
        dates.sorted { a, b in
            guard
                let d0 = Calendar.current.date(from: a),
                let d1 = Calendar.current.date(from: b)
            else { return false }
            return d0 < d1
        }
    }
    
    private func dayTotal(for comps: DateComponents) -> Double {
        let items = dayPlans[comps] ?? []
        return items.reduce(0.0) { $0 + $1.estimatedCost }
    }
    
    // Delete confirmation (alert)
    @State private var pendingDelete: (DateComponents, UUID)? = nil
    @State private var showingDeleteAlert: Bool = false
    
    var body: some View {
        // Single container for the whole section
        VStack(alignment: .leading, spacing: 0) {
            ForEach(sortedDates(plannedDates), id: \.self) { comps in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) {
                        if let date = Calendar.current.date(from: comps) {
                            Text(date.formatted(date: .abbreviated, time: .omitted))
                                .font(.headline)
                        } else {
                            Text("Planned Day")
                                .font(.headline)
                        }
                        Spacer()
                        
                        Menu {
                            ForEach(templates, id: \.self) { t in
                                Button {
                                    addTemplatedItem(comps, t.title, t.defaultCost)
                                } label: {
                                    Label(t.title, systemImage: t.systemImage)
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "square.grid.2x2.fill")
                                Text("Quick Add")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(
                                Capsule(style: .circular)
                                    .fill(colorScheme == .dark ? Color.appToolbarTint.opacity(0.18) : Color.appToolbarTint.opacity(0.15))
                            )
                            .overlay(
                                Capsule(style: .circular)
                                    .stroke(colorScheme == .dark ? Color.appToolbarTint.opacity(0.35) : Color.appToolbarTint.opacity(0.3), lineWidth: 1)
                            )
                            .foregroundStyle(colorScheme == .dark ? Color.appToolbarTint.opacity(0.95) : Color.appToolbarTint)
                        }
                        .menuStyle(.automatic)
                        
                        Button {
                            addItem(comps)
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(
                                    Circle().fill(Color.appToolbarTint)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Add custom item")
                    }
                    
                    let items = dayPlans[comps] ?? []
                    ForEach(items) { item in
                        HStack(spacing: 10) {
                            if let icon = iconName(for: item.title), !item.title.isEmpty {
                                Image(systemName: icon)
                                    .foregroundStyle(colorScheme == .dark ? Color.appToolbarTint.opacity(0.95) : Color.appToolbarTint)
                            }
                            
                            TextField("Title", text: Binding(
                                get: { item.title },
                                set: { updateItemTitle(comps, item.id, $0) }
                            ))
                            
                            Spacer()
                            
                            TextField(currencySymbol, text: Binding(
                                get: {
                                    item.estimatedCost == 0 ? "" : String(item.estimatedCost)
                                },
                                set: { newText in
                                    let normalized = newText.replacingOccurrences(of: ",", with: ".")
                                    let value = Double(normalized) ?? 0
                                    updateItemCost(comps, item.id, value)
                                }
                            ))
                            .keyboardType(.decimalPad)
                            .frame(width: 90)
                            .multilineTextAlignment(.trailing)
                            
                            Button(role: .destructive) {
                                pendingDelete = (comps, item.id)
                                showingDeleteAlert = true
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.red)
                        }
                    }
                    
                    if !items.isEmpty {
                        let total = dayTotal(for: comps)
                        Text("Day total: \(total, specifier: "%.0f") \(currencySymbol)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 6)
            }
        }
        // One keyboard toolbar for the entire section
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    dismissKeyboard()
                }
                .fontWeight(.semibold)
            }
        }
        .alert("Delete this item?", isPresented: $showingDeleteAlert) {
            Button("Delete", role: .destructive) {
                if let (c, id) = pendingDelete {
                    deleteItem(c, id)
                }
                pendingDelete = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDelete = nil
            }
        }
    }
}

private func dismissKeyboard() {
    #if canImport(UIKit)
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    #endif
}
