import SwiftUI
import PhotosUI

struct ProfileScreen: View {
    @EnvironmentObject var viewModel: PlaceViewModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var profilePhotoItem: PhotosPickerItem?
    
    // New: drives the centered confirmation alert
    @State private var showingRemovePhotoAlert = false
    
    var body: some View {
        ScrollView {
            content
        }
        .background(KeyboardDismissTapArea())
        .scrollDismissesKeyboard(.interactively)
        .onDisappear {
            #if canImport(UIKit)
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            #endif
        }
        .background(Color.appBackground.ignoresSafeArea())
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.appNavBackground, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        // Centered system alert for delete confirmation
        .alert("Remove profile photo?", isPresented: $showingRemovePhotoAlert) {
            Button("Delete", role: .destructive) {
                viewModel.profileImageData = nil
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will delete the current profile picture.")
        }
    }
    
    // Extracted to help the type-checker
    private var content: some View {
        VStack(spacing: 16) {
            ProfilePhotoSection(
                profileImage: viewModel.profileImage,
                onPick: { (item: PhotosPickerItem?) in
                    Task { await loadProfilePhoto(item) }
                },
                onRemoveRequested: {
                    showingRemovePhotoAlert = true
                },
                profilePhotoItem: $profilePhotoItem
            )
            
            AboutSection(
                username: $viewModel.username,
                bio: $viewModel.bio
            )
            
            StatsSection(
                total: viewModel.places.count,
                wishlist: viewModel.places.filter { $0.status == .wantToVisit }.count,
                planning: viewModel.places.filter { $0.status == .planning }.count,
                visited: viewModel.places.filter { $0.status == .visited }.count
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 24)
    }
    
    // MARK: - Helpers
    
    private func loadProfilePhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self) {
            viewModel.profileImageData = data
        }
    }
}

// MARK: - Sections

private struct ProfilePhotoSection: View {
    let profileImage: UIImage?
    let onPick: (PhotosPickerItem?) -> Void
    let onRemoveRequested: () -> Void
    @Binding var profilePhotoItem: PhotosPickerItem?
    
    var body: some View {
        SectionCard {
            Label("Profile Photo", systemImage: "person.crop.circle.fill")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            HStack(spacing: 12) {
                ProfileAvatarView(profileImage: profileImage)
                    .contextMenu {
                        if profileImage != nil {
                            Button(role: .destructive) {
                                onRemoveRequested()
                            } label: {
                                Label("Remove Photo", systemImage: "trash")
                            }
                        }
                    }
                
                VStack(alignment: .leading, spacing: 8) {
                    PhotosPicker("Choose Photo",
                                 selection: $profilePhotoItem,
                                 matching: .images)
                    .onChange(of: profilePhotoItem) { _, newItem in
                        onPick(newItem)
                    }
                    
                    if profileImage != nil {
                        Button(role: .destructive) {
                            onRemoveRequested()
                        } label: {
                            Label("Remove Photo", systemImage: "trash")
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.red)
                    }
                }
                Spacer()
            }
        }
    }
}

private struct ProfileAvatarView: View {
    let profileImage: UIImage?
    
    var body: some View {
        Group {
            if let uiImage = profileImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle()
                    .fill(Color.secondary.opacity(0.2))
                    .overlay(Image(systemName: "person.fill"))
            }
        }
        .frame(width: 80, height: 80)
        .clipShape(Circle())
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 5)
    }
}

private struct AboutSection: View {
    @Binding var username: String
    @Binding var bio: String
    
    var body: some View {
        SectionCard {
            Label("About", systemImage: "info.circle.fill")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "person.text.rectangle").foregroundStyle(.secondary)
                    TextField("Name", text: $username)
                        .textContentType(.name)
                        .keyboardToolbarDone()
                }
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "text.alignleft").foregroundStyle(.secondary)
                    TextField("Bio", text: $bio, axis: .vertical)
                        .lineLimit(3...8)
                        .textInputAutocapitalization(.sentences)
                        .autocorrectionDisabled(false)
                        .keyboardToolbarDone()
                }
            }
        }
    }
}

private struct StatsSection: View {
    let total: Int
    let wishlist: Int
    let planning: Int
    let visited: Int
    
    var body: some View {
        SectionCard {
            Label("Stats", systemImage: "chart.bar.fill")
                .font(.headline)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.appToolbarTint)
            VStack(alignment: .leading, spacing: 8) {
                statRow(title: "Total Places", value: "\(total)")
                statRow(title: "Wishlist", value: "\(wishlist)")
                statRow(title: "Planning", value: "\(planning)")
                statRow(title: "Visited", value: "\(visited)")
            }
        }
    }
    
    private func statRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).bold()
        }
    }
}

// Reuse SectionCard from Edit/Detail if placed in a shared file; duplicating here for self-containment.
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
