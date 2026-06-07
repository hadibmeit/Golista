//
//  ContentView.swift
//  GoLista
//
//  Created by Fatemeh Pourebrahim on 18/02/26.
//
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: PlaceViewModel
    
    var body: some View {
        TabView {
            // Places first so it shows on launch
            PlacesListScreen()
                .environmentObject(viewModel)
                .tabItem { Label("Places", systemImage: "list.bullet") }
            
            MapScreen()
                .environmentObject(viewModel)
                .tabItem { Label("Map", systemImage: "map") }
            
            VisualsScreen()
                .environmentObject(viewModel)
                .tabItem { Label("Visuals", systemImage: "chart.xyaxis.line") }
        }
        // Higher-contrast selection color for the tab bar in dark mode
        .tint(Color.appToolbarTint)
        // Hide any SwiftUI-provided tab bar background
        .toolbarBackground(.hidden, for: .tabBar)
        .onAppear {
            // Make UIKit tab bar fully transparent (iOS 15+)
            let appearance = UITabBarAppearance()
            appearance.configureWithTransparentBackground()
            appearance.backgroundColor = .clear
            appearance.shadowColor = .clear
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}

private func dismissKeyboard() {
    #if canImport(UIKit)
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    #endif
}
