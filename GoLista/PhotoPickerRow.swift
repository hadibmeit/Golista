// PhotoPickerRow.swift
import SwiftUI
import PhotosUI

struct PhotoPickerRow: View {
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var uiImages: [UIImage] = []
    // Track picked identifiers to prevent duplicates across sessions
    @State private var pickedIDs: Set<String> = []
    
    private let maxTotalSelection = 10
    
    var body: some View {
        HStack(spacing: 12) {
            // Thumbnails preview
            if uiImages.isEmpty {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.secondary.opacity(0.15))
                    Image(systemName: "photo")
                        .foregroundStyle(.secondary)
                }
                .frame(width: 56, height: 56)
                .accessibilityHidden(true)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(uiImages.enumerated()), id: \.offset) { _, image in
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 56, height: 56)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                }
                .frame(height: 56)
                .accessibilityHidden(true)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Choose Photos")
                    .font(.body)
                Text(selectionSubtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            PhotosPicker(
                selection: $selectedItems,
                maxSelectionCount: maxTotalSelection, // per session; we also enforce overall cap
                matching: .images,
                photoLibrary: .shared()
            ) {
                Label("Add", systemImage: "photo.on.rectangle")
            }
            .buttonStyle(.bordered)
            .disabled(uiImages.count >= maxTotalSelection)
            
            if !uiImages.isEmpty {
                Button(role: .destructive) {
                    clearSelection()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .accessibilityLabel("Clear selected photos")
            }
        }
        .contentShape(Rectangle())
        .onChange(of: selectedItems) { _, newItems in
            Task { await appendImages(from: newItems) }
        }
        .accessibilityElement(children: .combine)
    }
    
    private var selectionSubtitle: String {
        switch uiImages.count {
        case 0:  return "No photos selected"
        case 1:  return "1 photo selected"
        default: return "\(uiImages.count) photos selected"
        }
    }
    
    private func clearSelection() {
        uiImages = []
        pickedIDs = []
        selectedItems = []
    }
    
    @MainActor
    private func appendImages(from items: [PhotosPickerItem]) async {
        guard !items.isEmpty else { return }
        
        var newImages: [UIImage] = []
        newImages.reserveCapacity(items.count)
        
        for item in items {
            // Get a stable ID when available (iOS 17+). Fallback to a per-pick UUID to still allow appending.
            let id: String = {
                if #available(iOS 17.0, *) {
                    return item.itemIdentifier ?? UUID().uuidString
                } else {
                    // iOS 16 doesn’t expose an identifier; let’s avoid duplicates heuristically by image data equality later if needed.
                    return UUID().uuidString
                }
            }()
            
            // Skip if already added
            if pickedIDs.contains(id) { continue }
            
            do {
                if let data = try await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    newImages.append(img)
                    pickedIDs.insert(id)
                }
            } catch {
                #if DEBUG
                print("PhotoPickerRow: failed to load image: \(error)")
                #endif
            }
            
            // Stop if we hit the overall cap
            if uiImages.count + newImages.count >= maxTotalSelection {
                break
            }
        }
        
        if !newImages.isEmpty {
            uiImages.append(contentsOf: newImages)
        }
        
        // Reset the picker’s binding so a subsequent session starts fresh,
        // avoiding unexpected “replace” semantics from the last session’s selection snapshot.
        selectedItems = []
    }
}
