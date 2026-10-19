import SwiftUI

/// A labeled numeric input row for forms.
struct NumberField: View {
    let label: String
    @Binding var value: Double
    var unit: String = ""
    var precision: Int = 3

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            TextField(label, value: $value, format: .number.precision(.fractionLength(0...precision)))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 110)
            if !unit.isEmpty {
                Text(unit).foregroundStyle(.secondary).frame(minWidth: 34, alignment: .leading)
            }
        }
    }
}

/// Optional numeric input; empty means "not set".
struct OptionalNumberField: View {
    let label: String
    @Binding var value: Double?
    var unit: String = ""
    var placeholder: String = "—"

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            TextField(placeholder, value: $value, format: .number.precision(.fractionLength(0...1)))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 110)
            if !unit.isEmpty {
                Text(unit).foregroundStyle(.secondary).frame(minWidth: 34, alignment: .leading)
            }
        }
    }
}

struct StatTile: View {
    let title: String
    let value: String
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title.uppercased()).font(.mono(9.5, .medium)).tracking(0.6).foregroundStyle(.secondary)
            Text(value).font(.display(21, .semibold, relativeTo: .body)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.7)
            if let detail { Text(detail).font(.mono(9.5, .regular)).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Brand.surface, in: RoundedRectangle(cornerRadius: Brand.radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Brand.radius, style: .continuous).strokeBorder(Brand.hairline))
    }
}

extension Double {
    func fmt(_ digits: Int = 1) -> String {
        formatted(.number.precision(.fractionLength(digits)))
    }
}

extension View {
    /// Number pads have no return key: add a Done button above the keyboard
    /// and let a downward swipe dismiss it.
    func keyboardDoneButton() -> some View {
        self
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                    .fontWeight(.semibold)
                }
            }
    }
}
