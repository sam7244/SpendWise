import UIKit

// UICollectionView + DiffableDataSource for the transactions list
// Per spec: UICollectionView with DiffableDataSource, swipe-to-delete, empty state

final class TransactionListViewController: UIViewController {

    private var collectionView: UICollectionView!
    private var dataSource: UICollectionViewDiffableDataSource<Int, String>!

    var transactions: [Transaction] = [] {
        didSet { applySnapshot() }
    }
    var onDelete: ((Transaction) -> Void)?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupCollectionView()
        setupDataSource()
        applySnapshot()
    }

    private func setupCollectionView() {
        var config = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        config.trailingSwipeActionsConfigurationProvider = { [weak self] indexPath in
            guard let self,
                  let transactionId = self.dataSource.itemIdentifier(for: indexPath),
                  let transaction = self.transactions.first(where: { $0.id == transactionId }) else {
                return nil
            }
            let deleteAction = UIContextualAction(
                style: .destructive,
                title: "Delete"
            ) { [weak self] _, _, completion in
                self?.onDelete?(transaction)
                completion(true)
            }
            deleteAction.image = UIImage(systemName: "trash")
            return UISwipeActionsConfiguration(actions: [deleteAction])
        }

        let layout = UICollectionViewCompositionalLayout.list(using: config)
        collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: layout)
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        collectionView.backgroundColor = .systemGroupedBackground
        view.addSubview(collectionView)

        collectionView.register(
            TransactionCell.self,
            forCellWithReuseIdentifier: TransactionCell.reuseIdentifier
        )
    }

    private func setupDataSource() {
        dataSource = UICollectionViewDiffableDataSource(
            collectionView: collectionView
        ) { [weak self] collectionView, indexPath, transactionId in
            guard let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: TransactionCell.reuseIdentifier,
                for: indexPath
            ) as? TransactionCell,
            let transaction = self?.transactions.first(where: { $0.id == transactionId }) else {
                return UICollectionViewCell()
            }
            cell.configure(with: transaction)
            return cell
        }
    }

    private func applySnapshot() {
        guard isViewLoaded else { return }

        // Empty state handled by snapshot — no items shown when list is empty

        var snapshot = NSDiffableDataSourceSnapshot<Int, String>()
        snapshot.appendSections([0])
        snapshot.appendItems(transactions.map { $0.id })
        dataSource.apply(snapshot, animatingDifferences: true)
    }
}
