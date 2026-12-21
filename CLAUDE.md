# SpendWise — iOS Personal Finance Tracker
## Claude Code Project Specification

---

## Project overview

SpendWise is a production-grade personal finance tracking iOS app built with Swift, SwiftUI, UIKit,
and Supabase as the backend. The app features an offline-first CDC (Change Data Capture) sync engine
using SQLite triggers, real-time WebSocket balance updates via Supabase Realtime, and UPI deep link
payment integration with full edge case handling.

The offline sync architecture is a direct port of a production CDC system built for Sclera VDMS —
adapted from a local-network MySQL target to a cloud Supabase target.

---

## Tech stack

| Layer | Technology |
|---|---|
| Language | Swift 5.9+ |
| Minimum deployment | iOS 16.0 |
| UI framework | SwiftUI (primary) + UIKit (UICollectionView, custom views) |
| Local database | GRDB (SQLite wrapper) |
| Remote backend | Supabase (PostgreSQL + Auth + Realtime + Edge Functions) |
| Real-time | Supabase Realtime WebSocket channel |
| Payments | UPI deep link (upi:// URL scheme) |
| Charts | Swift Charts (iOS 16+) |
| Architecture | MVVM + Clean Architecture layers |
| Navigation | Coordinator pattern |
| Concurrency | Swift async/await + actors throughout — no DispatchQueue, no Combine |
| Dependency injection | Protocol-based constructor injection |
| Testing | XCTest unit tests for all ViewModels and UseCases |

---

## Folder structure

```
SpendWise/
├── App/
│   ├── SpendWiseApp.swift
│   ├── AppCoordinator.swift
│   └── DeepLinkRouter.swift           # spendwise:// URLs (UPI + auth callbacks) via .onOpenURL
│
├── Core/
│   ├── Network/
│   │   ├── SupabaseClient.swift
│   │   ├── APIClient.swift            # Alamofire session + URLCache (Edge Functions, PostgREST reads)
│   │   ├── RealtimeManager.swift      # WebSocket channel manager
│   │   └── NetworkMonitor.swift       # NWPathMonitor actor
│   ├── Database/
│   │   ├── DatabaseManager.swift      # GRDB setup + migrations
│   │   ├── TriggerBuilder.swift       # CDC trigger generation (INSERT + UPDATE)
│   │   ├── SyncManager.swift          # CDC sync orchestrator
│   │   ├── PayloadGenerator.swift     # generatePushPayload() — reads changed != '{}'
│   │   ├── SyncTableRegistry.swift    # Table + column registry (replaces globalTimestampTable)
│   │   ├── ColumnNameMapper.swift     # camelCase (SQLite) <-> snake_case (Postgres)
│   │   └── ServerRowWriter.swift      # Saves pulled / Realtime rows with flag = 1
│   ├── Keychain/
│   │   └── KeychainManager.swift
│   └── Extensions/
│       ├── Date+Formatting.swift
│       ├── Double+Currency.swift
│       └── Color+Theme.swift
│
├── Domain/
│   ├── Models/
│   │   ├── Transaction.swift
│   │   ├── Budget.swift
│   │   ├── Category.swift
│   │   ├── User.swift
│   │   └── UPIPayment.swift
│   ├── Repositories/
│   │   ├── TransactionRepository.swift
│   │   ├── BudgetRepository.swift
│   │   └── AuthRepository.swift
│   └── UseCases/
│       ├── FetchTransactionsUseCase.swift
│       ├── AddTransactionUseCase.swift
│       ├── InitiateUPIPaymentUseCase.swift
│       └── VerifyUPIPaymentUseCase.swift
│
├── Data/
│   ├── Local/
│   │   ├── TransactionLocalRepository.swift
│   │   ├── BudgetLocalRepository.swift
│   │   └── Migrations/
│   │       ├── Migration_v1.swift     # Initial schema with changed + flag columns
│   │       └── Migration_v2.swift     # Add upi_payments table
│   └── Remote/
│       ├── SyncRemoteDataSource.swift # push / pull through APIClient
│       └── AuthRemoteRepository.swift
│
├── Features/
│   ├── Auth/
│   │   ├── AuthCoordinator.swift
│   │   ├── LoginView.swift
│   │   ├── LoginViewModel.swift
│   │   ├── SignUpView.swift
│   │   └── SignUpViewModel.swift
│   │
│   ├── Dashboard/
│   │   ├── DashboardCoordinator.swift
│   │   ├── DashboardView.swift
│   │   ├── DashboardViewModel.swift
│   │   └── Components/
│   │       ├── BalanceCardView.swift
│   │       ├── SpendingRingView.swift
│   │       ├── RecentTransactionsView.swift
│   │       ├── MonthlyBarChartView.swift
│   │       └── CategoryPieChartView.swift
│   │
│   ├── Transactions/
│   │   ├── TransactionsCoordinator.swift
│   │   ├── TransactionsView.swift
│   │   ├── TransactionsViewModel.swift
│   │   ├── TransactionListViewController.swift  # UICollectionView + DiffableDataSource
│   │   ├── TransactionCell.swift
│   │   ├── AddTransaction/
│   │   │   ├── AddTransactionView.swift
│   │   │   └── AddTransactionViewModel.swift
│   │   └── Filter/
│   │       ├── FilterView.swift
│   │       └── FilterViewModel.swift
│   │
│   ├── Budget/
│   │   ├── BudgetCoordinator.swift
│   │   ├── BudgetView.swift
│   │   ├── BudgetViewModel.swift
│   │   └── Components/
│   │       ├── BudgetProgressCard.swift
│   │       └── BudgetRingView.swift
│   │
│   ├── Payment/
│   │   ├── PaymentCoordinator.swift
│   │   ├── PaymentView.swift
│   │   ├── PaymentViewModel.swift
│   │   ├── UPIDeepLinkHandler.swift
│   │   ├── UPICallbackHandler.swift
│   │   ├── PaymentStatusView.swift
│   │   └── Components/
│   │       ├── UPIAppPickerView.swift
│   │       └── PaymentAmountInputView.swift
│   │
│   ├── Analytics/
│   │   ├── AnalyticsCoordinator.swift
│   │   ├── AnalyticsView.swift
│   │   ├── AnalyticsViewModel.swift
│   │   └── PDFExportManager.swift
│   │
│   └── Settings/
│       ├── SettingsCoordinator.swift
│       ├── SettingsView.swift
│       └── SettingsViewModel.swift
│
├── DesignSystem/
│   ├── Colors.swift
│   ├── Typography.swift
│   ├── Components/
│   │   ├── PrimaryButton.swift
│   │   ├── SecondaryButton.swift
│   │   ├── InputField.swift
│   │   ├── SyncBannerView.swift
│   │   └── LoadingView.swift
│   └── Modifiers/
│       └── CardModifier.swift
│
├── Resources/
│   ├── Assets.xcassets
│   ├── Info.plist
│   └── Localizable.strings
│
└── Tests/
    ├── SpendWiseTests/
    │   ├── ViewModels/
    │   │   ├── DashboardViewModelTests.swift
    │   │   ├── TransactionsViewModelTests.swift
    │   │   └── PaymentViewModelTests.swift
    │   ├── CDC/
    │   │   ├── TriggerBuilderTests.swift
    │   │   └── PayloadGeneratorTests.swift
    │   └── Mocks/
    │       ├── MockTransactionRepository.swift
    │       └── MockNetworkMonitor.swift
    └── SpendWiseUITests/
        └── PaymentFlowUITests.swift
```

---

## CDC sync architecture

This is the core of the app — a Change Data Capture system using SQLite triggers.
It is a direct adaptation of the production sync engine from Sclera VDMS.

### How it works end to end

```
1. App writes a row locally (INSERT or UPDATE)
   → SQLite trigger fires automatically
   → Trigger writes JSON diff of changed fields into the `changed` column on that same row
   → Trigger stamps millisecond timestamp
   → flag = 0 means "local write" — trigger only fires when flag = 0

2. Device comes online (NWPathMonitor detects path.status == .satisfied)
   → SyncManager.startPush() is called
   → PayloadGenerator.generatePushPayload() runs:
       → reads SyncTableRegistry for the list of tables to sync
       → for each table: SELECT * WHERE changed != '{}'
       → builds payload array: [{ tablename, changes: [{ primaryKey, ...changedFields }] }]
   → POST payload to Supabase Edge Function (sync-push)

3. Supabase Edge Function receives payload
   → For each table entry: supabase.from(tablename).upsert(changes)
   → Returns 200 on success

4. App receives 200
   → Sets changed = '{}' on all rows that were pushed
   → Sync cycle complete

5. Supabase Realtime pushes server changes DOWN to device
   → RealtimeManager receives INSERT/UPDATE event
   → Writes row locally with flag = 1
   → Trigger condition (WHEN NEW.flag = 0 / WHEN OLD.flag = NEW.flag) does NOT fire
   → Server-originated data is never pushed back up — cycle broken
```

### The flag column — sync cycle prevention

```
flag = 0 → written by the device locally → trigger FIRES → marks changed
flag = 1 → written by sync engine when saving server data → trigger DOES NOT fire

INSERT trigger condition:  WHEN NEW.flag = 0
UPDATE trigger condition:  WHEN OLD.flag = NEW.flag
  (if sync engine sets flag=1 during save, OLD.flag=0 != NEW.flag=1 → trigger skips)
```

### The changed column — JSON diff, not full row

```
On INSERT: changed = all columns as JSON object
On UPDATE: changed = only the fields that differ between OLD and NEW

Example — user edits only the title and note of a transaction:
  changed = '{"title": "Dinner at Meesho", "note": "team lunch"}'
  
Example — UPI payment verified:
  changed = '{"status": "completed", "upiTransactionId": "ABC123", "upiRefId": "XYZ"}'

JSON columns get recursive diff:
  Only changed keys within the JSON object are included
  Removed keys are set to "null" string
  New keys are included with their value
```

### Payload structure sent to Supabase

```json
[
  {
    "tablename": "transactions",
    "changes": [
      {
        "id": "uuid-abc",
        "status": "completed",
        "upiTransactionId": "TXN123",
        "upiRefId": "REF456",
        "updatedAt": "1703123456789"
      },
      {
        "id": "uuid-def",
        "title": "Groceries",
        "amount": 850.00,
        "categoryId": "uuid-cat-1"
      }
    ]
  },
  {
    "tablename": "upi_payments",
    "changes": [
      {
        "id": "uuid-upi-1",
        "verifiedStatus": "success",
        "verifiedAt": "1703123456789",
        "upiTransactionId": "TXN123"
      }
    ]
  }
]
```

---

## SQLite schema

Every synced table MUST have these three columns in addition to its own columns:

```sql
changed   TEXT NOT NULL DEFAULT '{}'   -- JSON diff of changed fields
flag      INTEGER NOT NULL DEFAULT 0   -- 0=local write, 1=server write
timestamp TEXT                         -- millisecond unix timestamp of last change
```

### Full schema

```sql
-- transactions
CREATE TABLE IF NOT EXISTS transactions (
  id              TEXT PRIMARY KEY,
  userId          TEXT NOT NULL,
  categoryId      TEXT,
  title           TEXT NOT NULL,
  amount          REAL NOT NULL,
  type            TEXT NOT NULL,          -- 'debit' | 'credit'
  paymentMethod   TEXT,                   -- 'upi' | 'cash' | 'card' | 'netbanking' | 'manual'
  upiTransactionId TEXT,
  upiRefId        TEXT,
  status          TEXT NOT NULL DEFAULT 'completed',  -- 'pending' | 'completed' | 'failed'
  note            TEXT,
  transactionDate TEXT NOT NULL,
  createdAt       TEXT NOT NULL,
  updatedAt       TEXT NOT NULL,
  clientId        TEXT UNIQUE,            -- device-generated idempotency key
  changed         TEXT NOT NULL DEFAULT '{}',
  flag            INTEGER NOT NULL DEFAULT 0,
  timestamp       TEXT
);

-- budgets
CREATE TABLE IF NOT EXISTS budgets (
  id          TEXT PRIMARY KEY,
  userId      TEXT NOT NULL,
  categoryId  TEXT,
  amount      REAL NOT NULL,
  period      TEXT NOT NULL,             -- 'monthly' | 'weekly'
  month       INTEGER,
  year        INTEGER,
  createdAt   TEXT NOT NULL,
  changed     TEXT NOT NULL DEFAULT '{}',
  flag        INTEGER NOT NULL DEFAULT 0,
  timestamp   TEXT
);

-- upi_payments
CREATE TABLE IF NOT EXISTS upi_payments (
  id                TEXT PRIMARY KEY,
  userId            TEXT NOT NULL,
  transactionId     TEXT,
  amount            REAL NOT NULL,
  payeeUpi          TEXT NOT NULL,
  upiTransactionId  TEXT,
  upiRefId          TEXT,
  callbackStatus    TEXT,
  verifiedStatus    TEXT NOT NULL DEFAULT 'pending',
  initiatedAt       TEXT NOT NULL,
  verifiedAt        TEXT,
  rawCallbackParams TEXT,                -- JSON string for debugging
  changed           TEXT NOT NULL DEFAULT '{}',
  flag              INTEGER NOT NULL DEFAULT 0,
  timestamp         TEXT
);

-- categories (pulled from server, not pushed — no CDC columns needed)
CREATE TABLE IF NOT EXISTS categories (
  id        TEXT PRIMARY KEY,
  userId    TEXT,
  name      TEXT NOT NULL,
  icon      TEXT NOT NULL,
  color     TEXT NOT NULL,
  isDefault INTEGER NOT NULL DEFAULT 0
);

-- sync_table_registry (replaces Sclera's globalTimestampTable)
-- stores which tables participate in CDC sync
CREATE TABLE IF NOT EXISTS sync_table_registry (
  id        INTEGER PRIMARY KEY AUTOINCREMENT,
  tables    TEXT NOT NULL  -- JSON array: ["transactions","budgets","upi_payments"]
);
```

---

## Core implementation files

### `Core/Database/TriggerBuilder.swift`

This is a direct port of the Sclera trigger generation logic.
Adapted for GRDB and SpendWise table names.

```swift
import GRDB
import Foundation

// Column type hint for JSON-aware trigger generation
enum ColumnType {
    case standard
    case json
}

final class TriggerBuilder {

    private let dbQueue: DatabaseQueue

    init(dbQueue: DatabaseQueue) {
        self.dbQueue = dbQueue
    }

    // Call once per table during app launch after migrations
    func registerTriggers(
        tableName: String,
        columns: [String],
        columnTypes: [String: ColumnType] = [:],
        batchIndex: Int = 0
    ) throws {
        let insertSQL = buildInsertTrigger(
            tableName: tableName,
            columns: columns,
            columnTypes: columnTypes,
            batchIndex: batchIndex
        )
        let updateSQL = buildUpdateTrigger(
            tableName: tableName,
            columns: columns,
            columnTypes: columnTypes,
            batchIndex: batchIndex
        )

        try dbQueue.write { db in
            try db.execute(sql: insertSQL)
            try db.execute(sql: updateSQL)
        }
    }

    // MARK: - INSERT trigger
    // Fires AFTER INSERT WHEN NEW.flag = 0
    // Captures all columns as JSON into changed column
    // Stamps millisecond timestamp

    private func buildInsertTrigger(
        tableName: String,
        columns: [String],
        columnTypes: [String: ColumnType],
        batchIndex: Int
    ) -> String {
        let primaryKeys = getPrimaryKeys(for: tableName)
        let triggerName = "insert_\(tableName)_batch\(batchIndex)"

        var sql = "DROP TRIGGER IF EXISTS \(triggerName);\n"
        sql += "CREATE TRIGGER IF NOT EXISTS \(triggerName)\n"
        sql += "AFTER INSERT ON \(tableName)\n"
        sql += "FOR EACH ROW\n"
        sql += "WHEN NEW.flag = 0\n"
        sql += "BEGIN\n"
        sql += "  UPDATE \(tableName)\n"
        sql += "  SET changed = json_patch(COALESCE(changed, '{}'), json_object(\n"

        for (index, column) in columns.enumerated() {
            if columnTypes[column] == .json {
                sql += "    '\(column)', CASE\n"
                sql += "      WHEN json_valid(NEW.\(column)) THEN (\n"
                sql += "        SELECT json_group_object(key, value)\n"
                sql += "        FROM (\n"
                sql += "          SELECT key, json_extract(NEW.\(column), '$.' || key) AS value\n"
                sql += "          FROM json_each(NEW.\(column))\n"
                sql += "        )\n"
                sql += "      )\n"
                sql += "      ELSE NEW.\(column)\n"
                sql += "    END"
            } else {
                sql += "    '\(column)', NEW.\(column)"
            }
            sql += index < columns.count - 1 ? ",\n" : "\n"
        }

        sql += "  )),\n"
        sql += "  timestamp = (strftime('%s', 'now') || substr(strftime('%f', 'now'), 4))\n"
        sql += "  WHERE \(primaryKeys.map { "\($0) = NEW.\($0)" }.joined(separator: " AND "));\n"
        sql += "END;"
        return sql
    }

    // MARK: - UPDATE trigger
    // Fires AFTER UPDATE WHEN OLD.flag = NEW.flag
    // Captures only changed fields as JSON diff
    // Handles JSON column recursive diffing

    private func buildUpdateTrigger(
        tableName: String,
        columns: [String],
        columnTypes: [String: ColumnType],
        batchIndex: Int
    ) -> String {
        let primaryKeys = getPrimaryKeys(for: tableName)
        let triggerName = "update_\(tableName)_batch\(batchIndex)"

        var sql = "DROP TRIGGER IF EXISTS \(triggerName);\n"
        sql += "CREATE TRIGGER IF NOT EXISTS \(triggerName)\n"
        sql += "AFTER UPDATE ON \(tableName)\n"
        sql += "FOR EACH ROW\n"
        sql += "WHEN OLD.flag = NEW.flag\n"   // only fires on local writes — not server writes
        sql += "BEGIN\n"
        sql += "  UPDATE \(tableName)\n"
        sql += "  SET changed = json_patch(\n"
        sql += "    COALESCE(changed, '{}'),\n"
        sql += "    json_object(\n"

        for (index, column) in columns.enumerated() {
            if columnTypes[column] == .json {
                // Recursive JSON diff — captures only changed keys within the JSON object
                sql += "      '\(column)', CASE\n"
                sql += "        WHEN json_valid(NEW.\(column)) AND json_valid(OLD.\(column)) AND NEW.\(column) != OLD.\(column) THEN (\n"
                sql += "          SELECT json_group_object(key, CASE WHEN json_valid(value) THEN json(value) ELSE value END)\n"
                sql += "          FROM (\n"
                sql += "            SELECT key, json_extract(NEW.\(column), '$.' || key) AS value\n"
                sql += "            FROM json_each(NEW.\(column))\n"
                sql += "            WHERE json_extract(OLD.\(column), '$.' || key) IS NULL\n"
                sql += "               OR json_extract(NEW.\(column), '$.' || key) != json_extract(OLD.\(column), '$.' || key)\n"
                sql += "            UNION ALL\n"
                sql += "            SELECT key, '\"null\"' AS value\n"
                sql += "            FROM json_each(OLD.\(column))\n"
                sql += "            WHERE json_extract(NEW.\(column), '$.' || key) IS NULL\n"
                sql += "          )\n"
                sql += "        )\n"
                sql += "        WHEN NEW.\(column) IS NOT NULL AND OLD.\(column) IS NULL THEN NEW.\(column)\n"
                sql += "        WHEN NEW.\(column) IS NULL AND OLD.\(column) IS NOT NULL THEN 'null'\n"
                sql += "        ELSE json_extract(COALESCE(changed, '{}'), '$.\(column)')\n"
                sql += "      END"
            } else {
                // Standard column — only include if value actually changed
                sql += "      '\(column)', CASE\n"
                sql += "        WHEN NEW.\(column) != OLD.\(column) THEN NEW.\(column)\n"
                sql += "        WHEN NEW.\(column) IS NOT NULL AND OLD.\(column) IS NULL THEN NEW.\(column)\n"
                sql += "        WHEN NEW.\(column) IS NULL AND OLD.\(column) IS NOT NULL THEN 'null'\n"
                sql += "        ELSE json_extract(COALESCE(changed, '{}'), '$.\(column)')\n"
                sql += "      END"
            }
            sql += index < columns.count - 1 ? ",\n" : "\n"
        }

        sql += "    )\n"
        sql += "  ),\n"
        sql += "  timestamp = (strftime('%s', 'now') || substr(strftime('%f', 'now'), 4))\n"
        sql += "  WHERE \(primaryKeys.map { "\($0) = NEW.\($0)" }.joined(separator: " AND "));\n"
        sql += "END;"
        return sql
    }

    // Read primary key column names directly from SQLite table_info pragma
    private func getPrimaryKeys(for tableName: String) -> [String] {
        var keys: [String] = []
        try? dbQueue.read { db in
            let rows = try Row.fetchAll(db, sql: "PRAGMA table_info(\(tableName))")
            keys = rows
                .filter { $0["pk"] as Int > 0 }
                .sorted { ($0["pk"] as Int) < ($1["pk"] as Int) }
                .map { $0["name"] as String }
        }
        return keys
    }
}
```

### `Core/Database/SyncTableRegistry.swift`

```swift
import GRDB
import Foundation

// Defines which tables participate in CDC sync and which columns to track
// Replaces Sclera's globalTimestampTable

struct SyncTableConfig {
    let tableName: String
    let columns: [String]                        // columns to include in changed JSON
    let columnTypes: [String: ColumnType]        // mark JSON columns for recursive diff
}

final class SyncTableRegistry {

    static let shared = SyncTableRegistry()

    // Tables that participate in CDC push sync
    // categories is NOT here — it is pull-only from server
    let syncTables: [SyncTableConfig] = [
        SyncTableConfig(
            tableName: "transactions",
            columns: [
                "userId", "categoryId", "title", "amount", "type",
                "paymentMethod", "upiTransactionId", "upiRefId",
                "status", "note", "transactionDate", "updatedAt", "clientId"
            ],
            columnTypes: [:]
        ),
        SyncTableConfig(
            tableName: "budgets",
            columns: ["userId", "categoryId", "amount", "period", "month", "year"],
            columnTypes: [:]
        ),
        SyncTableConfig(
            tableName: "upi_payments",
            columns: [
                "userId", "transactionId", "amount", "payeeUpi",
                "upiTransactionId", "upiRefId", "callbackStatus",
                "verifiedStatus", "initiatedAt", "verifiedAt", "rawCallbackParams"
            ],
            columnTypes: ["rawCallbackParams": .json]
        )
    ]

    // Table names as array — used by PayloadGenerator
    var tableNames: [String] {
        syncTables.map { $0.tableName }
    }

    private init() {}
}
```

### `Core/Database/PayloadGenerator.swift`

```swift
import GRDB
import Foundation

// Reads all rows WHERE changed != '{}' from each sync table
// Builds the push payload for the Supabase Edge Function
// Direct port of Sclera's generatePushPayload()

final class PayloadGenerator {

    private let dbQueue: DatabaseQueue
    private let registry: SyncTableRegistry

    init(dbQueue: DatabaseQueue, registry: SyncTableRegistry = .shared) {
        self.dbQueue = dbQueue
        self.registry = registry
    }

    func generatePushPayload() -> [[String: Any]] {
        var finalPayload: [[String: Any]] = []

        for config in registry.syncTables {
            let changes = fetchChanges(for: config.tableName)
            if !changes.isEmpty {
                finalPayload.append([
                    "tablename": config.tableName,
                    "changes": changes
                ])
            }
        }

        return finalPayload
    }

    // Returns all changed row objects for a table
    // Each object contains: primaryKey + changed fields only
    private func fetchChanges(for tableName: String) -> [[String: Any]] {
        var results: [[String: Any]] = []

        try? dbQueue.read { db in
            // Fetch primary key column name for this table
            let pkRows = try Row.fetchAll(db, sql: "PRAGMA table_info(\(tableName))")
            let primaryKeys = pkRows
                .filter { $0["pk"] as Int > 0 }
                .map { $0["name"] as String }

            // Select only rows with pending changes
            let rows = try Row.fetchAll(
                db,
                sql: "SELECT * FROM \(tableName) WHERE changed != '{}'"
            )

            for row in rows {
                var changeObject: [String: Any] = [:]

                // Always include primary key(s)
                for pk in primaryKeys {
                    changeObject[pk] = row[pk] as String? ?? ""
                }

                // Parse changed JSON and merge into changeObject
                if let changedStr = row["changed"] as String?,
                   let data = changedStr.data(using: .utf8),
                   let jsonObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    for (key, value) in jsonObj {
                        changeObject[key] = value
                    }
                }

                results.append(changeObject)
            }
        }

        return results
    }
}
```

### `Core/Database/SyncManager.swift`

```swift
import Foundation
import GRDB

// Orchestrates the full CDC sync cycle:
// 1. Wait for network
// 2. Push local changes (changed != '{}')
// 3. On 200: clear changed = '{}'
// 4. Pull server changes via Realtime (handled separately by RealtimeManager)

actor SyncManager {
    static let shared = SyncManager()

    private let dbQueue = DatabaseManager.shared.dbQueue
    private let networkMonitor = NetworkMonitor.shared
    private let payloadGenerator: PayloadGenerator
    private var syncTask: Task<Void, Never>?
    private(set) var isSyncing: Bool = false

    private init() {
        self.payloadGenerator = PayloadGenerator(dbQueue: DatabaseManager.shared.dbQueue)
    }

    func startBackgroundSync() {
        syncTask = Task.detached(priority: .utility) { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.networkMonitor.waitForConnection()
                await self.performPushSync()
                try? await Task.sleep(nanoseconds: 30_000_000_000) // 30s interval
            }
        }
    }

    func stopSync() {
        syncTask?.cancel()
        syncTask = nil
    }

    // Trigger immediate sync — call after UPI payment verification
    func syncNow() async {
        await performPushSync()
    }

    // MARK: - Push cycle

    private func performPushSync() async {
        guard await networkMonitor.isConnected, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }

        let payload = payloadGenerator.generatePushPayload()
        guard !payload.isEmpty else { return }

        do {
            try await pushToSupabase(payload: payload)
            clearChangedColumns(for: payload)
        } catch {
            // Network failed mid-push — changes remain in changed column
            // Will retry on next sync cycle automatically
            print("[SyncManager] Push failed: \(error) — will retry")
        }
    }

    // POST payload to Supabase Edge Function
    private func pushToSupabase(payload: [[String: Any]]) async throws {
        guard let url = URL(string: "\(SupabaseConfig.url)/functions/v1/sync-push") else { return }

        let session = await SupabaseClient.shared.client.session
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw SyncError.pushFailed
        }
    }

    // Clear changed = '{}' on all rows that were pushed
    // Called only after confirmed 200 from server
    private func clearChangedColumns(for payload: [[String: Any]]) {
        try? dbQueue.write { db in
            for tablePayload in payload {
                guard let tableName = tablePayload["tablename"] as? String,
                      let changes = tablePayload["changes"] as? [[String: Any]] else { continue }

                // Get primary key for this table
                let pkRows = try Row.fetchAll(db, sql: "PRAGMA table_info(\(tableName))")
                let primaryKeys = pkRows
                    .filter { $0["pk"] as Int > 0 }
                    .map { $0["name"] as String }

                guard let pk = primaryKeys.first else { continue }

                // Clear changed column for each pushed row
                for change in changes {
                    guard let pkValue = change[pk] as? String else { continue }
                    try db.execute(
                        sql: "UPDATE \(tableName) SET changed = '{}' WHERE \(pk) = ?",
                        arguments: [pkValue]
                    )
                }
            }
        }
    }

    enum SyncError: Error {
        case pushFailed
    }
}
```

### `Core/Network/NetworkMonitor.swift`

```swift
import Network
import Foundation

actor NetworkMonitor {
    static let shared = NetworkMonitor()

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.spendwise.network")
    private(set) var isConnected: Bool = false
    private var continuations: [UUID: CheckedContinuation<Void, Never>] = [:]

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            Task { await self?.handlePathUpdate(path) }
        }
        monitor.start(queue: queue)
    }

    private func handlePathUpdate(_ path: NWPath) {
        isConnected = path.status == .satisfied
        if isConnected {
            for (_, continuation) in continuations { continuation.resume() }
            continuations.removeAll()
        }
    }

    // Suspend caller until network available — same pattern as Sclera reconnect logic
    func waitForConnection() async {
        guard !isConnected else { return }
        let id = UUID()
        await withCheckedContinuation { continuation in
            continuations[id] = continuation
        }
    }
}
```

### `App/SpendWiseApp.swift`

```swift
import SwiftUI

@main
struct SpendWiseApp: App {

    init() {
        setupDatabase()
        setupTriggers()
        setupSync()
    }

    var body: some Scene {
        WindowGroup {
            AppCoordinator()
        }
    }

    private func setupDatabase() {
        _ = DatabaseManager.shared  // runs migrations
    }

    private func setupTriggers() {
        let db = DatabaseManager.shared.dbQueue
        let builder = TriggerBuilder(dbQueue: db)

        // Register CDC triggers for every sync table
        for config in SyncTableRegistry.shared.syncTables {
            try? builder.registerTriggers(
                tableName: config.tableName,
                columns: config.columns,
                columnTypes: config.columnTypes
            )
        }
    }

    private func setupSync() {
        Task {
            await SyncManager.shared.startBackgroundSync()
        }
    }
}
```

---

## Implementation notes (current code — these supersede the snippets above where they differ)

- **Naming boundary:** local columns are camelCase, Postgres columns are snake_case. `PayloadGenerator`
  converts keys to snake_case on push; `ServerRowWriter` converts back on pull and Realtime. Never send
  camelCase keys to Supabase.
- **sync-push applies partial changes safely:** each change is an UPDATE of the caller's row, falling back
  to INSERT. A bulk `upsert` would overwrite the columns a partial change does not carry.
- **Clearing `changed`:** only rows whose `changed` still equals the pushed snapshot are cleared, so an
  edit made while a push is in flight is not lost.
- **Deletes:** an AFTER DELETE trigger writes a tombstone to `sync_deletions` (Migration_v3); the payload
  carries `deletes: [id]`. Server deletes remove the tombstone in the same transaction.
- **Server writes:** `INSERT OR REPLACE … flag = 1`, skipped while the local row has unpushed changes.
- **Pull:** once per sign-in and on pull-to-refresh, every synced table plus categories (categories are
  served from URLCache for an hour). Realtime covers live changes for all three synced tables.
- **Live UI:** `TransactionRepository.observeAll` wraps GRDB `ValueObservation`; Dashboard and
  Transactions observe it, so Realtime writes update the balance without a reload.
- **URL handling:** the SwiftUI App lifecycle ignores a plist `UISceneDelegate`; spendwise:// URLs arrive
  through `.onOpenURL` and `DeepLinkRouter`.
- **User ids** are stored lowercase to match Postgres UUID text.
- **View models** are `ObservableObject`s owned by their view with `@StateObject` (never `@State`).

## Writing data locally — how to do it correctly

Every local write MUST go through GRDB with `flag = 0` (default).
Never set `flag = 1` manually except when saving server-originated data.

```swift
// LOCAL write — flag defaults to 0 — trigger WILL fire — change captured
try dbQueue.write { db in
    try db.execute(
        sql: """
        INSERT INTO transactions
          (id, userId, title, amount, type, status, transactionDate, createdAt, updatedAt, clientId)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        arguments: [id, userId, title, amount, type, status, date, now, now, clientId]
        // flag is not set → defaults to 0 → trigger fires
    )
}

// SERVER write — flag = 1 — trigger WILL NOT fire — no re-sync loop
try dbQueue.write { db in
    try db.execute(
        sql: """
        INSERT OR REPLACE INTO transactions
          (id, userId, title, amount, type, status, transactionDate, createdAt, updatedAt, clientId, flag)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)
        """,
        arguments: [id, userId, title, amount, type, status, date, now, now, clientId]
        // flag = 1 explicitly → trigger condition fails → no change captured
    )
}
```

---

## Supabase Edge Functions

### `supabase/functions/sync-push/index.ts`

Receives the CDC payload and upserts into Supabase tables.

```typescript
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

serve(async (req) => {
  const authHeader = req.headers.get("Authorization")
  if (!authHeader) return new Response("Unauthorized", { status: 401 })

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  )

  // Verify user
  const { data: { user }, error } = await supabase.auth.getUser(
    authHeader.replace("Bearer ", "")
  )
  if (error || !user) return new Response("Unauthorized", { status: 401 })

  // Payload: [{ tablename: string, changes: [{ id, ...changedFields }] }]
  const payload: Array<{ tablename: string, changes: Record<string, unknown>[] }> = await req.json()

  const allowedTables = ["transactions", "budgets", "upi_payments"]

  for (const { tablename, changes } of payload) {
    // Security: only allow known tables
    if (!allowedTables.includes(tablename)) continue

    // Inject userId from auth — client cannot spoof ownership
    const securedChanges = changes.map(row => ({
      ...row,
      user_id: user.id
    }))

    const { error: upsertError } = await supabase
      .from(tablename)
      .upsert(securedChanges, {
        onConflict: "id",
        ignoreDuplicates: false
      })

    if (upsertError) {
      console.error(`Upsert failed for ${tablename}:`, upsertError)
      return new Response(
        JSON.stringify({ error: upsertError.message, table: tablename }),
        { status: 500 }
      )
    }
  }

  return new Response(JSON.stringify({ ok: true }), {
    headers: { "Content-Type": "application/json" }
  })
})
```

### `supabase/functions/verify-upi-payment/index.ts`

```typescript
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

serve(async (req) => {
  const authHeader = req.headers.get("Authorization")
  if (!authHeader) return new Response("Unauthorized", { status: 401 })

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  )

  const { upiPaymentId, transactionId, callbackParams } = await req.json()

  const status = callbackParams?.Status?.toUpperCase()
  const upiTxnId = callbackParams?.txnId
  const upiRefId = callbackParams?.txnRef

  const verifiedStatus = status === "SUCCESS" ? "success"
    : (status === "FAILURE" || status === "FAILED") ? "failed"
    : "pending"

  await supabase.from("upi_payments").update({
    upi_transaction_id: upiTxnId,
    upi_ref_id: upiRefId,
    callback_status: status,
    verified_status: verifiedStatus,
    verified_at: new Date().toISOString(),
    raw_callback_params: callbackParams
  }).eq("id", upiPaymentId)

  if (verifiedStatus === "success" && transactionId) {
    await supabase.from("transactions").update({
      status: "completed",
      upi_transaction_id: upiTxnId,
      upi_ref_id: upiRefId,
      updated_at: new Date().toISOString()
    }).eq("id", transactionId)
  }

  return new Response(
    JSON.stringify({ verifiedStatus, upiTxnId, upiRefId }),
    { headers: { "Content-Type": "application/json" } }
  )
})

```

### `supabase/functions/create-upi-order/index.ts`

```typescript
import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"

serve(async (req) => {
  const authHeader = req.headers.get("Authorization")
  if (!authHeader) return new Response("Unauthorized", { status: 401 })

  const { amount, note, categoryId } = await req.json()

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
  )

  const { data: { user }, error: userError } = await supabase.auth.getUser(
    authHeader.replace("Bearer ", "")
  )
  if (userError || !user) return new Response("Unauthorized", { status: 401 })

  const clientId = crypto.randomUUID()

  const { data: transaction, error: txError } = await supabase
    .from("transactions")
    .insert({
      user_id: user.id,
      category_id: categoryId,
      title: note || "UPI Payment",
      amount,
      type: "credit",
      payment_method: "upi",
      status: "pending",
      client_id: clientId
    })
    .select()
    .single()

  if (txError) return new Response(JSON.stringify({ error: txError.message }), { status: 500 })

  const { data: upiPayment, error: upiError } = await supabase
    .from("upi_payments")
    .insert({
      user_id: user.id,
      transaction_id: transaction.id,
      amount,
      payee_upi: Deno.env.get("MERCHANT_UPI_ID") ?? "test@upi",
      verified_status: "pending"
    })
    .select()
    .single()

  if (upiError) return new Response(JSON.stringify({ error: upiError.message }), { status: 500 })

  return new Response(
    JSON.stringify({
      transactionId: transaction.id,
      upiPaymentId: upiPayment.id,
      clientId,
      merchantUpiId: Deno.env.get("MERCHANT_UPI_ID") ?? "test@upi",
      merchantName: "SpendWise"
    }),
    { headers: { "Content-Type": "application/json" } }
  )
})
```

---

## Realtime — pulling server changes down

When another device or the server inserts/updates a row, Supabase Realtime pushes it down.
Save with flag = 1 to prevent the CDC trigger from re-capturing it.

### `Core/Network/RealtimeManager.swift`

```swift
import Foundation
import Supabase

actor RealtimeManager {
    static let shared = RealtimeManager()

    private var channel: RealtimeChannelV2?
    private let dbQueue = DatabaseManager.shared.dbQueue

    func subscribe(userId: String) async {
        let client = SupabaseClient.shared.client
        let channel = await client.realtimeV2.channel("db-changes:\(userId)")

        await channel.on(
            "postgres_changes",
            filter: ChannelFilter(
                event: "*",              // INSERT + UPDATE + DELETE
                schema: "public",
                table: "transactions",
                filter: "user_id=eq.\(userId)"
            )
        ) { [weak self] message in
            await self?.handleIncomingChange(message)
        }

        await channel.subscribe()
        self.channel = channel
    }

    func unsubscribe() async {
        await channel?.unsubscribe()
        channel = nil
    }

    // Save server-originated row with flag = 1
    // CDC trigger condition will NOT fire — no sync loop
    private func handleIncomingChange(_ message: RealtimeMessageV2) async {
        guard let record = message.record,
              let data = try? JSONSerialization.data(withJSONObject: record),
              let transaction = try? JSONDecoder().decode(Transaction.self, from: data) else { return }

        try? dbQueue.write { db in
            try db.execute(
                sql: """
                INSERT OR REPLACE INTO transactions
                  (id, userId, categoryId, title, amount, type, paymentMethod,
                   upiTransactionId, upiRefId, status, note, transactionDate,
                   createdAt, updatedAt, clientId, flag)
                VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,1)
                """,
                arguments: [
                    transaction.id, transaction.userId, transaction.categoryId,
                    transaction.title, transaction.amount, transaction.type.rawValue,
                    transaction.paymentMethod?.rawValue, transaction.upiTransactionId,
                    transaction.upiRefId, transaction.status.rawValue, transaction.note,
                    transaction.transactionDate, transaction.createdAt,
                    transaction.updatedAt, transaction.clientId
                    // flag = 1 hardcoded — trigger will not fire
                ]
            )
        }
    }
}
```

---

## UPI deep link implementation

### `Info.plist` additions

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array><string>spendwise</string></array>
  </dict>
</array>
<key>LSApplicationQueriesSchemes</key>
<array>
  <string>upi</string>
  <string>gpay</string>
  <string>phonepe</string>
  <string>paytmmp</string>
  <string>bhim</string>
</array>
```

### `Features/Payment/UPIDeepLinkHandler.swift`

```swift
import UIKit

enum UPIApp: String, CaseIterable, Identifiable {
    case gpay = "gpay"
    case phonepe = "phonepe"
    case paytm = "paytmmp"
    case bhim = "bhim"
    case generic = "upi"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .gpay: return "Google Pay"
        case .phonepe: return "PhonePe"
        case .paytm: return "Paytm"
        case .bhim: return "BHIM"
        case .generic: return "Any UPI App"
        }
    }
    var isInstalled: Bool {
        guard let url = URL(string: "\(rawValue)://") else { return false }
        return UIApplication.shared.canOpenURL(url)
    }
    static var installedApps: [UPIApp] {
        allCases.filter { $0 != .generic && $0.isInstalled }
    }
}

