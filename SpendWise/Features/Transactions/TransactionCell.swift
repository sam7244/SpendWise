import UIKit

final class TransactionCell: UICollectionViewListCell {
    static let reuseIdentifier = "TransactionCell"

    private let titleLabel = UILabel()
    private let amountLabel = UILabel()
    private let dateLabel = UILabel()
    private let typeIcon = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) not supported") // swiftlint:disable:this fatal_error_message
    }

    private func setupViews() {
        // Use content configuration for standard content — per HIG
        var config = defaultContentConfiguration()
        contentConfiguration = config
        // Additional layout handled in configure(with:)
        _ = config
    }

    func configure(with transaction: Transaction) {
        var config = defaultContentConfiguration()

        config.text = transaction.title
        config.secondaryText = transaction.note ?? (Date.from(isoString: transaction.transactionDate)?.transactionDisplay ?? transaction.transactionDate)

        let isCredit = transaction.type == .credit
        let symbol = isCredit ? "arrow.down.circle.fill" : "arrow.up.circle.fill"
        let color: UIColor = isCredit ? .systemGreen : .systemRed
        config.image = UIImage(systemName: symbol)
        config.imageProperties.tintColor = color

        contentConfiguration = config

        // Amount label in accessories
        var amountConfig = UIListContentConfiguration.valueCell()
        amountConfig.text = transaction.amount.inrFormatted
        amountConfig.textProperties.color = isCredit ? .systemGreen : .systemRed
        amountConfig.textProperties.font = .preferredFont(forTextStyle: .subheadline)

        accessories = [
            .customView(
                configuration: .init(
                    customView: makeAmountLabel(
                        amount: transaction.amount,
                        isCredit: isCredit
                    ),
                    placement: .trailing()
                )
            )
        ]
    }

    private func makeAmountLabel(amount: Double, isCredit: Bool) -> UILabel {
        let label = UILabel()
        label.text = (isCredit ? "+" : "-") + amount.inrFormatted
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = isCredit ? .systemGreen : .systemRed
        label.accessibilityLabel = (isCredit ? "received" : "spent") + " " + amount.inrFormatted
        return label
    }
}

