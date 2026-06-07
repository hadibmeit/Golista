//
//  PlaceRow.swift
//  GoLista
//
//  Created by Fatemeh Pourebrahim on 18/02/26.
//

import SwiftUI

struct PlaceRow: View {
    let place: Place
    @Environment(\.colorScheme) private var colorScheme
    
    private let cornerRadius: CGFloat = 16
    
    var body: some View {
        VStack(spacing: 10) {
            // Hero image without text overlays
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
            .frame(height: 180)
            .frame(maxWidth: .infinity)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            
            // Title and location moved under the image
            VStack(alignment: .leading, spacing: 2) {
                Text(place.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading) // ensure left alignment
                Text(place.locationText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading) // ensure left alignment
            }
            .frame(maxWidth: .infinity, alignment: .leading) // left-align the whole block
            .padding(.horizontal, 12)
            
            // Left-aligned tags row above budget/rating strip
            TagsRow(place: place)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
            
            // Budget + rating strip (like the detail’s budget card)
            budgetRatingStrip
        }
        .frame(maxWidth: .infinity, alignment: .leading) // keep entire card content left-biased
        .background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(Color.cardBackground)
        )
        // Status-colored thin stroke around the entire card
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(statusColor(for: place.status).opacity(colorScheme == .dark ? 0.95 : 0.95), lineWidth: 2)
        )
        // Subtle inner stroke for definition
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color.cardStroke.opacity(0.6), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
        .padding(.vertical, 6)
    }
    
    // MARK: - Budget/Rating strip
    
    private var budgetRatingStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Budget")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("Rating")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            let spent = totalSpent
            let budget = place.budget
            let over = spent > budget && budget > 0
            
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(spent.formattedCurrency(code: place.currencyCode, fallbackCode: place.currencyCode, fractionDigits: 0, allowGrouping: true))
                    .font(.headline).bold()
                Text("/")
                    .foregroundStyle(.secondary)
                Text(budget.formattedCurrency(code: place.currencyCode, fallbackCode: place.currencyCode, fractionDigits: 0, allowGrouping: true))
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                if over {
                    Text("Over")
                        .font(.caption).bold()
                        .padding(.vertical, 2)
                        .padding(.horizontal, 6)
                        .background(Capsule().fill(Color.red))
                        .foregroundStyle(.white)
                }
                
                Spacer()
                
                // Non-interactive stars
                StarRating(value: .constant(place.rating), range: 1...5)
                    .allowsHitTesting(false)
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
            .frame(height: 8)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }
    
    private var totalSpent: Double {
        place.dayPlans.values.reduce(0.0) { sum, items in
            sum + items.reduce(0.0) { $0 + $1.estimatedCost }
        }
    }
    
    // MARK: - Helpers
    
    private func statusColor(for status: PlaceStatus) -> Color {
        switch status {
        case .wantToVisit: return .statusWishlist
        case .planning:    return .statusPlanning
        case .visited:     return .statusVisited
        }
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

// Local tags row view for PlaceRow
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
