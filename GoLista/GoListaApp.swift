//
//  GoListaApp.swift
//  GoLista
//
//  Created by Fatemeh Pourebrahim on 18/02/26.
//
import SwiftUI

@main
struct GoListaApp: App {
    @StateObject private var viewModel = PlaceViewModel()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // UINavigationBar global appearance (dynamic colors)
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        // Ensure no blur/material effect for a fully solid bar
        navAppearance.backgroundEffect = nil
        navAppearance.backgroundColor = .appNavBackground
        // Title text: white in light, light gray in dark
        let titleColor = UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(Color.dynamicWhite) : .white
        }
        navAppearance.titleTextAttributes = [.foregroundColor: titleColor]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: titleColor]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        // Make sure it's not translucent
        UINavigationBar.appearance().isTranslucent = false
        // Bar button items: dark teal
        UINavigationBar.appearance().tintColor = .appToolbarTint

        // UITabBar global appearance - make fully transparent
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithTransparentBackground()
        tabAppearance.backgroundColor = .clear
        tabAppearance.backgroundEffect = nil
        tabAppearance.shadowColor = .clear
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().isTranslucent = true
        // Unselected icon tint remains system secondary; selected tint via SwiftUI .tint(Color.appToolbarTint)

        // UISegmentedControl appearance: teal background, white selected pill, text colors
        let segAppearance = UISegmentedControl.appearance()
        segAppearance.backgroundColor = UIColor(Color.appNavBackground) // control background
        segAppearance.selectedSegmentTintColor = .white                 // selected pill color

        // Unselected text: white; Selected text: black
        let normalAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor.white
        ]
        let selectedAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor.black
        ]
        segAppearance.setTitleTextAttributes(normalAttrs, for: .normal)
        segAppearance.setTitleTextAttributes(selectedAttrs, for: .selected)

        // UIStepper appearance: remove black outline/border and use app tint
        let stepper = UIStepper.appearance()
        stepper.tintColor = UIColor(Color.appToolbarTint)
        // Clear backgrounds for all control states to remove the border look
        let clearImage = UIImage()
        stepper.setBackgroundImage(clearImage, for: .normal)
        stepper.setBackgroundImage(clearImage, for: .highlighted)
        stepper.setBackgroundImage(clearImage, for: .disabled)
        stepper.setBackgroundImage(clearImage, for: .selected)
        // Remove the inner divider between - and +
        stepper.setDividerImage(clearImage, forLeftSegmentState: .normal, rightSegmentState: .normal)
        stepper.setDividerImage(clearImage, forLeftSegmentState: .selected, rightSegmentState: .normal)
        stepper.setDividerImage(clearImage, forLeftSegmentState: .normal, rightSegmentState: .selected)
        // Optional: ensure no shadow/edge artifacts
        stepper.layer.masksToBounds = true
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
                // Ensure the app background shows through the transparent tab bar
                .background(Color.appBackground.ignoresSafeArea())
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                Task { await viewModel.saveOnBackground() }
            }
        }
    }
}

