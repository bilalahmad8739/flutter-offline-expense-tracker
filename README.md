# 💸 Offline-First Expense Tracker

![Flutter CI](https://github.com/bilalahmad8739/flutter-offline-expense-tracker/actions/workflows/flutter_ci.yml/badge.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![State](https://img.shields.io/badge/State-Provider-blue)
![Storage](https://img.shields.io/badge/Storage-Hive-orange)
![Offline](https://img.shields.io/badge/Offline--first-yes-success)

Track your spending **with or without internet**. Every change is saved on the device first
(Hive), queued, and **synced automatically** when the connection comes back.
Built with clean layers and **Provider** for state management.

---

## ✨ Features

- ⚡ **Works fully offline**: add, edit and delete instantly, no loading spinners
- 🔄 **Auto sync** when the device comes back online, plus pull-to-refresh and a "Sync now" button
- 🧾 **Sync queue** with a pending-changes badge, so you always know what hasn't been uploaded yet
- 🗑️ **Offline deletes** kept as tombstones until the server confirms them
- ⚖️ **Conflict handling**: last write wins, based on `updatedAt`
- 📊 Monthly total and per-category breakdown, with month switcher and category filter
- 🌗 Material 3, light and dark theme
- ✅ Unit tests for the model, the sync logic and the provider, run by GitHub Actions on every push

## 🔄 How sync works

```mermaid
sequenceDiagram
    participant UI
    participant Provider as ExpenseProvider
    participant Repo as ExpenseRepositoryImpl
    participant Hive as Hive (device)
    participant API as Server

    UI->>Provider: addExpense()
    Provider->>Repo: saveExpense()
    Repo->>Hive: put(expense, status = pending)
    Provider-->>UI: list updates instantly
    Note over Provider: online? (connectivity_plus)
    Provider->>Repo: sync()
    Repo->>API: PUT each pending change
    Repo->>Hive: mark synced / remove tombstones
    Repo->>API: GET changes since last sync
    Repo->>Hive: save newer server changes
    Provider-->>UI: badge clears
```

If the device is offline, `sync()` returns immediately and the changes stay queued.
A change that fails to upload stays `pending` and is retried on the next sync.

## 🏗️ Architecture

| Layer | Contents |
|---|---|
| **Domain** | `Expense` entity, `ExpenseRepository` contract, `SyncResult` (pure Dart) |
| **Data** | `ExpenseModel` (+ sync status, tombstones), Hive local source, REST / in-memory remote source, `ExpenseRepositoryImpl` with the sync logic |
| **Presentation** | `ExpenseProvider` (ChangeNotifier), pages and widgets |

The UI only talks to `ExpenseProvider`. The provider only talks to the `ExpenseRepository` contract,
so storage or the server can be swapped without touching any screen.

```
lib/
├── core/
│   ├── error/exceptions.dart
│   ├── network/connectivity_service.dart   # online/offline stream
│   └── utils/formatters.dart                # money & dates
├── features/expenses/
│   ├── domain/
│   │   ├── entities/        # expense, sync_result
│   │   └── repositories/    # expense_repository (contract)
│   ├── data/
│   │   ├── models/          # expense_model (sync status, tombstones)
│   │   ├── datasources/     # Hive local, HTTP + in-memory remote
│   │   └── repositories/    # expense_repository_impl (sync engine)
│   └── presentation/
│       ├── providers/       # expense_provider (ChangeNotifier)
│       ├── pages/           # expenses list, add/edit form
│       └── widgets/         # summary card, tile, sync banner, category style
└── main.dart                # wiring with MultiProvider
```

## 🛠️ Tech stack

`provider` · `hive` / `hive_flutter` · `connectivity_plus` · `http` · `uuid` · `intl` · `equatable` · `mocktail`

## 🚀 Getting started

```bash
git clone https://github.com/bilalahmad8739/flutter-offline-expense-tracker.git
cd flutter-offline-expense-tracker
flutter create . --platforms=android,ios,web
flutter pub get
flutter run
```

By default the app uses an **in-memory fake server**, so you can try sync with no backend.
To sync with a real API:

```bash
flutter run --dart-define=API_BASE_URL=https://your-api.example.com
```

The API needs two endpoints:

| Method | Path | Body / response |
|---|---|---|
| `PUT` | `/expenses/{id}` | expense JSON, with `"deleted": true` for deletes |
| `GET` | `/expenses?since={iso8601}` | list of expenses changed after `since` |

> **Android release builds:** add `<uses-permission android:name="android.permission.INTERNET"/>`
> to `android/app/src/main/AndroidManifest.xml`.

## 🧪 Tests

```bash
flutter test
```

Covers JSON mapping, offline save, tombstone deletes, offline sync skip, push, failed push retry,
last-write-wins pulls, server deletes, monthly totals, category grouping, filters and auto-sync on reconnect.

## 🗺️ Roadmap

- [ ] Budgets per category with alerts
- [ ] Charts (pie / trend)
- [ ] Export to CSV / PDF
- [ ] Firebase Auth + per-user cloud storage

## 👤 Author

**Bilal Ahmad** · Software Engineer · Full-stack Flutter Developer
[GitHub](https://github.com/bilalahmad8739) · [LinkedIn](https://www.linkedin.com/in/bilal-ahmad8739/) · bilalahmad8739@gmail.com
