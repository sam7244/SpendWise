import SwiftUI

// SpendWise semantic color tokens
// All colors respect Dark Mode — never use hardcoded hex values in views

extension Color {

    // MARK: - Backgrounds
    static let appBackground         = Color(.systemBackground)
    static let groupedAppBackground  = Color(.systemGroupedBackground)
    static let secondaryAppBackground = Color(.secondarySystemBackground)
    static let tertiaryAppBackground  = Color(.tertiarySystemBackground)
    static let cardBackground         = Color(.secondarySystemGroupedBackground)

    // MARK: - Labels
    static let primaryLabel    = Color(.label)
    static let secondaryLabel  = Color(.secondaryLabel)
    static let tertiaryLabel   = Color(.tertiaryLabel)
    static let placeholderText = Color(.placeholderText)

    // MARK: - Separators
    static let appSeparator     = Color(.separator)
    static let opaqueSeparator  = Color(.opaqueSeparator)

    // MARK: - Transaction types
    static let creditColor = Color.green   // income / received
    static let debitColor  = Color.red     // expense / spent

    // MARK: - Status
    static let statusPending  = Color.orange
    static let statusSuccess  = Color.green
    static let statusFailed   = Color.red

    // MARK: - Budget ring
    static let budgetSafe     = Color.accentColor
    static let budgetWarning  = Color.orange
    static let budgetOverdue  = Color.red

    // MARK: - Fills (system)
    static let systemGray5Fill = Color(.systemGray5)
    static let systemGray6Fill = Color(.systemGray6)
}
