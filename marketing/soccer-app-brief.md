# Soccer App — Project Brief for New Chat

*Paste this as your first message in the new Claude chat, adjusting the code path to wherever you forked the repo to. It gives Claude the full context of what you're building on top of.*

---

## Copy-paste starter message

Below the `---` is the exact text to paste when you start the new chat. Edit the placeholder path to match wherever you fork the code.

---

Hi Claude — I'm starting a new iOS app project that builds on top of **My Futsal Team**, an app I already shipped to the App Store. The new app is for **outdoor soccer** rather than futsal. I want to preserve the architecture and reuse most of the code, then diverge where soccer differs.

## The codebase you're building on

The forked project lives at:

```
/Users/harleyludwig/Desktop/Code/[NEW-FOLDER-NAME]
```

It's a fork of my distribution app located at `/Users/harleyludwig/Desktop/Code/FutsalManager-Distribution`. I have full commit history in the fork.

## What the base app does (My Futsal Team)

- **iOS 17+, SwiftUI + SwiftData, local-only** (no networking, no accounts, no iCloud, no third-party SDKs)
- Bundle ID `com.harleyludwig.FutsalManager` — the new soccer app will need its own
- Five tabs: **Home / Court / Roster / Schedule / Settings**
- **Onboarding wizard** (5 steps: season name, team type Boys/Girls/Co-ed, tracking mode Grade/Age/BirthYear, team identity)
- **Roster** with photos, jersey numbers, parent phone, dynamic user-defined forms, gender (co-ed only)
- **Court** — tactical board with drag-and-drop player positioning, queue-based subs (up to 3 stacked per position), formation picker (3 futsal formations)
- **Schedule** — upcoming + completed games, opponent, date, location, per-game scorer/assist/goalie entry with player-ID stat attribution
- **Settings** — DisclosureGroup sections: Team Info (name, colors, logo photo-or-emoji), Form Tracking, Season Management (Same Team rollover with automatic advancement, or New Team wipe → onboarding), Display (stat leaderboard toggles, Light/Dark/System appearance)
- **Smart contrast** on team colors (auto-lighten black or auto-darken white against system background)
- **App Store pricing:** $0.99 with $0.10 per sale committed to Nile Garden Elementary futsal (the soccer version will need its own pricing/donation decisions)

## Key architectural patterns to preserve

- **Local-only SwiftData** — no CloudKit. Data lives on device.
- **@AppStorage** for app-wide preferences (leaderboard toggles, color scheme)
- **Custom forms** — `FormTemplate` + `FormCompletion` relationship, forms are user-defined per season
- **Player stat attribution by UUID** — `GoalEvent.scorerID` / `assistID`, `GoalieAppearance.goalieID`, so renames don't break stat reversal
- **Season lifecycle** — `endSeasonSameTeam` advances trackingValue, copies forms/colors forward; `startNewTeam` wipes everything and re-runs onboarding
- **Smart contrast** — `Color.adjustedForContrast(against:)` in `Utilities/ColorHex.swift`; season provides `primaryColorAdjusted(for:)` and `secondaryColorAdjusted(for:)` helpers

## What's DIFFERENT for soccer

This is where the new app diverges. Some of these are simple ports, others require deeper design work.

### 1. Variable field size (BIG change)

Youth soccer scales up as kids get older:

| Age group | Format | Field size | Notes |
|---|---|---|---|
| U6–U8 | 4v4 | Small | No goalie in some leagues |
| U9–U10 | 7v7 | Small-sided | 1 GK + 6 outfield |
| U11–U12 | 9v9 | Medium | 1 GK + 8 outfield |
| U13+ | 11v11 | Full | 1 GK + 10 outfield |

The **Court** tab currently has 3 hardcoded futsal formations (5-a-side). For soccer it needs to handle formation-per-format, and the format itself becomes a season-level setting alongside tracking mode. Home page's "Court" tab position display needs to accommodate up to 11 tokens visually (vs 5 today).

### 2. Vastly more formations

Futsal: 3 formations (2-2 Balanced, 3-1 Pivot, 1-2-1 Diamond) — all 5-a-side.

Soccer needs at minimum:

- **4v4:** 1-2-1, 2-1-1, 1-1-2, box
- **7v7:** 2-3-1, 3-2-1, 2-2-2, 3-3
- **9v9:** 3-3-2, 3-4-1, 2-4-2, 4-3-1
- **11v11:** 4-4-2, 4-3-3, 4-2-3-1, 3-5-2, 5-3-2, 3-4-3, 4-5-1, 4-1-4-1

