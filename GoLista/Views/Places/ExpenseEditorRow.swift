//
//  ExpenseEditorRow.swift
//  GoLista
//
//  Created by You on 09/05/26.
//

import SwiftUI

struct ExpenseEditorRow: View {
    @Binding var expense: Expense
    let currencyCode: String
    var onDelete: () -> Void
    
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Menu {
                    ForEach(ExpenseCategory.allCases) { cat in
                        Button {
                            expense.category = cat
                        } label: {
                            Label(cat.displayName, systemImage: cat.systemImage)
                        }
                    }
                } label: {
                    Image(systemName: expense.category.systemImage)
                        .imageScale(.medium)
                        .frame(width: 28, height: 28)
                        .foregroundStyle(.primary)
                }
                
                TextField("Title", text: $expense.title)
                    .keyboardToolbarDone()
                
                Spacer()
                
                TextField(symbolForCurrency(code: currencyCode) ?? "", text: Binding(
                    get: { expense.amount == 0 ? "" : String(expense.amount) },
                    set: { newCost in
                        expense.amount = Double(newCost.replacingOccurrences(of: ",", with: ".")) ?? 0
                    }
                ))
                .keyboardType(.decimalPad)
                .keyboardToolbarDone()
                .frame(width: 90)
                .multilineTextAlignment(.trailing)
                
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
                .foregroundStyle(.red)
            }
            
            DatePicker("Date", selection: $expense.date, displayedComponents: .date)
                .datePickerStyle(.compact)
                .labelsHidden()
                .tint(colorScheme == .dark ? Color.appToolbarTint.opacity(0.85) : Color.appToolbarTint)
        }
    }
}
