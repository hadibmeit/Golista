//
//  Untitled.swift
//  GoLista
//
//  Created by Fatemeh Pourebrahim on 18/02/26.
//
import SwiftUI
import Combine
import MapKit
import CoreLocation
import UIKit
import UniformTypeIdentifiers

@MainActor
final class PlaceViewModel: ObservableObject {
    @Published var places: [Place] = []
    
    @Published var username: String = ""
    @Published var bio: String = ""
    @Published var profileImageData: Data? = nil
    
    @Published var selectedPlaceID: UUID? = nil
    
    private var cancellables = Set<AnyCancellable>()
    private let saveURL: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("place_store.json")
    }()
    private var attachmentsDir: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("Attachments", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }
    
    var profileImage: UIImage? {
        guard let profileImageData else { return nil }
        return UIImage(data: profileImageData)
    }
    
    init() {
        load()
        // Auto-save on changes to any relevant published property
        Publishers.CombineLatest4($places, $username, $bio, $profileImageData)
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] _, _, _, _ in
                Task { await self?.save() }
            }
            .store(in: &cancellables)
        
        // Save when app goes to background or is about to resign active
        NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)
            .merge(with: NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification))
            .sink { [weak self] _ in
                Task { await self?.save() }
            }
            .store(in: &cancellables)
    }
    
    func addPlace(_ place: Place) {
        places.append(place)
        Task {
            await save() // save immediately
            await resolveCoordinate(for: place.id)
        }
    }
    
    func updatePlace(_ updated: Place) {
        guard let idx = places.firstIndex(where: { $0.id == updated.id }) else { return }
        places[idx] = updated
        Task { await save() } // save immediately
    }
    
    // Delete a single place by id
    func deletePlace(id: UUID) {
        if let idx = places.firstIndex(where: { $0.id == id }) {
            // Also delete attachment files for this place
            let attachments = places[idx].attachments
            for att in attachments {
                deleteAttachmentFile(relativePath: att.relativePath)
            }
        }
        places.removeAll { $0.id == id }
        Task { await save() }
    }
    
    // Delete multiple places by ids
    func deletePlaces(ids: [UUID]) {
        let set = Set(ids)
        // Delete attachments for those places
        for p in places where set.contains(p.id) {
            for att in p.attachments {
                deleteAttachmentFile(relativePath: att.relativePath)
            }
        }
        places.removeAll { set.contains($0.id) }
        Task { await save() }
    }
    
    func resolveCoordinate(for placeID: UUID) async {
        guard let idx = places.firstIndex(where: { $0.id == placeID }) else { return }
        
        let query = "\(places[idx].name), \(places[idx].locationText)"
        if places[idx].coordinate != nil { return }
        
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        
        let search = MKLocalSearch(request: request)
        do {
            let response = try await search.start()
            if let item = response.mapItems.first {
                if #available(iOS 17.0, *) {
                    places[idx].coordinate = item.location.coordinate
                } else {
                    if let loc = item.placemark.location?.coordinate {
                        places[idx].coordinate = loc
                    }
                }
                await save() // persist coordinate as soon as we get it
            }
        } catch {
            // ignore lookup errors
        }
    }
    
    // MARK: - Attachments (files on disk)
    
    func importDocuments(urls: [URL]) -> [PlaceAttachment] {
        var imported: [PlaceAttachment] = []
        for src in urls {
            let fileName = src.lastPathComponent
            let safeName = fileName.replacingOccurrences(of: "/", with: "_")
            let destName = "\(UUID().uuidString)_\(safeName)"
            let destRel = "Attachments/\(destName)"
            let destURL = attachmentsDir.appendingPathComponent(destName)
            
            var size: Int64? = nil
            if let attr = try? FileManager.default.attributesOfItem(atPath: src.path),
               let fsize = attr[.size] as? NSNumber {
                size = fsize.int64Value
            }
            
            var uti: String? = nil
            if #available(iOS 14.0, *), let typeID = try? src.resourceValues(forKeys: [.contentTypeKey]).contentType?.identifier {
                uti = typeID
            } else {
                uti = (try? src.resourceValues(forKeys: [.typeIdentifierKey]).typeIdentifier) ?? nil
            }
            
            // Security-scoped if needed
            var didStart = false
            #if canImport(UIKit)
            if src.startAccessingSecurityScopedResource() {
                didStart = true
            }
            #endif
            defer {
                #if canImport(UIKit)
                if didStart { src.stopAccessingSecurityScopedResource() }
                #endif
            }
            
            do {
                if FileManager.default.fileExists(atPath: destURL.path) {
                    try FileManager.default.removeItem(at: destURL)
                }
                try FileManager.default.copyItem(at: src, to: destURL)
                let att = PlaceAttachment(fileName: fileName, relativePath: destRel, uti: uti, fileSize: size)
                imported.append(att)
            } catch {
                // ignore failed copy
            }
        }
        return imported
    }
    
    func absoluteURL(for attachment: PlaceAttachment) -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent(attachment.relativePath)
    }
    
    func deleteAttachmentFile(relativePath: String) {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let url = docs.appendingPathComponent(relativePath)
        try? FileManager.default.removeItem(at: url)
    }
    
    // MARK: - Persistence
    
    func saveOnBackground() async {
        await save()
    }
    
    private func load() {
        do {
            let data = try Data(contentsOf: saveURL)
            let decoded = try JSONDecoder().decode(PlaceStoreDTO.self, from: data)
            self.username = decoded.username
            self.bio = decoded.bio
            self.profileImageData = decoded.profileImageData
            self.places = decoded.places.map { $0.runtimeModel }
        } catch {
            // First launch or failed to decode; start fresh
        }
    }
    
    fileprivate func save() async {
        do {
            let dto = PlaceStoreDTO(
                username: username,
                bio: bio,
                profileImageData: profileImageData,
                places: places.map { PlaceDTO(model: $0) }
            )
            let data = try JSONEncoder().encode(dto)
            try data.write(to: saveURL, options: [.atomic])
        } catch {
            // You might log this in production
        }
    }
}

