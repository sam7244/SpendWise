import UIKit
import PDFKit
import OSLog

@MainActor
final class PDFExportManager {
    static let shared = PDFExportManager()
    private init() {}

    func exportTransactions(userId: String, repository: TransactionRepository) async {
        do {
            let transactions = try await repository.fetchAll(userId: userId)
            let pdfData = buildPDF(from: transactions)
            share(pdfData: pdfData)
        } catch {
            Logger.sync.error("PDF export failed: \(error.localizedDescription)")
        }
    }

    private func buildPDF(from transactions: [SpendWise.Transaction]) -> Data {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842))
        return renderer.pdfData { context in
            context.beginPage()
            let title = "SpendWise Transaction Report"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.preferredFont(forTextStyle: .title1),
                .foregroundColor: UIColor.label
            ]
            title.draw(at: CGPoint(x: 40, y: 40), withAttributes: attributes)

            var yPosition: CGFloat = 100
            let bodyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.preferredFont(forTextStyle: .body),
                .foregroundColor: UIColor.label
            ]
            let captionAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.preferredFont(forTextStyle: .caption1),
                .foregroundColor: UIColor.secondaryLabel
            ]

            for transaction in transactions.prefix(50) {
                if yPosition > 780 {
                    context.beginPage()
                    yPosition = 40
                }
                let line = "\(transaction.title) — \(transaction.amount.inrFormatted)"
                line.draw(at: CGPoint(x: 40, y: yPosition), withAttributes: bodyAttributes)
                yPosition += 20

                let dateStr = transaction.transactionDate
                dateStr.draw(at: CGPoint(x: 60, y: yPosition), withAttributes: captionAttributes)
                yPosition += 28
            }
        }
    }

    private func share(pdfData: Data) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let viewController = windowScene.windows.first?.rootViewController else { return }

        let tmpURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpendWise_Report.pdf")
        try? pdfData.write(to: tmpURL)

        let activityVC = UIActivityViewController(
            activityItems: [tmpURL],
            applicationActivities: nil
        )
        viewController.present(activityVC, animated: true)
    }
}

