import SwiftUI

struct KeyboardToolbarDoneModifier: ViewModifier {
    var title: String = "Done"
    
    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(title) {
                        dismissKeyboard()
                    }
                    .fontWeight(.semibold)
                }
            }
    }
}

extension View {
    func keyboardToolbarDone(_ title: String = "Done") -> some View {
        self.modifier(KeyboardToolbarDoneModifier(title: title))
    }
}

private func dismissKeyboard() {
    #if canImport(UIKit)
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    #endif
}