struct UPIPaymentRequest {
    let payeeUPI: String
    let payeeName: String
    let amount: Double
    let transactionNote: String
    let transactionId: String
    let callbackURL: String

    func buildURL(for app: UPIApp) -> URL? {
        var c = URLComponents()
        c.scheme = app == .generic ? "upi" : app.rawValue
        c.host = "pay"
        c.queryItems = [
            URLQueryItem(name: "pa", value: payeeUPI),
            URLQueryItem(name: "pn", value: payeeName),
            URLQueryItem(name: "am", value: String(format: "%.2f", amount)),
            URLQueryItem(name: "cu", value: "INR"),
            URLQueryItem(name: "tn", value: transactionNote),
            URLQueryItem(name: "tr", value: transactionId),
            URLQueryItem(name: "url", value: callbackURL)
        ]
        return c.url
    }
}

@MainActor
final class UPIDeepLinkHandler {
    static func open(_ request: UPIPaymentRequest, via app: UPIApp) async -> Bool {
        guard let url = request.buildURL(for: app) else { return false }
        if UIApplication.shared.canOpenURL(url) {
            return await UIApplication.shared.open(url)
        }
        if let fallback = request.buildURL(for: .generic),
           UIApplication.shared.canOpenURL(fallback) {
            return await UIApplication.shared.open(fallback)
        }
        return false
    }
}
```

### `Features/Payment/UPICallbackHandler.swift`

```swift
import Foundation