// MARK: - Codable DTOs and Mappers

private struct PlaceStoreDTO: Codable {
    var username: String
    var bio: String
    var profileImageData: Data?
    var places: [PlaceDTO]
}

private struct PlaceDTO: Identifiable, Codable {
    var id: UUID
    var name: String
    var locationText: String
    var category: PlaceCategory
    var rating: Int
    var budget: Double
    var season: String
    var notes: [String]
    var links: [String]
    var status: PlaceStatus
    var currencyCode: String
    var plannedDates: [DateComponents]
    var dayPlans: [DayPlanEntryDTO]
    var expenses: [Expense]              // legacy
    var checklist: [ChecklistItem]
    var attachments: [PlaceAttachment]   // new
    var imageData: Data?
    var coordinate: CLLocationCoordinate2D?
    
    init(model: Place) {
        self.id = model.id
        self.name = model.name
        self.locationText = model.locationText
        self.category = model.category
        self.rating = model.rating
        self.budget = model.budget
        self.season = model.season
        self.notes = model.notes
        self.links = model.links
        self.status = model.status
        self.currencyCode = model.currencyCode
        self.plannedDates = Array(model.plannedDates)
        self.dayPlans = model.dayPlans.map { DayPlanEntryDTO(date: $0.key, items: $0.value) }
        self.expenses = model.expenses
        self.checklist = model.checklist
        self.attachments = model.attachments
        self.imageData = model.imageData
        self.coordinate = model.coordinate
    }
    
    // Custom Codable to handle CLLocationCoordinate2D
    private enum CodingKeys: String, CodingKey {
        case id, name, locationText, category, rating, budget, season, notes, links, status, currencyCode, plannedDates, dayPlans, imageData, checklist, expenses, attachments
        case coordinateLatitude
        case coordinateLongitude
    }
    
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        locationText = try c.decode(String.self, forKey: .locationText)
        category = try c.decode(PlaceCategory.self, forKey: .category)
        rating = try c.decode(Int.self, forKey: .rating)
        budget = try c.decode(Double.self, forKey: .budget)
        season = try c.decode(String.self, forKey: .season)
        notes = try c.decode([String].self, forKey: .notes)
        links = try c.decode([String].self, forKey: .links)
        status = try c.decode(PlaceStatus.self, forKey: .status)
        currencyCode = try c.decode(String.self, forKey: .currencyCode)
        plannedDates = try c.decode([DateComponents].self, forKey: .plannedDates)
        dayPlans = try c.decode([DayPlanEntryDTO].self, forKey: .dayPlans)
        expenses = try c.decodeIfPresent([Expense].self, forKey: .expenses) ?? [] // default for older saves
        checklist = try c.decodeIfPresent([ChecklistItem].self, forKey: .checklist) ?? []
        attachments = try c.decodeIfPresent([PlaceAttachment].self, forKey: .attachments) ?? []
        imageData = try c.decodeIfPresent(Data.self, forKey: .imageData)
        
        let lat = try c.decodeIfPresent(Double.self, forKey: .coordinateLatitude)
        let lon = try c.decodeIfPresent(Double.self, forKey: .coordinateLongitude)
        if let lat, let lon {
            coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
        } else {
            coordinate = nil
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(locationText, forKey: .locationText)
        try c.encode(category, forKey: .category)
        try c.encode(rating, forKey: .rating)
        try c.encode(budget, forKey: .budget)
        try c.encode(season, forKey: .season)
        try c.encode(notes, forKey: .notes)
        try c.encode(links, forKey: .links)
        try c.encode(status, forKey: .status)
        try c.encode(currencyCode, forKey: .currencyCode)
        try c.encode(plannedDates, forKey: .plannedDates)
        try c.encode(dayPlans, forKey: .dayPlans)
        try c.encode(expenses, forKey: .expenses)
        try c.encode(checklist, forKey: .checklist)
        try c.encode(attachments, forKey: .attachments)
        try c.encodeIfPresent(imageData, forKey: .imageData)
        
        if let coord = coordinate {
            try c.encode(coord.latitude, forKey: .coordinateLatitude)
            try c.encode(coord.longitude, forKey: .coordinateLongitude)
        }
    }
    
    var runtimeModel: Place {
        var place = Place(
            id: id,
            name: name,
            locationText: locationText,
            category: category,
            rating: rating,
            budget: budget,
            season: season,
            notes: notes,
            links: links,
            status: status,
            currencyCode: currencyCode,
            plannedDates: Set(plannedDates),
            dayPlans: [:],
            expenses: expenses,
            checklist: checklist,
            attachments: attachments,
            imageData: imageData,
            coordinate: coordinate
        )
        // Rebuild dictionary from entries
        var dict: [DateComponents: [PlannedItem]] = [:]
        for entry in dayPlans {
            dict[entry.date] = entry.items
        }
        place.dayPlans = dict
        return place
    }
}

private struct DayPlanEntryDTO: Codable {
    var date: DateComponents
    var items: [PlannedItem]
}

