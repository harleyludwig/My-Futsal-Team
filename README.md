# My Futsal Team

<p align="center">
  <img src="docs/roster-ipad.png" alt="My Futsal Team roster on iPad" width="500">
</p>

A season-long futsal coaching app for iPhone and iPad. Manage the roster, run live games on an interactive court, track stats, and plan lineups across the season. Imports a finished roster from the companion [TryoutDay](https://github.com/harleyludwig/TryoutDay) app at the start of a new season.

## Platforms

- iPhone (portrait), iPad (all orientations), iPhone Duo (fully-open landscape + half-open split layouts)
- iOS 17+, SwiftUI, Swift 5
- Bundle id: `com.harleyludwig.FutsalManager`

## Core features

- **Home dashboard** — season record, next game card, top goal scorers / assist leaders / goalies
- **Court** — interactive pitch for live game lineups; adapts layout to iPad landscape, iPhone portrait, and iPhone Duo postures
- **Roster** — side-by-side list and player detail on larger displays, with photos, numbers, and per-player stats
- **Schedule** — read-only lineup view per scheduled game
- **Settings** — team identity, season management, import / export, display options

## iPad + Duo resizability

The app adapts dynamically to screen size and the iPhone Duo hinge:
- iPad fully-open landscape → sidebar + court + subs rail
- iPhone Duo half-open → split environment (`observesHalfOpen`)
- Regular iPhone locked to portrait; iPad/Duo allow all orientations via a runtime `UIApplicationDelegate`

## Roster import

The Import Roster screen in Settings accepts the JSON export from [TryoutDay](https://github.com/harleyludwig/TryoutDay), so a finished tryout team seeds a new season in one tap. Duplicates are skipped.

## Related apps

- [TryoutDay](https://github.com/harleyludwig/TryoutDay) — the iPad tryout registration app that feeds this one
- [Nile-Futsal](https://github.com/harleyludwig/Nile-Futsal) — a team-specific fork with the Nile Garden Panther Pride crest, CloudKit sync, and the shared roster JSON format
