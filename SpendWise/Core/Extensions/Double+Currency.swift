import Foundation

extension Double {
    var inrFormatted: String {
        self.formatted(.currency(code: "INR"))
    }

    var inrFormattedNoDecimal: String {
        self.formatted(.currency(code: "INR").precision(.fractionLength(0)))
    }
}