struct UPICallbackParams {
    let status: String?
    let txnId: String?
    let txnRef: String?
    let responseCode: String?

    init(from queryItems: [URLQueryItem]) {
        var d: [String: String] = [:]
        for item in queryItems { d[item.name.lowercased()] = item.value }
        status       = d["status"]
        txnId        = d["txnid"] ?? d["txn_id"]
        txnRef       = d["txnref"] ?? d["txn_ref"]
        responseCode = d["responsecode"] ?? d["response_code"]
    }

    var inferredStatus: String {
        let s = status?.uppercased() ?? ""
        if s == "SUCCESS" || responseCode == "00" { return "success" }
        if s == "FAILURE" || s == "FAILED"        { return "failed" }
        return "pending"
    }
}

final class UPICallbackHandler {
    static func handle(url: URL) -> (upiPaymentId: String?, params: UPICallbackParams)? {
        guard url.scheme == "spendwise", url.host == "upi-callback" else { return nil }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let params = UPICallbackParams(from: items)
        let id = items.first { $0.name == "id" }?.value
        return (id, params)
    }
}
```

### `App/SceneDelegate.swift`

```swift
import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        guard let url = URLContexts.first?.url,
              let result = UPICallbackHandler.handle(url: url) else { return }
        NotificationCenter.default.post(
            name: .upiCallbackReceived,
            object: nil,
            userInfo: ["upiPaymentId": result.upiPaymentId as Any, "params": result.params]
        )
    }
}

