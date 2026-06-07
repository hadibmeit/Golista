import SwiftUI

struct KeyboardDismissTapArea: View {
    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .onTapGesture {
                #if canImport(UIKit)
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                #endif
            }
    }
}
