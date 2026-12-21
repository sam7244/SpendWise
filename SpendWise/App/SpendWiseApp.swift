import SwiftUI

@main
struct SpendWiseApp: App {

    init() {
        setupDatabase()
        setupTriggers()
        // Sync starts only after authentication — see AppCoordinator.handleSignIn
    }

    var body: some Scene {
        WindowGroup {
            AppCoordinatorView()
                .onOpenURL { url in
                    Task { await DeepLinkRouter.handle(url) }
                }
        }
    }

    private func setupDatabase() {
        _ = DatabaseManager.shared  // runs migrations
    }

    private func setupTriggers() {
        let dbQueue = DatabaseManager.shared.dbQueue
        let builder = TriggerBuilder(dbQueue: dbQueue)

        // Register CDC triggers for every sync table
        for config in SyncTableRegistry.shared.syncTables {
            try? builder.registerTriggers(
                tableName: config.tableName,
                columns: config.columns,
                columnTypes: config.columnTypes
            )
        }
    }
}
