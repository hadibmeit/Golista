// CurrencyFormatting.swift
import Foundation

// Returns a display symbol (e.g., "$", "€") for a given ISO 4217 currency code.
// It finds a Locale that uses the requested code and returns its currencySymbol.
func symbolForCurrency(code: String) -> String? {
    if let matchedLocaleID = Locale.availableIdentifiers.first(where: {
        Locale(identifier: $0).currency?.identifier == code
    }) {
        let locale = Locale(identifier: matchedLocaleID)
        return locale.currencySymbol
    }
    return Locale.current.currencySymbol
}

extension Double {
    func formattedCurrency(code: String, fallbackCode: String = "EUR", fractionDigits: Int = 0, allowGrouping: Bool = true) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency

        // NumberFormatter.currencyCode is still valid; keep using it.
        formatter.currencyCode = code

        // Find a locale that uses the requested currency code to derive the symbol
        let matchedLocaleID = Locale.availableIdentifiers.first { id in
            let locale = Locale(identifier: id)
            if let localeCode = locale.currency?.identifier {
                return localeCode == code
            }
            return false
        }

        let localeForSymbol = Locale(identifier: matchedLocaleID ?? Locale.current.identifier)
        formatter.currencySymbol = localeForSymbol.currencySymbol ?? code

        formatter.maximumFractionDigits = fractionDigits
        formatter.minimumFractionDigits = fractionDigits
        formatter.usesGroupingSeparator = allowGrouping

        if let s = formatter.string(from: NSNumber(value: self)) {
            return s
        }

        // Fallback
        formatter.currencyCode = fallbackCode

        let fallbackLocaleID = Locale.availableIdentifiers.first { id in
            let locale = Locale(identifier: id)
            return locale.currency?.identifier == fallbackCode
        }
        let fallbackLocaleForSymbol = Locale(identifier: fallbackLocaleID ?? Locale.current.identifier)
        formatter.currencySymbol = fallbackLocaleForSymbol.currencySymbol ?? fallbackCode

        return formatter.string(from: NSNumber(value: self)) ?? "\(self)"
    }
}
