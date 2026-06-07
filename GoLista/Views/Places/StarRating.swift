import SwiftUI

struct StarRating: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    
    private let gold = Color(red: 1.0, green: 0.843, blue: 0.0)
    
    var body: some View {
        HStack(spacing: 6) {
            ForEach(range, id: \.self) { idx in
                Button {
                    value = idx
                } label: {
                    Image(systemName: idx <= value ? "star.fill" : "star")
                        .foregroundStyle(gold)
                        .imageScale(.large)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Set rating to \(idx)")
            }
        }
    }
}
