# SpendWise

**An offline-first personal finance app for iOS, with on-device AI answers about your spending and UPI payments.**

Built with Swift, SwiftUI, GRDB (SQLite) and Supabase. Every change is saved on the phone first and synced in the background through a Change Data Capture (CDC) engine built on SQLite triggers. The app works without a network, and a change made offline is never lost.

<p align="center">
  <img src="docs/screenshots/01-launch.png" width="200" alt="Launch screen">
  <img src="docs/screenshots/02-dashboard.png" width="200" alt="Home dashboard">
  <img src="docs/screenshots/09-assistant.png" width="200" alt="Ask SpendWise assistant">
  <img src="docs/screenshots/05-scan.png" width="200" alt="Scan and pay">
</p>

---

## Contents

- [Features](#features)
- [Architecture](#architecture)
- [Offline-first CDC sync](#offline-first-cdc-sync)
- [On-device AI assistant](#on-device-ai-assistant)
- [UPI payments and their limits](#upi-payments-and-their-limits)
- [Design system](#design-system)
- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Testing and CI](#testing-and-ci)

---

## Features

### Sign in and launch

<img src="docs/screenshots/00-login.png" width="240" align="right" alt="Sign in screen">

- Email and password sign-in through **Supabase Auth**, with clear messages for common errors such as an unconfirmed email.
- A launch screen and splash screen with the SpendWise wallet logo, in the user's chosen theme.
- User IDs are stored in lowercase so they match Postgres UUID text exactly. Sync relies on this.

<br clear="right">

### Home dashboard

<img src="docs/screenshots/02-dashboard.png" width="240" align="right" alt="Home dashboard">

- **Total balance** card, plus this month's spending.
- **Income and expense** tiles for the current month.
- A **monthly spending** bar chart built with Swift Charts.
- **Recent** transactions with payment-method icons (UPI, card, cash, net banking), plus a *Pending* label for unconfirmed payments.
- A **sync banner** ("Up to date", "Syncing…", "Offline") driven by the sync engine and the network monitor.
- Updates live: the screen observes the database with GRDB `ValueObservation`, so a change pushed from another device appears instantly without a reload.

<br clear="right">

### History

<img src="docs/screenshots/03-history.png" width="240" align="right" alt="Transaction history">

- Every transaction, **grouped by day** with each day's net total.
- **Search** and **All / Expenses / Income** filters.
- Swipe to delete. Deletes sync too: a trigger writes a *tombstone* row, so the server removes the record as well.
- **+** opens the Add Transaction sheet: amount, title, category, payment method, date and note.

<br clear="right">

### Budgets

<img src="docs/screenshots/04-budget.png" width="240" align="right" alt="Budgets">

- A monthly **summary ring** showing the share of budget used, how much is left or over, and how many categories are over budget.
- **Per-category budgets** (Food, Transport, Shopping and others) with progress rings that turn orange near the limit and red when over.
- Weekly and monthly periods, plus an overall budget.
- Budgets sync through the same CDC pipeline as transactions.

<br clear="right">

### Scan & Pay: the raised centre tab

<img src="docs/screenshots/05-scan.png" width="240" align="right" alt="Scan and Pay">

- The large teal **Scan** button sits above the tab bar so it's always one tap away.
- Scans any UPI QR code with **AVFoundation**. Without a camera, as on the Simulator, you can pick a QR image from Photos and **CoreImage** reads it.
- Parses `upi://pay?pa=…&pn=…&am=…` into payee, name, amount and merchant code, then shows a confirmation sheet.
- Unit tests cover the parser: merchant codes, personal codes, invalid codes and amounts of zero.

<br clear="right">

### Pay by UPI ID

<img src="docs/screenshots/06-pay.png" width="240" align="right" alt="Pay by UPI ID">

- Type a **UPI ID**, which is checked as you type, an optional name and an amount, or tap **Scan QR instead**.
- Pick an app from the tiles: Google Pay, PhonePe, Paytm, BHIM or any UPI app.
- When you return to SpendWise it asks **"Did your payment go through?"** and records the answer as a completed or *pending* UPI transaction, or doesn't record it. See [UPI payments and their limits](#upi-payments-and-their-limits) for why this step exists.

<br clear="right">

### Side menu

<img src="docs/screenshots/07-side-menu.png" width="240" align="right" alt="Side menu">

- Opened with **☰** on every main screen. Titles stay small and inline in the top bar, which leaves more room for content.
- A profile header plus a **"This month" card** showing spending against total budget.
- Links to Analytics, Ask SpendWise, Add Transaction and Settings, plus **Sign Out**.

<br clear="right">

### Analytics

<img src="docs/screenshots/08-analytics.png" width="240" align="right" alt="Analytics">

- **3, 6 or 12-month** spending versus income chart.
- **Spending by category**, using each category's name, icon and colour.
- **Export to PDF** with PDFKit, shared from the share sheet.

<br clear="right">

### Ask SpendWise: on-device AI

<img src="docs/screenshots/09-assistant.png" width="240" align="right" alt="Ask SpendWise assistant">

- Ask questions in plain English: *"How much did I spend this month?"*, *"Where did my money go last month?"*, *"Compare this month with last month"*.
- Runs completely on the iPhone with **Apple Foundation Models**. No transaction data leaves the device.
- Reachable from any screen through the floating **✨** button. More detail in [On-device AI assistant](#on-device-ai-assistant).

<br clear="right">

### Settings and theme

<img src="docs/screenshots/10-settings.png" width="240" align="right" alt="Settings">

- Account details, a background-sync toggle and **Sync now**.
- A **System / Light / Dark** theme, saved with `@AppStorage` and applied to every screen and sheet.
- The *Midnight teal* palette uses asset-catalogue colours with light and dark versions, so there are no hard-coded colours in code.

<br clear="right">

---

## Architecture

MVVM plus Clean Architecture layers, coordinators for navigation, and Swift concurrency (async/await and actors) throughout. The app doesn't use `DispatchQueue.main` or Combine pipelines for its logic.

```
App/            SpendWiseApp, AppCoordinator (tabs, side menu, sheets), DeepLinkRouter
Core/
  Database/     DatabaseManager (GRDB + migrations), TriggerBuilder, SyncManager,
                PayloadGenerator, SyncTableRegistry, ColumnNameMapper, ServerRowWriter
  Network/      Supabase client, APIClient (Alamofire + URLCache), RealtimeManager,
                NetworkMonitor (NWPathMonitor actor)
Domain/         Models (Transaction, Budget, Category, UPIPayment, UPIQRCode),
                repository protocols, use cases, SpendingCalculator
Data/           Local GRDB repositories, remote Supabase data sources
Features/       Auth, Dashboard, Transactions, Budget, Payment, Scanner,
                Analytics, Assistant, Settings
DesignSystem/   Cards, side menu, splash and theme, buttons, modifiers
supabase/       SQL schema + Edge Functions (sync-push, create-upi-order, verify-upi-payment)
```

- **Views** observe `ObservableObject` view models, held with `@StateObject`.
- **View models** call use cases. They never touch the database directly.
- **Repositories** are protocols with GRDB (local) and Supabase (remote) implementations. Tests inject mocks.

---

## Offline-first CDC sync

This is a port of a production Change Data Capture engine, moved from a local MySQL target to Supabase.

```
 local write (flag = 0)                     server change
        │                                        │
        ▼                                        ▼
 SQLite trigger writes a JSON diff        Supabase Realtime (WebSocket)
 of changed fields into `changed`               │
        │                                        ▼
        ▼                                 ServerRowWriter saves with flag = 1
 PayloadGenerator: rows WHERE            (trigger does NOT fire, so nothing
 changed != '{}'  → snake_case keys       is ever pushed back: no sync loop)
        │
        ▼
 Edge Function `sync-push` (UPDATE, else INSERT; user id from the JWT)
        │ 200
        ▼
 clear `changed` only where it still equals the pushed snapshot
```

- **Diffs, not whole rows.** The INSERT trigger captures every column, and the UPDATE trigger captures only the fields that changed, including a recursive diff for JSON columns.
- **The `flag` column prevents sync cycles.** Local writes use `flag = 0` and fire the triggers. Writes that come from the server use `flag = 1` and don't.
- **Safe partial updates.** The server applies each change as an UPDATE of the caller's row and falls back to INSERT. A bulk upsert would wipe the columns a partial diff doesn't carry.
- **No lost edits.** `changed` is cleared only if it hasn't changed since the push started, so an edit made while a push is in progress survives.
- **Deletes** are recorded as tombstones and sent as `deletes: [id]`.
- **Naming.** Local columns use camelCase and Postgres uses snake_case. `ColumnNameMapper` converts between them in both directions.

---

## On-device AI assistant

```
question ─▶ LanguageModelSession (Apple Foundation Models, on-device)
                 │ decides which tool to call
                 ▼
   ┌───────────────────────────────────────────────────────────┐
   │ SpendingSummaryTool · CategoryBreakdownTool ·             │
   │ ComparePeriodsTool  · TopMerchantsTool · ListTransactions │
   └───────────────────────────────────────────────────────────┘
                 │ each calls SpendingCalculator (pure Swift, unit-tested)
                 ▼
          exact numbers ─▶ model writes a short, friendly answer
```

- **The model never does arithmetic.** Language models are bad at sums, so the instructions forbid it. Every number comes from `SpendingCalculator`, a deterministic and tested Swift type, through **tool calling** with `@Generable` arguments.
- **Private by design.** The model and the data both stay on the device, so no API key, server or network is needed.
- Replies **stream** in as they're generated. The app handles devices that can't run Apple Intelligence (shown as unavailable), context-window limits and guardrail errors.

---

## UPI payments and their limits

UPI apps now **block payments to personal accounts when another app starts them**. This is an anti-fraud rule in Google Pay, PhonePe and Paytm. SpendWise works within that rule:

| Payee | What SpendWise does |
|---|---|
| **Shop or merchant QR code** (has a merchant code) | Opens the chosen UPI app through a deep link with payee, amount and note filled in. |
| **Person**: typed UPI ID or personal QR code | Copies the UPI ID and opens the app's home screen. You paste the ID into "Pay UPI ID" there, which counts as starting the payment inside the app, so it's allowed. |

Without a payment gateway a personal app can't check a UPI payment's status with the bank. So when you come back, SpendWise asks whether the payment went through and records it as **completed**, **pending** or not at all. Payment links use each app's own format (`gpay://upi/pay`, `phonepe://pay`, …), and merchant-only fields (`tr`, `url`) are sent only to merchants, because Google Pay rejects them on person-to-person payments.

---

## Design system

- **Card layout**: a teal hero card, rounded cards on a soft background, and a floating tab bar with a raised Scan button.
- **Colours** come from the asset catalogue (`ThemeBackground`, `ThemeCard`, `HeroCard`, `AccentColor`), each with light and dark versions.
- Follows Apple's Human Interface Guidelines: SF Symbols, Dynamic Type, accessibility labels on every control, and the standard `TabView`, `NavigationStack`, toolbar, sheets and dialogs.
- Logs with `os.Logger`, never `print()`.

---

## Tech stack

| Layer | Technology |
|---|---|
| Language | Swift 5.9 mode, default MainActor isolation |
| UI | SwiftUI, with UIKit where needed (camera, collection views) |
| Charts | Swift Charts |
| Local database | GRDB (SQLite) with CDC triggers |
| Backend | Supabase: Postgres, Auth, Realtime, Edge Functions (Deno) |
| Networking | Alamofire with URLCache (categories cached for an hour) |
| AI | Apple Foundation Models (on-device), tool calling |
| Payments | UPI deep links, AVFoundation QR scanning, CoreImage |
| PDF | PDFKit |
| Minimum iOS | iOS 26 (needed for Foundation Models) |

---

## Getting started

1. Clone the repo and open `SpendWise.xcodeproj` in Xcode 26 or later.
2. Create a Supabase project and run the SQL in `supabase/` to create the tables, row-level security policies and Realtime publication.
3. Deploy the Edge Functions:
   ```bash
   supabase functions deploy sync-push
   ```
4. Set `SUPABASE_URL` and `SUPABASE_ANON_KEY` in the build settings. They're read from `Info.plist`.
5. Build and run on an iPhone or the Simulator. The assistant needs a device that supports Apple Intelligence.

---

## Testing and CI

- **XCTest** unit tests cover the CDC triggers (`TriggerBuilder`), payload generation, record persistence, view models, the spending calculator and the UPI QR parser.
- **GitHub Actions** runs the build and unit tests on every push, SwiftLint with custom rules (no `print()`, no `DispatchQueue.main`) on pull requests, and a TestFlight upload on merge to `main`.

> The screenshots use demo data on the Simulator.
