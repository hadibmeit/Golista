// Color+Theme.swift

import UIKit
import SwiftUI

extension UIColor {
    static let appBackground = UIColor(Color.appBackground)
    static let appNavBackground = UIColor(Color.appNavBackground)
    static let brandAccent = UIColor(Color.brandAccent)
    static let appToolbarTint = UIColor(Color.appToolbarTint)
    static let dynamicWhite = UIColor(Color.dynamicWhite)
    static let cardBackground = UIColor(Color.cardBackground)
    static let cardStroke = UIColor(Color.cardStroke)
    static let toolbarItemTint = UIColor(Color.toolbarItemTint)
    static let toolbarTextDarkPurple = UIColor(Color.toolbarTextDarkPurple)

    // Status accents (bridges)
    static let statusWishlist = UIColor(Color.statusWishlist)
    static let statusPlanning = UIColor(Color.statusPlanning)
    static let statusVisited = UIColor(Color.statusVisited)
}

extension Color {
    // Darker overall background for better contrast
    // Light: #EDEDE8, Dark: #121314
    static let appBackground: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 18/255, green: 19/255, blue: 20/255, alpha: 1.0)
        } else {
            return UIColor(red: 237/255, green: 237/255, blue: 232/255, alpha: 1.0)
        }
    })

    // Navigation/toolbars background: Soft Slate Blue
    // Chosen hex: #6F7DB3 (111, 125, 179)
    static let appNavBackground: Color = Color(
        UIColor(red: 111/255, green: 125/255, blue: 179/255, alpha: 1.0)
    )

    // App-wide control tint used inside content (pickers, steppers, segmented, etc.)
    // Light: Soft Slate Blue #6F7DB3
    // Dark: Lightened soft slate blue for contrast (approx. #C8D0F0)
    static let appToolbarTint: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 200/255, green: 208/255, blue: 240/255, alpha: 1.0) // #C8D0F0
        } else {
            return UIColor(red: 111/255, green: 125/255, blue: 179/255, alpha: 1.0) // #6F7DB3
        }
    })

    // Toolbar item tint — white in dark mode, Soft Slate Blue in light mode
    static let toolbarItemTint: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor.white
        } else {
            return UIColor(red: 111/255, green: 125/255, blue: 179/255, alpha: 1.0) // #6F7DB3
        }
    })

    // New: dark purple for toolbar text buttons ("Add", "Save", "Done")
    // Hex: #4B3F72
    static let toolbarTextDarkPurple: Color = Color(
        UIColor(red: 75/255, green: 63/255, blue: 114/255, alpha: 1.0)
    )

    // Accent (unchanged)
    static let brandAccent = Color(red: 230.0/255.0, green: 126.0/255.0, blue: 34.0/255.0)

    // White in light; light gray in dark
    static let dynamicWhite: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 209/255, green: 209/255, blue: 214/255, alpha: 1.0)
        } else {
            return UIColor.white
        }
    })

    // Card background distinct from page background
    // Light: white, Dark: #3A3A3C (lighter for contrast)
    static let cardBackground: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 58/255, green: 58/255, blue: 60/255, alpha: 1.0)
        } else {
            return UIColor.white
        }
    })

    // Card stroke: light gray in both modes for clear frames
    static let cardStroke: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            return UIColor(red: 200/255, green: 200/255, blue: 205/255, alpha: 0.8)
        } else {
            return UIColor(red: 200/255, green: 200/255, blue: 205/255, alpha: 1.0)
        }
    })

    // MARK: - Status accent colors (unchanged; harmonized with theme)
    static let statusWishlist: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            // #FF7A85
            return UIColor(red: 255/255, green: 122/255, blue: 133/255, alpha: 1.0)
        } else {
            // #E35D6A
            return UIColor(red: 227/255, green: 93/255, blue: 106/255, alpha: 1.0)
        }
    })

    static let statusPlanning: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            // #FFD166
            return UIColor(red: 255/255, green: 209/255, blue: 102/255, alpha: 1.0)
        } else {
            // #F2C94C
            return UIColor(red: 242/255, green: 201/255, blue: 76/255, alpha: 1.0)
        }
    })

    static let statusVisited: Color = Color(UIColor { trait in
        if trait.userInterfaceStyle == .dark {
            // #74C0E3
            return UIColor(red: 116/255, green: 192/255, blue: 227/255, alpha: 1.0)
        } else {
            // #2D9CDB
            return UIColor(red: 45/255, green: 156/255, blue: 219/255, alpha: 1.0)
        }
    })
}
