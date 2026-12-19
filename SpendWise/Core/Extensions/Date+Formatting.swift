import Foundation

extension Date {
    var transactionDisplay: String {
        if Calendar.current.isDateInToday(self) {
            return "Today, " + self.formatted(date: .omitted, time: .shortened)
        } else if Calendar.current.isDateInYesterday(self) {
            return "Yesterday, " + self.formatted(date: .omitted, time: .shortened)
        } else {
            return self.formatted(date: .abbreviated, time: .shortened)
        }
    }

    var monthYearDisplay: String {
        self.formatted(.dateTime.month(.wide).year())
    }

    var shortDateDisplay: String {
        self.formatted(date: .abbreviated, time: .omitted)
    }

    static func from(isoString: String) -> Date? {
        ISO8601DateFormatter().date(from: isoString)
    }
}