extension Notification.Name {
    static let upiCallbackReceived = Notification.Name("UPICallbackReceived")
}
```

### `Features/Payment/PaymentViewModel.swift`

```swift
import Foundation
import Observation

enum PaymentState {
    case idle
    case selectingApp
    case awaitingCallback
    case verifying
    case polling(attempt: Int)
    case success(txnId: String)
    case failed(reason: String)
    case timeout
}

@Observable @MainActor
final class PaymentViewModel {
    var state: PaymentState = .idle
    var amount: String = ""
    var note: String = ""
    var selectedApp: UPIApp?

    private var upiPaymentId: String?
    private var transactionId: String?
    private var callbackTimeoutTask: Task<Void, Never>?
    private var pollingTask: Task<Void, Never>?

    private let initiateUseCase: InitiateUPIPaymentUseCase
    private let verifyUseCase: VerifyUPIPaymentUseCase

    init(initiateUseCase: InitiateUPIPaymentUseCase, verifyUseCase: VerifyUPIPaymentUseCase) {
        self.initiateUseCase = initiateUseCase
        self.verifyUseCase = verifyUseCase
        listenForCallback()
    }

    func initiatePayment(via app: UPIApp) async {
        guard let amt = Double(amount), amt > 0 else { return }
        selectedApp = app
        state = .awaitingCallback

        do {
            let order = try await initiateUseCase.execute(amount: amt, note: note)
            upiPaymentId = order.upiPaymentId
            transactionId = order.transactionId

            let request = UPIPaymentRequest(
                payeeUPI: order.merchantUpiId,
                payeeName: order.merchantName,
                amount: amt,
                transactionNote: note.isEmpty ? "SpendWise Payment" : note,
                transactionId: order.transactionId,
                callbackURL: "spendwise://upi-callback?id=\(order.upiPaymentId)"
            )

            guard await UPIDeepLinkHandler.open(request, via: app) else {
                state = .failed(reason: "\(app.displayName) could not be opened")
                return
            }

            startCallbackTimeout()

        } catch {
            state = .failed(reason: error.localizedDescription)
        }
    }

