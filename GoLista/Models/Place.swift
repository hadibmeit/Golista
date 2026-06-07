//
//  Place.swift
//  GoLista
//
//  Created by Fatemeh Pourebrahim on 18/02/26.
//
import SwiftUI
import CoreLocation

struct PlannedItem: Identifiable, Hashable, Codable {
    let id: UUID
    var title: String
    var estimatedCost: Double
    
    init(id: UUID = UUID(), title: String, estimatedCost: Double) {
        self.id = id
        self.title = title
        self.estimatedCost = estimatedCost
    }
}

struct ChecklistItem: Identifiable, Hashable, Codable {
    let id: UUID
    var title: String
    var isDone: Bool
    
    init(id: UUID = UUID(), title: String, isDone: Bool = false) {
        self.id = id
        self.title = title
        self.isDone = isDone
    }
}

// MARK: - Attachments

struct PlaceAttachment: Identifiable, Hashable, Codable {
    let id: UUID
    var fileName: String
    var relativePath: String   // e.g., "Attachments/<uuid>_<fileName>"
    var uti: String?
    var fileSize: Int64?
    var addedAt: Date
    
    init(id: UUID = UUID(), fileName: String, relativePath: String, uti: String?, fileSize: Int64?, addedAt: Date = Date()) {
        self.id = id
        self.fileName = fileName
        self.relativePath = relativePath
        self.uti = uti
        self.fileSize = fileSize
        self.addedAt = addedAt
    }
}

// MARK: - Expenses (kept for backward compatibility; not used in UI anymore)

enum ExpenseCategory: String, CaseIterable, Identifiable, Codable {
    case ticket
    case hotel
    case food
    case drinks
    case transport
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .ticket:    return "Flights"
        case .hotel:     return "Lodging"
        case .food:      return "Food"
        case .drinks:    return "Drinks"
        case .transport: return "Taxi/Metro"
        }
    }
    
    var systemImage: String {
        switch self {
        case .ticket:    return "airplane"
        case .hotel:     return "bed.double.fill"
        case .food:      return "fork.knife"
        case .drinks:    return "wineglass.fill"
        case .transport: return "tram.fill"
        }
    }
}

struct Expense: Identifiable, Hashable, Codable {
    let id: UUID
    var date: Date
    var title: String
    var amount: Double
    var category: ExpenseCategory
    
    init(id: UUID = UUID(), date: Date = Date(), title: String, amount: Double, category: ExpenseCategory) {
        self.id = id
        self.date = date
        self.title = title
        self.amount = amount
        self.category = category
    }
}

struct Place: Identifiable {
    let id: UUID
    
    var name: String
    var locationText: String
    var category: PlaceCategory
    var rating: Int
    var budget: Double
    var season: String
    var notes: [String]
    var links: [String]
    var status: PlaceStatus
    var currencyCode: String = "EUR" // ISO 4217 currency code, default EUR
    
    var plannedDates: Set<DateComponents>
    var dayPlans: [DateComponents: [PlannedItem]] = [:]
    
    // Expenses separate from day plans (legacy; not shown in UI now)
    var expenses: [Expense] = []
    
    // Checklist
    var checklist: [ChecklistItem] = []
    
    // New: document attachments stored on disk, referenced by relative path
    var attachments: [PlaceAttachment] = []
    
    var imageData: Data?
    var coordinate: CLLocationCoordinate2D?
    
    var image: UIImage? {
        guard let imageData else { return nil }
        return UIImage(data: imageData)
    }
    
    init(
        id: UUID = UUID(),
        name: String,
        locationText: String,
        category: PlaceCategory,
        rating: Int,
        budget: Double,
        season: String,
        notes: [String],
        links: [String],
        status: PlaceStatus,
        currencyCode: String = "EUR",
        plannedDates: Set<DateComponents>,
        dayPlans: [DateComponents: [PlannedItem]] = [:],
        expenses: [Expense] = [],
        checklist: [ChecklistItem] = [],
        attachments: [PlaceAttachment] = [],
        imageData: Data?,
        coordinate: CLLocationCoordinate2D?
    ) {
        self.id = id
        self.name = name
        self.locationText = locationText
        self.category = category
        self.rating = rating
        self.budget = budget
        self.season = season
        self.notes = notes
        self.links = links
        self.status = status
        self.currencyCode = currencyCode
        self.plannedDates = plannedDates
        self.dayPlans = dayPlans
        self.expenses = expenses
        self.checklist = checklist
        self.attachments = attachments
        self.imageData = imageData
        self.coordinate = coordinate
    }
}

enum PlaceStatus: String, CaseIterable, Identifiable, Codable {
    case wantToVisit = "Wishlist"
    case planning = "Planning"
    case visited = "Visited"
    var id: String { rawValue }
    
    // Display label for UI without changing the stored raw value
    var displayName: String {
        switch self {
        case .wantToVisit: return "Wishlist"
        default: return rawValue
        }
    }
}

enum PlaceCategory: String, CaseIterable, Identifiable, Codable {
    case restaurant = "Restaurant"
    case cafe = "Café"
    case museum = "Museum"
    case nature = "Nature"
    case city = "City"
    case festival = "Festival"
    case shopping = "Shopping"
    case university = "University"
    case Work = "Work"
    case other = "Other"
    var id: String { rawValue }
}

