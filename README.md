# APOD

A SwiftUI iOS app that browses NASA's [Astronomy Picture of the Day](https://apod.nasa.gov/apod/astropix.html). It shows a newest-first list of entries — thumbnail, date, and title per row — with infinite scrolling and pull-to-refresh. Tapping a row opens a detail view with the full-size image, explanation, and copyright. Video entries show a thumbnail and an "Open Video" link.

## Requirements

- Xcode 26+
- iOS 26.2+ (deployment target)
- A free NASA API key from [api.nasa.gov](https://api.nasa.gov)

## Setup

The API key is kept out of version control. Before building, create your local secrets file:

```sh
cp APOD/Secrets.swift.example APOD/Secrets.swift
```

Then open `APOD/Secrets.swift` and replace the placeholder with your NASA API key:

```swift
enum Secrets {
    static let apodAPIKey = "YOUR_NASA_API_KEY_HERE"
}
```

`APOD/Secrets.swift` is gitignored and must never be committed. Only the `Secrets.swift.example` template is tracked.

> The key is compiled into the app binary (as with any client-side key); keeping it in an untracked file keeps it out of git history. NASA's APOD key is free and rate-limited — rotate it any time at [api.nasa.gov](https://api.nasa.gov).

## Build & run

Open `APOD.xcodeproj` in Xcode, select an iOS Simulator, and Run (⌘R).

From the command line:

```sh
xcodebuild -project APOD.xcodeproj -scheme APOD \
  -destination 'generic/platform=iOS Simulator' build
```

## Architecture

The app separates the API's data shape from the app's domain model, with a mapper and network manager in between. Dependencies are injected via protocols, so each layer is swappable for tests.

```
ListView / DetailView   ← SwiftUI views
      │
ListViewModel           ← @Observable @MainActor; paging, sorting, state
      │
NetworkManager          ← injects service + mapper; fetches then maps
   ┌──┴──┐
APODService  AstroMapper
   │             │
APIAstroModel → AstroModel   (API model → domain model)
```

| Layer | Type | Responsibility |
|---|---|---|
| API model | `APIAstroModel` | `Decodable` DTO mirroring the APOD JSON exactly. |
| Domain model | `AstroModel` | The model the app/views use — resolved URLs, parsed date, `displayDate`/`isVideo`. |
| Mapper | `AstroMapper` : `AstroMapping` | Maps `APIAstroModel` → `AstroModel` (URL selection, date parsing). |
| Service | `APODService` : `APODServiceRepresentable` | Makes the HTTP request, returns `[APIAstroModel]`. |
| Network manager | `NetworkManager` : `NetworkManaging` | Injects service + mapper; fetches then maps to `[AstroModel]`. |
| View model | `ListViewModel` | Paging, newest-first ordering, dedup, error/loading state. |

Non-UI types (models, mapper, service, manager) are marked `nonisolated` because the project defaults every type to `@MainActor` (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`).

### Paging

The APOD API has no offset paging, so the list pages by date window. The cursor starts at today; each page fetches a 10-day window `[cursor-9 … cursor]`, then the next cursor is the day before the earliest date fetched. Paging stops at the APOD epoch, `1995-06-16`. If today's image isn't published yet (the API returns HTTP 400), the first window shifts back a day and retries once.

## Project structure

```
APOD/
├── App/                 APODApp entry point
├── Models/
│   ├── API/             APIAstroModel (API DTO)
│   └── AstroModel       domain model + MediaType
├── Mapper/              AstroMapper
├── Manager/             NetworkManager
├── Service/             APODService + APODError
├── Scenes/
│   ├── ListViewScene/   ListView + ListViewModel
│   └── DetailViewScene/ DetailView
├── Views/               RowView
├── Resources/           Assets.xcassets
└── Secrets.swift        (gitignored — your API key)
```