That's ~20 formations. The `Formation` struct (`Models/Formation.swift`) needs to gain a `format: String` field (or an enum) and formations get filtered by the season's field-size setting.

### 3. Positions are named differently

Futsal: GK, LB, RB, LW, RW, PIVOT, DEF, LM, CM, RM (nine labels total).

Soccer has:

- GK (Goalkeeper)
- CB, LB, RB, LCB, RCB, LWB, RWB (defenders)
- CDM, CM, CAM, LM, RM, LCM, RCM (midfielders)
- LW, RW, ST, CF, SS (forwards)

Way richer taxonomy. `FormationPosition.key` needs to accommodate this.

### 4. Card tracking (new)

Yellow and red cards need to be recorded per game per player. In some leagues, cumulative yellows across a season lead to suspensions (2 yellows = 1 game ban, etc.).

Suggestion: new `CardEvent` model similar to `GoalEvent`, with `cardType: String` ("yellow" | "red") and `playerID`, `playerName`, `game` relationship. Add tracking to `ScheduleViewModel.finalizeGame`.

### 5. Substitution rules by league

- **Youth rec:** unlimited subs, players can re-enter
- **Youth competitive / U15+ competitive:** limited subs (5 per game typical), no re-entry in some rules
- **High school:** ~3-5 subs per half, no re-entry after being subbed off

The Court tab's queue system works fine for tracking rotations, but for competitive soccer we may want to warn if a player is being subbed too many times, or count subs against a limit.

### 6. Match duration by age

Futsal is typically 2 × 20 minutes running clock.

Soccer varies wildly:
- U6: 4 × 8-min quarters
- U8: 2 × 20-min halves
- U10: 2 × 25-min halves
- U12: 2 × 30-min halves
- U14: 2 × 35-min halves
- U16+: 2 × 40-min halves
- U19/HS: 2 × 40-45-min halves

Currently the app doesn't track match time at all. If the user wants a **game timer** on the Court tab (with halftime, stoppage, etc.), that's new.

### 7. Offside tracking (optional advanced)

Some coaches want to log offside calls against their team. Not critical for v1.

### 8. Multiple competitions / cup vs league (optional)

Some clubs have both league games and cup games in the same season. Currently every game just has an opponent + date. Could add a "competition" tag or leave it in the location field.

### 9. Position-specific stats (optional)

For soccer, tackles / clean sheets / passes / dribbles matter more than for futsal. Currently we only track goals/assists/saves. Expandable but only if the user cares.

## Suggested v1 scope for the soccer app

Focus on the **direct ports + biggest wins**, defer the rest:

1. Rename everything from "Futsal" → "Soccer" (app name, permission strings, description, etc.)
2. Add a **field size / format** setting to Season and Onboarding (4v4, 7v7, 9v9, 11v11)
3. Rebuild `Formation.swift` with ~20 formations, filtered by season format
4. Extend `FormationPosition` labels for the richer soccer taxonomy
5. Add **CardEvent** model + UI in GameEntryView + display in GameDetailView
6. New bundle ID (e.g. `com.harleyludwig.SoccerCoach`)
7. New app icon
8. Everything else (game timer, sub limits, offside, competitions) → v1.1+

The above list gives you a differentiated soccer app while reusing 80%+ of the futsal code. Everything not listed is a direct port with no changes.

## Where I want to start

I want to start by [PICK ONE]:

- Designing the data model changes for variable field sizes
- Building the expanded formation catalog
- Adding card tracking
- Renaming everything and getting a clean-build baseline
- Something else — let's discuss

---

## Steps to actually fork the code

Before you paste the message above, fork the project. Suggested commands (adjust `SoccerCoach` to whatever name you like):

```bash
cd ~/Desktop/Code
git clone FutsalManager-Distribution SoccerCoach
cd SoccerCoach
git remote remove origin   # so the new repo doesn't push back to the futsal one
# (leave the .git history in — useful for reference)
```

Then in the new chat, when you paste the starter message, update the `[NEW-FOLDER-NAME]` placeholder to `SoccerCoach` (or whatever you named it).

## What NOT to bring to the new chat

- Task IDs from this chat (they're session-scoped)
- Specific commit hashes (the new repo has its own)
- App Store Connect specifics (my Futsal Team's record isn't relevant)

Everything else — the architecture, patterns, bug fixes, and design decisions — carries forward automatically because it's all in the code.