    private func listenForCallback() {
        NotificationCenter.default.addObserver(
            forName: .upiCallbackReceived, object: nil, queue: .main
        ) { [weak self] note in
            Task { @MainActor [weak self] in
                guard let params = note.userInfo?["params"] as? UPICallbackParams else { return }
                await self?.handleCallback(params: params)
            }
        }
    }

    private func handleCallback(params: UPICallbackParams) async {
        callbackTimeoutTask?.cancel()
        pollingTask?.cancel()
        state = .verifying

        guard let upiPaymentId else { state = .failed(reason: "Reference lost"); return }

        do {
            let result = try await verifyUseCase.execute(
                upiPaymentId: upiPaymentId,
                transactionId: transactionId,
                callbackParams: params
            )
            switch result.verifiedStatus {
            case "success": state = .success(txnId: result.upiTxnId ?? "")
            case "failed":  state = .failed(reason: "Payment declined by bank")
            default:        startPolling()
            }
            // Trigger immediate CDC push after payment verification
            await SyncManager.shared.syncNow()
        } catch {
            state = .failed(reason: error.localizedDescription)
        }
    }

    // Callback timeout — 3 minutes — then switch to polling
    private func startCallbackTimeout() {
        callbackTimeoutTask = Task {
            try? await Task.sleep(nanoseconds: 180_000_000_000)
            guard !Task.isCancelled else { return }
            startPolling()
        }
    }

    // Poll Supabase for status — 5 attempts × 10 seconds
    private func startPolling() {
        var attempt = 0
        pollingTask = Task {
            while attempt < 5, !Task.isCancelled {
                attempt += 1
                state = .polling(attempt: attempt)
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                guard let upiPaymentId, !Task.isCancelled else { return }
                if let status = try? await verifyUseCase.pollStatus(upiPaymentId: upiPaymentId) {
                    if status == "success" { state = .success(txnId: ""); return }
                    if status == "failed"  { state = .failed(reason: "Payment failed"); return }
                }
            }
            if !Task.isCancelled { state = .timeout }
        }
    }

    func cancel() {
        callbackTimeoutTask?.cancel()
        pollingTask?.cancel()
        state = .idle
    }
}
```

---

## Package dependencies

Add in Xcode → File → Add Package Dependencies:

| Package | URL | Purpose |
|---|---|---|
| GRDB | `https://github.com/groue/GRDB.swift` | SQLite with trigger support |
| Alamofire | `https://github.com/Alamofire/Alamofire` | HTTP layer (`Core/Network/APIClient.swift`) with URLCache response caching |
| Supabase Swift | `https://github.com/supabase/supabase-swift` | Auth + REST + Realtime |
| Fakery | `https://github.com/vadymmarkov/Fakery` | Test data (test target only) |

---

## Build order

Follow exactly. Do not skip phases.

1. Supabase project setup + SQL schema
2. Supabase Edge Functions: sync-push, create-upi-order, verify-upi-payment
3. GRDB DatabaseManager + migrations (with changed, flag, timestamp columns)
4. TriggerBuilder — port and verify INSERT + UPDATE triggers
5. SyncTableRegistry — register transactions, budgets, upi_payments
6. PayloadGenerator — generatePushPayload()
7. SyncManager — push cycle + clearChangedColumns
8. NetworkMonitor actor
9. RealtimeManager — subscribe + save with flag=1
10. Domain models (Transaction, Budget, UPIPayment)
11. Repository protocols + local GRDB implementations
12. Remote Supabase implementations
13. Auth feature
14. Dashboard + Swift Charts
15. Transactions — UICollectionView + DiffableDataSource
16. Budget feature
17. UPIDeepLinkHandler + UPICallbackHandler
18. SceneDelegate URL handling
19. PaymentViewModel — all 7 edge cases
20. PaymentView — all state transitions
21. Analytics + PDFKit export
22. Settings
23. Unit tests — TriggerBuilder, PayloadGenerator, ViewModels
24. UI tests — payment flow

---

## Interview talking points

**On CDC sync architecture:**
"Instead of a simple pending flag, I implemented Change Data Capture using SQLite triggers — the same
pattern I built in production at Sclera. On every INSERT or UPDATE, the trigger writes a JSON diff of
only the changed fields into a changed column on the same row. The insert trigger captures all columns.
The update trigger diffs OLD vs NEW and only writes fields that actually changed — including recursive
JSON diffing for nested objects. The flag column prevents sync cycles — server-written rows have flag=1
which fails the trigger condition, so data from the server is never pushed back up."

**On payload design:**
"The push payload groups changes by table name with each change object containing only the primary key
plus the changed fields — not the full row. This minimizes bandwidth and lets the server do a targeted
PATCH. On 200 response, we clear changed to '{}' so those rows won't appear in the next push cycle."

**On UPI edge cases:**
"The hardest part was the unreliable callback. I built a three-tier fallback: wait for the callback
URL from the UPI app, if it doesn't arrive within 3 minutes start polling Supabase 5 times at 10
second intervals, and if that also fails show a timeout state explaining T+1 settlement lag. After
successful verification I trigger an immediate CDC push so the verified status syncs to Supabase
without waiting for the next background sync cycle."

**On real-time:**
"Supabase Realtime WebSocket channel with postgres_changes subscription filtered by user_id. When the
server confirms a UPI payment and updates the transaction row, Realtime pushes that INSERT event to
the device within milliseconds. The device saves it with flag=1 — the CDC trigger condition fails —
so it never gets pushed back up. Push and pull are completely independent paths."

---

## iOS UI standards

Follow Apple's Human Interface Guidelines (HIG) and standard UIKit/SwiftUI APIs throughout.
Every UI decision must have a reason grounded in platform conventions — not custom behaviour
for its own sake. Interviewers and senior engineers notice when an app fights the platform.

### General principles

