import SwiftUI

// SpendWise typography tokens
// All fonts use Dynamic Type — never hardcode font sizes

extension Font {

    // MARK: - Display
    static let displayLarge  = Font.largeTitle.weight(.bold)
    static let displayMedium = Font.title.weight(.semibold)
    static let displaySmall  = Font.title2.weight(.semibold)

    // MARK: - Headings
    static let headingLarge  = Font.title3.weight(.semibold)
    static let headingMedium = Font.headline            // semibold body weight
    static let headingSmall  = Font.subheadline.weight(.semibold)

    // MARK: - Body
    static let bodyRegular  = Font.body
    static let bodySecondary = Font.callout

    // MARK: - Labels
    static let labelRegular = Font.footnote
    static let labelSmall   = Font.caption
    static let labelTiny    = Font.caption2

    // MARK: - Monospaced (amounts, IDs)
    static let amount = Font.title2.monospacedDigit().weight(.bold)
    static let amountSmall = Font.body.monospacedDigit()
    static let transactionId = Font.caption.monospaced()
}
