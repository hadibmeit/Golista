import SwiftUI

struct CurrencyPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedCode: String
    let codes: [String]
    
    @State private var query: String = ""
    
    private var filteredCodes: [String] {
        guard !query.isEmpty else { return codes }
        let q = query.lowercased()
        return codes.filter { code in
            let name = Locale.current.localizedString(forCurrencyCode: code) ?? code
            return code.lowercased().contains(q) || name.lowercased().contains(q)
        }
    }
    
    var body: some View {
        NavigationView {
            List(filteredCodes, id: \.self) { code in
                Button {
                    selectedCode = code
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(Locale.current.localizedString(forCurrencyCode: code) ?? code)
                                .foregroundColor(.primary)
                            Text(code)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(symbolForCurrency(code: code) ?? "")
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .automatic))
            .navigationTitle("Select Currency")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Preview
struct CurrencyPickerView_Previews: PreviewProvider {
    private struct PreviewHost: View {
        @State var code: String = "EUR"
        var body: some View {
            CurrencyPickerView(
                selectedCode: $code,
                codes: Locale.commonISOCurrencyCodes
            )
        }
    }
    
    static var previews: some View {
        Group {
            NavigationView { PreviewHost() }
                .previewDisplayName("Light")
            NavigationView { PreviewHost() }
                .preferredColorScheme(.dark)
                .previewDisplayName("Dark")
        }
    }
}