- Follow Apple HIG: https://developer.apple.com/design/human-interface-guidelines
- Use system fonts, system colors, system icons (SF Symbols) everywhere — never custom fonts
  or hardcoded hex colors unless it is a brand accent color (SpendWise tint: use `.accentColor`)
- Respect Dynamic Type — all text must scale with the user's font size setting.
  Use `.font(.body)`, `.font(.headline)` etc — never `Font.system(size: 16)` with a fixed size
- Respect Dark Mode — never hardcode `Color.white` or `Color.black`. Use semantic colors:
  `Color(.systemBackground)`, `Color(.label)`, `Color(.secondaryLabel)`, `Color(.systemGroupedBackground)`
- Respect accessibility — every interactive element needs an `accessibilityLabel`.
  Images that convey meaning need `accessibilityLabel`. Decorative images use `.accessibilityHidden(true)`
- Support Dynamic Island and Safe Area — always use `.safeAreaInset` or `safeAreaLayoutGuide`.
  Never hardcode top/bottom padding to work around the notch or home indicator

### SwiftUI standards

```swift
// CORRECT — semantic color, scales with dark mode
Text("Balance")
    .font(.headline)                          // respects Dynamic Type
    .foregroundStyle(.secondary)              // semantic — not Color.gray

// WRONG — hardcoded, breaks dark mode and accessibility
Text("Balance")
    .font(.system(size: 15, weight: .medium)) // fixed size — do not use
    .foregroundColor(Color(hex: "#888888"))   // hardcoded — do not use

// CORRECT — system list style
List(transactions) { transaction in
    TransactionRowView(transaction: transaction)
}
.listStyle(.insetGrouped)                     // standard iOS grouped style

// CORRECT — navigation follows iOS conventions
NavigationStack {
    TransactionsView()
        .navigationTitle("Transactions")
        .navigationBarTitleDisplayMode(.large) // large title on root, inline on detail
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Add", systemImage: "plus") { showAdd = true }
            }
        }
}

// CORRECT — confirmation dialogs use .confirmationDialog not custom alerts
Button("Delete", role: .destructive) { showConfirm = true }
    .confirmationDialog("Delete transaction?", isPresented: $showConfirm, titleVisibility: .visible) {
        Button("Delete", role: .destructive) { deleteTransaction() }
        Button("Cancel", role: .cancel) { }
    }

// CORRECT — sheets follow standard presentation
.sheet(isPresented: $showAddTransaction) {
    AddTransactionView()
        .presentationDetents([.medium, .large]) // iOS 16+ — allow partial sheet
        .presentationDragIndicator(.visible)
}
```

### UIKit standards

```swift
// CORRECT — register and dequeue cells the standard way
collectionView.register(TransactionCell.self, forCellWithReuseIdentifier: TransactionCell.reuseIdentifier)

// In cellForItemAt:
guard let cell = collectionView.dequeueReusableCell(
    withReuseIdentifier: TransactionCell.reuseIdentifier,
    for: indexPath
) as? TransactionCell else { return UICollectionViewCell() }

// CORRECT — configure cell using UIContentConfiguration (iOS 14+)
// Do NOT override layoutSubviews for standard content — use contentConfiguration
var config = cell.defaultContentConfiguration()
config.text = transaction.title
config.secondaryText = transaction.formattedDate
config.image = UIImage(systemName: transaction.category.iconName)
cell.contentConfiguration = config

// CORRECT — DiffableDataSource snapshot apply
var snapshot = NSDiffableDataSourceSnapshot<Section, Transaction>()
snapshot.appendSections([.main])
snapshot.appendItems(transactions)
dataSource.apply(snapshot, animatingDifferences: true)  // always animate — never false unless initial load

// CORRECT — handle empty state with UIContentUnavailableConfiguration (iOS 17+)
// or ContentUnavailableView in SwiftUI
var config = UIContentUnavailableConfiguration.empty()
config.text = "No Transactions"
config.secondaryText = "Tap + to add your first transaction"
config.image = UIImage(systemName: "list.bullet.rectangle")
viewController.contentUnavailableConfiguration = config

// CORRECT — swipe actions on collection view cells
let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { _, _, completion in
    self.deleteTransaction(at: indexPath)
    completion(true)
}
deleteAction.image = UIImage(systemName: "trash")
return UISwipeActionsConfiguration(actions: [deleteAction])
```

### SF Symbols — use these specific symbols for SpendWise

Never use emoji or custom icons where an SF Symbol exists.

```swift
// Navigation tabs
"house.fill"             // Dashboard tab
"list.bullet"            // Transactions tab
"chart.pie.fill"         // Budget tab
"indianrupeesign.circle" // Payment tab
"gearshape.fill"         // Settings tab

// Transaction types
"arrow.down.circle.fill" // Income / credit — color: .green
"arrow.up.circle.fill"   // Expense / debit — color: .red

// Payment methods
"qrcode"                 // UPI
"creditcard.fill"        // Card
"banknote.fill"          // Cash
"building.columns.fill"  // Net banking

// Actions
"plus.circle.fill"       // Add transaction
"square.and.arrow.up"    // Export / share
"arrow.clockwise"        // Refresh / sync
"checkmark.circle.fill"  // Success
"xmark.circle.fill"      // Failed
"clock.badge.exclamationmark" // Timeout / pending

// Categories (match Supabase seed data)
"fork.knife"             // Food & Dining
"car.fill"               // Transport
"bag.fill"               // Shopping
"tv.fill"                // Entertainment
"bolt.fill"              // Bills & Utilities
"heart.fill"             // Healthcare
"book.fill"              // Education
"chart.line.uptrend.xyaxis" // Investment
"indianrupeesign.circle.fill" // Income
"ellipsis.circle.fill"   // Other
```

### Naming conventions

Follow Swift API Design Guidelines: https://www.swift.org/documentation/api-design-guidelines/

```swift
// Types: UpperCamelCase
struct TransactionRowView: View { }
final class PaymentViewModel { }
enum PaymentState { }

// Properties and methods: lowerCamelCase, descriptive verbs for methods
var isLoading: Bool
var transactions: [Transaction]
func fetchTransactions() async throws -> [Transaction]
func deleteTransaction(_ transaction: Transaction) async

// Boolean properties: read as assertions
var isConnected: Bool         // not: connected, networkAvailable
var isPendingSync: Bool       // not: pendingSync, needsSync
var hasTransactions: Bool     // not: transactionsExist

// Constants: lowerCamelCase at file scope, UpperCamelCase inside enums
let maxRetryCount = 5
enum SyncConstants {
    static let pollingInterval: TimeInterval = 10
    static let callbackTimeout: TimeInterval = 180
    static let maxPollAttempts = 5
}

// Avoid abbreviations — write full words
// WRONG: func genPayload() -> [[String: Any]]
// CORRECT: func generatePushPayload() -> [[String: Any]]

// WRONG: var txn: Transaction
// CORRECT: var transaction: Transaction

// WRONG: var amt: Double
// CORRECT: var amount: Double
```

### Code readability rules

These rules apply to every file. No exceptions.

```swift
// 1. One responsibility per type
// A ViewModel never makes direct database calls — it calls a UseCase
// A UseCase never knows about UIKit or SwiftUI — it returns domain models
// A Repository never contains business logic — it only reads and writes

// 2. Guard early — reduce nesting
// WRONG
func processPayment() {
    if let amount = Double(amountString) {
        if amount > 0 {
            if networkMonitor.isConnected {
                // actual work buried 3 levels deep
            }
        }
    }
}

// CORRECT
func processPayment() {
    guard let amount = Double(amountString), amount > 0 else { return }
    guard networkMonitor.isConnected else {
        state = .failed(reason: "No internet connection")
        return
    }
    // actual work at top level
}

// 3. Explicit over implicit — name things so the code reads like English
// WRONG
let result = try await uc.exec(id, p)

// CORRECT
let verificationResult = try await verifyUseCase.execute(
    upiPaymentId: upiPaymentId,
    callbackParams: callbackParams
)

// 4. Error types must be meaningful — not just Error or String
enum UPIPaymentError: LocalizedError {
    case appNotInstalled(UPIApp)
    case callbackTimeout
    case verificationFailed(reason: String)
    case networkUnavailable

    var errorDescription: String? {
        switch self {
        case .appNotInstalled(let app):
            return "\(app.displayName) is not installed on this device"
        case .callbackTimeout:
            return "Payment confirmation timed out. Check your UPI app."
        case .verificationFailed(let reason):
            return reason
        case .networkUnavailable:
            return "No internet connection. Payment will sync when online."
        }
    }
}

// 5. Mark thread requirements explicitly
@MainActor   // on any class that touches UI
final class PaymentViewModel { }

// @MainActor on individual functions when only that function needs main thread
func updateUI() async {
    await MainActor.run {
        self.state = .success(txnId: txnId)
    }
}

// 6. Mark access control on every property and method
// private  — used only within this file
// internal — used within the module (default, still write it explicitly for clarity)
// public   — used outside the module (only for framework targets)
final class SyncManager {
    static let shared = SyncManager()           // internal — accessible across app
    private var syncTask: Task<Void, Never>?    // private — nobody else manages this
    private(set) var isSyncing: Bool = false    // read anywhere, written only here
}

// 7. Prefer structs over classes for models — unless reference semantics are needed
// Use class for: ViewModels (@Observable), Managers (singletons), Coordinators
// Use struct for: Transaction, Budget, UPIPayment, all domain models

// 8. Extensions for protocol conformance — keep each conformance in its own extension
struct Transaction { /* stored properties only */ }

extension Transaction: Identifiable { }
extension Transaction: Codable { }
extension Transaction: Equatable { }
extension Transaction: FetchableRecord { }    // GRDB
extension Transaction: PersistableRecord { } // GRDB
```

### Swift Charts standards (iOS 16+)

