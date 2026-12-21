import SwiftUI

@main
struct SpendWiseApp: App {

    init() {
        setupDatabase()
        setupTriggers()
        // Sync starts only after authentication — see AppCoordinator.handleSignIn
    }

    @AppStorage(AppTheme.storageKey) private var theme: AppTheme = .system
    @State private var isShowingSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                AppCoordinatorView()
                    .onOpenURL { url in
                        Task { await DeepLinkRouter.handle(url) }
                    }
                if isShowingSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .preferredColorScheme(theme.colorScheme)
            .task {
                try? await Task.sleep(for: SplashTiming.visibleFor)
                withAnimation(.easeInOut(duration: SplashTiming.fadeOut)) { isShowingSplash = false }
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
