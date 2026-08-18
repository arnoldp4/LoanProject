# LoanProject

Lists loans from a JSON API, shows the details of a selected loan, and previews the documents attached to it.

Swift, UIKit built entirely in code, Combine for async work, MVVM with a coordinator. No third-party dependencies.

## Quick start

Needs Xcode 15 or newer. Deployment target is iOS 14.0.

```bash
open LoanProject.xcodeproj
```

Pick the `LoanProject` scheme and hit `⌘R`. Nothing to install and nothing to configure: no package manager, no API key, no local server. Data comes from a public endpoint at launch:

```
https://raw.githubusercontent.com/andreascandle/p2p_json_test/main/api/json/loans.json
```

From the command line:

```bash
xcodebuild -project LoanProject.xcodeproj -scheme LoanProject -destination 'platform=iOS Simulator,name=iPhone 16 Pro' build
```

## Architecture

```
SceneDelegate
└── AppCoordinator                    owns the nav stack, builds screens
    ├── LoanListViewController        ← LoanListViewModel      ← LoanRepository
    ├── LoanDetailViewController      ← LoanDetailViewModel
    └── LoanDocumentsViewController   ← LoanDocumentsViewModel ← LoanRepository

LoanRepository (protocol)
└── RemoteLoanRepository → APIClient → URLSession
```

```
App/         coordinator and lifecycle
Models/      Decodable value types
Networking/  APIClient, LoanRepository, APIError, configuration
Features/    one folder per screen: ViewModel + ViewController + row models
Common/      ViewState, StatusView, Formatters, layout helpers
```

View controllers do layout and forward user intent. They hold no business rules and never see `URLSession`. View models publish state and take plain method calls as input; only `LoanRowViewModel` imports UIKit, for risk colours.

Navigation lives in `AppCoordinator`. Screens expose closures (`onSelectLoan`, `onSelectDocuments`) instead of pushing the next controller themselves, so no screen knows about another and any of them can be presented on its own. That indirection costs a few lines per screen and pays for itself the moment a flow changes or a screen needs to be reused.

`LoanRepository` is a protocol. View models depend on it rather than on `APIClient`, which keeps the network out of them and gives tests a place to stand.

### One state per screen

```swift
enum ViewState<Value> {
    case idle, loading, loaded(Value), empty(EmptyContent), failed(APIError)
}
```

A single enum instead of separate `isLoading` / `error` / `items` properties. Contradictory combinations stop being representable, `StatusView` renders loading, empty and failure the same way everywhere, and "this loan has no documents" is the ordinary empty path rather than a case the documents screen has to special-case.

### Combine

`URLSession.dataTaskPublisher`, validate the status code, decode, map everything into `APIError`. Publishers stay on a background scheduler and view models hop to main. View controllers subscribe with `[weak self]` and keep cancellables per screen.

The list screen runs two pipelines rather than one. The first holds the repository result in a `CurrentValueSubject`. The second combines that result with the current query (search text, facets, sort order). Keeping them apart means sorting, filtering and typing never touch the network, and a refresh does not wipe the filters the user set. The in-flight request sits in a single-slot cancellable, so a fast pull-to-refresh cancels the previous request instead of racing it.

Query handling is a pure function over a value type, `LoanListQuery.apply(to:)`, so the interesting logic is testable without UIKit.

### Other decisions

**Combine over async/await.** `async/await` back-deploys to iOS 13, so the iOS 14 floor did not decide this. Combine matches the existing codebase. `LoanRepository` is the boundary, so switching later means rewriting one layer and leaving the view models alone.

**No dependencies.** `URLSession`, `Codable`, Combine and QuickLook cover everything here. Nothing else would have earned the maintenance.

**Programmatic UIKit.** Layout is reviewable in a diff, there is no generated XML to merge, and every screen is built through an initialiser that takes its dependencies.

**iOS 14 floor.** The deployment target turns any iOS 15+ API into a compile error, which is the guard rail worth having. Modern APIs that do exist on 14 are used throughout: compositional list layout, diffable data sources, cell registrations and `UIMenu`.

**`Decimal` for money.** Amounts and installments decode as `Decimal`, so formatting is not exposed to binary floating-point rounding.

## Features

**Search** across borrower name, email and purpose. Debounced, case and diacritic insensitive.

**Filtering** by risk rating and purpose. Both are multi-select and combine with each other and with search. The toolbar icon fills in while a filter is active, and there is a clear action.

**Sorting** by amount, term, risk rating, credit score or purpose. Every loan in the sample payload has the same amount, so *amount: high to low* looks inert; sort by term or risk to see it work. Comparators fall back to borrower name and id, otherwise rows shuffle between passes because `sorted(by:)` is not stable.

**Document preview** through QuickLook. Files download to the caches directory first, since QuickLook wants a file URL, and the same screen handles images and PDFs without branching on type. Loans with no documents get a clear message instead of an empty list.

**Failure handling.** Offline, server and malformed-payload failures each get their own plain-language message and a retry button rather than a dead screen.

**Empty states** distinguish "no loans" from "nothing matches your search".

**Accessibility and dark mode.** Dynamic Type throughout, one composed VoiceOver label per row instead of six fragments, and risk shown as a letter as well as a colour.

### Assumptions

The payload leaves three things open. `interestRate` is treated as an already-formatted percentage, so `0.8` renders as `0.8%`. Currency is assumed to be USD and isolated in `Formatters`, so it is a one-line change when the API starts sending a code. Document paths arrive root-relative and are resolved in `APIConfiguration` against the repository root, where the sample file actually lives.

## Next steps

**Tests.** This is the real gap. The seams are in place, `LoanRepository` is a protocol and a stub returning `Just(loans)` or `Fail(error:)` drives every state without a network, but there is no test target yet. `LoanListViewModel` (load, failure, refresh not clearing filters), `LoanListQuery` and the `Decodable` conformances are what I would cover first.

**Disk caching** of the last loans response so a cold launch with no connection shows the previous list instead of an error screen.

**Pagination**, if the endpoint ever outgrows a single static file.