```swift
// CORRECT — accessible chart with axis labels and accessibility modifier
Chart(monthlyData) { item in
    BarMark(
        x: .value("Month", item.month, unit: .month),
        y: .value("Amount", item.amount)
    )
    .foregroundStyle(item.type == .debit ? Color.red : Color.green)
    .annotation(position: .top) {
        Text(item.amount.formatted(.currency(code: "INR")))
            .font(.caption2)
    }
}
.chartXAxis {
    AxisMarks(values: .stride(by: .month)) { value in
        AxisValueLabel(format: .dateTime.month(.abbreviated))
    }
}
.chartYAxis {
    AxisMarks { value in
        AxisValueLabel {
            if let amount = value.as(Double.self) {
                Text(amount.formatted(.currency(code: "INR").precision(.fractionLength(0))))
                    .font(.caption2)
            }
        }
    }
}
.accessibilityLabel("Monthly spending chart")
.frame(height: 220)
```

### Formatting — currency and dates

Always use system formatters — never manual string concatenation.

```swift
// Currency — always use Locale-aware formatter
extension Double {
    var inrFormatted: String {
        self.formatted(.currency(code: "INR"))
        // Outputs: ₹1,234.56 — respects user locale
    }
}

// Date — always relative or explicit, never manual "dd/MM/yyyy"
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
}
```

### What NOT to do

These patterns are explicitly forbidden in SpendWise:

```swift
// NO custom tab bar — use TabView with standard Tab items
// NO custom navigation bar — use .toolbar and .navigationTitle
// NO custom alert dialogs — use .alert() or .confirmationDialog()
// NO custom loading spinners — use ProgressView()
// NO hardcoded frame sizes for text — let Dynamic Type handle it
// NO UIAlertController presented manually in SwiftUI — use SwiftUI modifiers
// NO DispatchQueue.main.async — use @MainActor or await MainActor.run {}
// NO [weak self] in async Task closures — use structured concurrency instead
// NO print() for logging in production code — use os.Logger
// NO forced unwrap (!) except in tests or launch-time setup with a comment explaining why
// NO magic numbers — extract all constants to enums or let constants with names

// WRONG
DispatchQueue.main.async { self.state = .success }
print("Payment verified: \(txnId)")
let result = response!.data

// CORRECT
await MainActor.run { self.state = .success }
Logger(subsystem: "com.spendwise", category: "Payment").info("Payment verified: \(txnId)")
guard let result = response?.data else { throw AppError.invalidResponse }
```

### os.Logger usage

Use structured logging throughout — never `print()` in production code.

```swift
import OSLog

// One logger per feature — subsystem is bundle ID, category is feature name
extension Logger {
    static let sync    = Logger(subsystem: "com.spendwise", category: "Sync")
    static let payment = Logger(subsystem: "com.spendwise", category: "Payment")
    static let network = Logger(subsystem: "com.spendwise", category: "Network")
    static let auth    = Logger(subsystem: "com.spendwise", category: "Auth")
}

// Usage
Logger.sync.info("Push payload generated: \(tables.count) tables")
Logger.payment.warning("Callback timeout — switching to polling")
Logger.network.error("Push failed: \(error.localizedDescription)")
```

---

## CI/CD — GitHub Actions

SpendWise uses GitHub Actions for CI/CD. Every push and pull request runs the full
pipeline automatically. No Fastlane required — GitHub Actions handles everything natively.

### Repository secrets to configure

Go to GitHub → Settings → Secrets and variables → Actions → New repository secret.
Add these secrets before the workflows will work:

| Secret name | What it is | Where to get it |
|---|---|---|
| `SUPABASE_URL` | Your Supabase project URL | Supabase dashboard → Project Settings → API |
| `SUPABASE_ANON_KEY` | Supabase anon/public key | Supabase dashboard → Project Settings → API |
| `MATCH_PASSWORD` | Fastlane match encryption password | You choose this — store it somewhere safe |
| `APP_STORE_CONNECT_API_KEY_ID` | ASC API key ID | App Store Connect → Users → Keys |
| `APP_STORE_CONNECT_ISSUER_ID` | ASC issuer ID | App Store Connect → Users → Keys |
| `APP_STORE_CONNECT_API_KEY` | ASC API private key (.p8 contents) | App Store Connect → Users → Keys → Download |

### File structure

Create this folder structure in the root of the SpendWise repo:

```
.github/
└── workflows/
    ├── ci.yml          # Runs on every push and PR — build + test
    ├── testflight.yml  # Runs on push to main — deploy to TestFlight
    └── pr-checks.yml   # Runs on PRs only — lint + danger checks
```

---

### `.github/workflows/ci.yml` — build and test on every push

```yaml
name: CI — Build and Test

on:
  push:
    branches: [ main, develop, feature/**, fix/** ]
  pull_request:
    branches: [ main, develop ]

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true   # cancel old run if new push arrives on same branch

env:
  XCODE_VERSION: '15.4'
  SCHEME: 'SpendWise'
  DESTINATION: 'platform=iOS Simulator,name=iPhone 15 Pro,OS=17.5'

jobs:
  build-and-test:
    name: Build and run unit tests
    runs-on: macos-14              # Apple Silicon runner — fastest for iOS builds

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Select Xcode version
        run: sudo xcode-select -s /Applications/Xcode_${{ env.XCODE_VERSION }}.app

      - name: Show Xcode version
        run: xcodebuild -version

      # Cache Swift Package Manager dependencies
      # Cache key includes Package.resolved so cache busts when dependencies change
      - name: Cache Swift packages
        uses: actions/cache@v4
        with:
          path: |
            ~/Library/Developer/Xcode/DerivedData
            .build
          key: ${{ runner.os }}-spm-${{ hashFiles('**/Package.resolved') }}
          restore-keys: |
            ${{ runner.os }}-spm-

      # Resolve packages explicitly before build
      # Avoids timeout during build step on cache miss
      - name: Resolve Swift packages
        run: |
          xcodebuild -resolvePackageDependencies \
            -scheme ${{ env.SCHEME }} \
            -destination "${{ env.DESTINATION }}"

      # Build without running tests first — catch compile errors fast
      - name: Build
        run: |
          xcodebuild build \
            -scheme ${{ env.SCHEME }} \
            -destination "${{ env.DESTINATION }}" \
            -configuration Debug \
            CODE_SIGNING_ALLOWED=NO \
            | xcpretty --color
        env:
          SUPABASE_URL: ${{ secrets.SUPABASE_URL }}
          SUPABASE_ANON_KEY: ${{ secrets.SUPABASE_ANON_KEY }}

      # Run unit tests — SpendWiseTests target only
      # UI tests are skipped in CI (require simulator interaction — slow + flaky)
      - name: Run unit tests
        run: |
          xcodebuild test \
            -scheme ${{ env.SCHEME }} \
            -destination "${{ env.DESTINATION }}" \
            -testPlan UnitTests \
            -configuration Debug \
            -resultBundlePath TestResults.xcresult \
            CODE_SIGNING_ALLOWED=NO \
            | xcpretty --color --report junit --output test-results.xml
        env:
          SUPABASE_URL: ${{ secrets.SUPABASE_URL }}
          SUPABASE_ANON_KEY: ${{ secrets.SUPABASE_ANON_KEY }}

      # Upload test results so they appear in the GitHub Actions UI
      - name: Upload test results
        uses: actions/upload-artifact@v4
        if: always()    # upload even if tests fail — needed for failure analysis
        with:
          name: test-results-${{ github.run_number }}
          path: |
            TestResults.xcresult
            test-results.xml
          retention-days: 14

      # Publish test results as a PR check annotation
      - name: Publish test results
        uses: EnricoMi/publish-unit-test-result-action/macos@v2
        if: always()
        with:
          files: test-results.xml
          check_name: Unit Test Results
          comment_mode: off

      # Fail the workflow clearly if tests failed
      # xcpretty exit code is not always reliable — check results explicitly
      - name: Check test results
        if: always()
        run: |
          if [ -f test-results.xml ]; then
            FAILURES=$(grep -c '<failure' test-results.xml || echo "0")
            if [ "$FAILURES" -gt "0" ]; then
              echo "❌ $FAILURES test failure(s) found"
              exit 1
            else
              echo "✅ All tests passed"
            fi
          fi
```

---

### `.github/workflows/pr-checks.yml` — lint and code quality on pull requests

```yaml
name: PR checks — Lint and code quality

on:
  pull_request:
    branches: [ main, develop ]

jobs:
  swiftlint:
    name: SwiftLint
    runs-on: macos-14

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Install SwiftLint
        run: brew install swiftlint

      # Run SwiftLint — fails if there are any errors (warnings are allowed)
      # Configure rules in .swiftlint.yml at repo root
      - name: Run SwiftLint
        run: swiftlint lint --strict --reporter github-actions-logging

  check-todo-fixme:
    name: Check for TODO / FIXME
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      # Warn (not fail) if TODO or FIXME comments exist in Swift files
      # These should be tracked as issues, not left in code indefinitely
      - name: Count TODO and FIXME
        run: |
          COUNT=$(grep -r "TODO\|FIXME" --include="*.swift" . | grep -v ".build" | wc -l | tr -d ' ')
          echo "Found $COUNT TODO/FIXME comments"
          if [ "$COUNT" -gt "10" ]; then
            echo "⚠️ More than 10 unresolved TODO/FIXME comments — please address before merging"
            exit 1
          fi

  check-print-statements:
    name: Check for print() statements
    runs-on: ubuntu-latest

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      # Fail if print() is used — SpendWise uses os.Logger throughout
      # Exceptions: test files and CLAUDE.md are excluded
      - name: Check for print() usage
        run: |
          COUNT=$(grep -r "^\s*print(" --include="*.swift" SpendWise/ | wc -l | tr -d ' ')
          if [ "$COUNT" -gt "0" ]; then
            echo "❌ Found $COUNT print() statement(s) — use os.Logger instead"
            grep -rn "^\s*print(" --include="*.swift" SpendWise/
            exit 1
          else
            echo "✅ No print() statements found"
          fi
```

---

### `.github/workflows/testflight.yml` — deploy to TestFlight on merge to main

```yaml
name: TestFlight — Deploy

on:
  push:
    branches: [ main ]
  workflow_dispatch:    # allow manual trigger from GitHub Actions UI

env:
  XCODE_VERSION: '15.4'
  SCHEME: 'SpendWise'
  BUNDLE_ID: 'com.spendwise.app'

jobs:
  deploy-testflight:
    name: Build and upload to TestFlight
    runs-on: macos-14

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Select Xcode version
        run: sudo xcode-select -s /Applications/Xcode_${{ env.XCODE_VERSION }}.app

      - name: Cache Swift packages
        uses: actions/cache@v4
        with:
          path: |
            ~/Library/Developer/Xcode/DerivedData
            .build
          key: ${{ runner.os }}-spm-${{ hashFiles('**/Package.resolved') }}

      - name: Resolve Swift packages
        run: |
          xcodebuild -resolvePackageDependencies \
            -scheme ${{ env.SCHEME }}

      # Bump build number to current GitHub run number
      # This ensures every TestFlight build has a unique build number
      - name: Bump build number
        run: |
          BUILD_NUMBER=${{ github.run_number }}
          /usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD_NUMBER" \
            SpendWise/Resources/Info.plist
          echo "Build number set to: $BUILD_NUMBER"

      # Write App Store Connect API key from secret to a temp file
      # xcodebuild uses this for authentication — no Apple ID password needed
      - name: Write App Store Connect API key
        run: |
          mkdir -p ~/.private_keys
          echo "${{ secrets.APP_STORE_CONNECT_API_KEY }}" > \
            ~/.private_keys/AuthKey_${{ secrets.APP_STORE_CONNECT_API_KEY_ID }}.p8

      # Build archive — Release config, real device destination
      - name: Build archive
        run: |
          xcodebuild archive \
            -scheme ${{ env.SCHEME }} \
            -destination "generic/platform=iOS" \
            -configuration Release \
            -archivePath SpendWise.xcarchive \
            -allowProvisioningUpdates \
            -authenticationKeyPath ~/.private_keys/AuthKey_${{ secrets.APP_STORE_CONNECT_API_KEY_ID }}.p8 \
            -authenticationKeyID ${{ secrets.APP_STORE_CONNECT_API_KEY_ID }} \
            -authenticationKeyIssuerID ${{ secrets.APP_STORE_CONNECT_ISSUER_ID }} \
            | xcpretty --color

      # Export IPA from archive using App Store distribution method
      - name: Export IPA
        run: |
          cat > ExportOptions.plist << EOF
          <?xml version="1.0" encoding="UTF-8"?>
          <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
          <plist version="1.0">
          <dict>
            <key>method</key>
            <string>app-store-connect</string>
            <key>teamID</key>
            <string>${{ secrets.APPLE_TEAM_ID }}</string>
            <key>uploadBitcode</key>
            <false/>
            <key>compileBitcode</key>
            <false/>
            <key>uploadSymbols</key>
            <true/>
          </dict>
          </plist>
          EOF

          xcodebuild -exportArchive \
            -archivePath SpendWise.xcarchive \
            -exportOptionsPlist ExportOptions.plist \
            -exportPath SpendWiseExport \
            -allowProvisioningUpdates \
            -authenticationKeyPath ~/.private_keys/AuthKey_${{ secrets.APP_STORE_CONNECT_API_KEY_ID }}.p8 \
            -authenticationKeyID ${{ secrets.APP_STORE_CONNECT_API_KEY_ID }} \
            -authenticationKeyIssuerID ${{ secrets.APP_STORE_CONNECT_ISSUER_ID }}

      # Upload IPA to App Store Connect — appears in TestFlight within minutes
      - name: Upload to TestFlight
        run: |
          xcrun altool --upload-app \
            --type ios \
            --file SpendWiseExport/SpendWise.ipa \
            --apiKey ${{ secrets.APP_STORE_CONNECT_API_KEY_ID }} \
            --apiIssuer ${{ secrets.APP_STORE_CONNECT_ISSUER_ID }}

      # Clean up API key — never leave private keys on the runner
      - name: Clean up API key
        if: always()
        run: rm -rf ~/.private_keys

      # Upload archive as artifact — useful for debugging failed builds
      - name: Upload archive artifact
        uses: actions/upload-artifact@v4
        if: failure()
        with:
          name: SpendWise-archive-${{ github.run_number }}
          path: SpendWise.xcarchive
          retention-days: 3
```

---

### `.swiftlint.yml` — SwiftLint configuration

Place this at the repo root. Enforces the code standards defined in the iOS UI standards section.

```yaml
# SwiftLint configuration for SpendWise
# Docs: https://github.com/realm/SwiftLint

included:
  - SpendWise          # only lint app source
  - SpendWiseTests

excluded:
  - SpendWise/Resources
  - .build
  - Pods               # if Podfile is added

# Rules that match SpendWise coding standards

opt_in_rules:
  - array_init
  - closure_end_indentation
  - closure_spacing
  - collection_alignment
  - contains_over_filter_count
  - contains_over_filter_is_empty
  - contains_over_first_not_nil
  - discouraged_object_literal
  - empty_collection_literal
  - empty_count
  - empty_string
  - enum_case_associated_values_count
  - explicit_init
  - extension_access_modifier
  - fallthrough
  - fatal_error_message
  - first_where
  - identical_operands
  - joined_default_parameter
  - last_where
  - legacy_multiple
  - literal_expression_end_indentation
  - lower_acl_than_parent
  - modifier_order
  - multiline_arguments
  - multiline_function_chains
  - multiline_literal_brackets
  - multiline_parameters
  - operator_usage_whitespace
  - optional_enum_case_matching
  - prefer_self_type_over_type_of_self
  - prefer_zero_over_explicit_init
  - redundant_nil_coalescing
  - redundant_type_annotation
  - sorted_first_last
  - toggle_bool
  - trailing_closure
  - unneeded_parentheses_in_closure_argument
  - vertical_whitespace_closing_braces
  - yoda_condition

disabled_rules:
  - todo              # we check TODOs separately in pr-checks.yml
  - trailing_whitespace

# Thresholds
line_length:
  warning: 120
  error: 150
  ignores_comments: true
  ignores_urls: true

file_length:
  warning: 400
  error: 600

function_body_length:
  warning: 50
  error: 80

type_body_length:
  warning: 300
  error: 400

cyclomatic_complexity:
  warning: 10
  error: 15

# Naming
type_name:
  min_length: 3
  max_length: 50

identifier_name:
  min_length: 2
  max_length: 50
  excluded:
    - id
    - db
    - pk
    - url

# Custom rules specific to SpendWise

custom_rules:
  no_print_statement:
    name: "No print() statements"
    regex: '^\s*print\('
    message: "Use os.Logger instead of print(). See Logger extension in Core/Extensions."
    severity: error

  no_dispatch_queue_main:
    name: "No DispatchQueue.main"
    regex: 'DispatchQueue\.main\.'
    message: "Use @MainActor or await MainActor.run {} instead of DispatchQueue.main."
    severity: error

  no_hardcoded_colors:
    name: "No hardcoded hex colors"
    regex: 'Color\(hex:'
    message: "Use semantic colors (Color(.systemBackground) etc.) or CSS variables. No hardcoded hex."
    severity: warning

  no_force_unwrap:
    name: "No force unwrap"
    regex: '\w+!'
    message: "Avoid force unwrap. Use guard let, if let, or provide a default value."
    severity: warning
    excluded:
      - ".*Tests.*"         # allow in test files
      - ".*App\\.swift"     # allow at app launch for fatal setup errors
```

---

### Branch protection rules

Configure these in GitHub → Settings → Branches → Add branch protection rule for `main`:

```
Branch name pattern: main

✅ Require a pull request before merging
   ✅ Require approvals: 1 (even for solo projects — forces you to review your own PR)
   ✅ Dismiss stale pull request approvals when new commits are pushed

✅ Require status checks to pass before merging
   Required checks:
   - Build and run unit tests     (from ci.yml)
   - SwiftLint                    (from pr-checks.yml)
   - Check for print() statements (from pr-checks.yml)

✅ Require branches to be up to date before merging
✅ Do not allow bypassing the above settings
```

---

### Git workflow for SpendWise development

Follow this branching strategy. It gives you a clean git history to show interviewers.

```
main          ← production. TestFlight deploys from here automatically.
develop       ← integration branch. CI runs on every push.
feature/*     ← one branch per feature. e.g. feature/cdc-sync-engine
fix/*         ← bug fixes. e.g. fix/upi-callback-timeout
```

```bash
# Start a new feature
git checkout develop
git pull origin develop
git checkout -b feature/cdc-sync-engine

# Work, commit with meaningful messages (conventional commits format)
git commit -m "feat(sync): add TriggerBuilder for INSERT and UPDATE triggers"
git commit -m "feat(sync): implement PayloadGenerator reading changed != '{}'"
git commit -m "feat(sync): add SyncManager push cycle with 200 confirmation"
git commit -m "test(sync): add unit tests for TriggerBuilder column diff"

# Push and open PR to develop
git push origin feature/cdc-sync-engine
# Open PR on GitHub → CI runs automatically → merge when green

# When develop is stable, merge to main → TestFlight deploys automatically
git checkout main
git merge develop
git push origin main
```

### Conventional commit message format

Use this format for every commit. It makes your git log readable and professional.

```
<type>(<scope>): <short description>

Types:
feat     — new feature
fix      — bug fix
refactor — code change that is not a feature or fix
test     — adding or updating tests
docs     — documentation changes
chore    — build process, CI, dependency updates
perf     — performance improvement

Scopes (SpendWise specific):
sync     — CDC sync engine
payment  — UPI payment flow
auth     — authentication
ui       — SwiftUI/UIKit views
db       — database, migrations
network  — Supabase, Realtime, URLSession
ci       — GitHub Actions workflows

Examples:
feat(payment): add UPI callback timeout with 3-minute limit
fix(sync): clear changed column only after 200 response confirmed
refactor(db): extract TriggerBuilder from SyncManager
test(payment): add unit tests for PaymentViewModel polling fallback
chore(ci): add SwiftLint to PR checks workflow
perf(ui): reduce DiffableDataSource snapshot apply frequency
```

---

### What CI/CD adds to your interview story

"I set up a full CI/CD pipeline with GitHub Actions. Every push runs an automated build
and unit test suite on a macOS runner. Pull requests also run SwiftLint with custom rules
that enforce our coding standards — including a custom rule that fails the build if anyone
commits a print() statement instead of using os.Logger. Merging to main automatically
triggers a TestFlight deployment using the App Store Connect API key — no manual Xcode
archiving. Build numbers are automatically set to the GitHub Actions run number so every
TestFlight build is uniquely identifiable."

