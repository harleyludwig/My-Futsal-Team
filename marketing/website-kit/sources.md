# Sources — where the ground truth lives

If any two documents in this kit disagree, the file listed here is the authority. Paths are relative to the app repo root: `My Coaching Apps/My Futsal Team/`.

## App Store listing (canonical marketing copy)

**`marketing/app-store-copy.md`**
Contains the shipped: name, subtitle, promotional text, full description, keywords, "What's New," support URL, marketing URL, copyright, age-rating outcome, and categories. If the site needs to describe the app in Apple's own voice, this is the source.

## Privacy policy (canonical legal text)

**`marketing/privacy-policy.html`** — the shipped HTML version
**`marketing/privacy-policy-notion.md`** — the same content formatted for Notion

Use one of these on the site's `/privacy` page. **Do not rewrite** — the wording was chosen to match the App Store privacy declarations.

## App icon (canonical mark)

**`FutsalManager/Assets.xcassets/AppIcon.appiconset/`**
Contains the 1024×1024 App Store master and all the derived sizes iOS needs. Pull the biggest one for the site.

## Soccer variant brief (context for future scope)

**`marketing/soccer-app-brief.md`**
A handoff document describing a planned soccer version of the app. Not relevant to the futsal site, but useful context if someone asks "why futsal specifically?" — the answer is "because there's a separate soccer variant planned."

## Feature ground-truth (the code itself)

If a feature description in this kit ever needs verification, these are the shipped source files:

- **Models:** `FutsalManager/Models/` — `Season.swift`, `Player.swift`, `Game.swift`, `FormTemplate.swift`
- **Views:** `FutsalManager/Views/Settings/SettingsView.swift` shows every Settings section (the site's feature list should match)
- **Import/export schema:** `FutsalManager/Utilities/TeamImportExport.swift`
- **Onboarding flow:** `FutsalManager/Views/OnboardingView.swift`

## Contact

**`support@oso-creations.com`** — put this on the site verbatim. It's the address the App Store listing uses.

## Bundle & versioning facts

- Bundle ID: `com.harleyludwig.FutsalManager`
- Minimum iOS: **17.0**
- Copyright: `© 2026 Harley Ludwig`
- Price: **$0.99 USD**, one-time
- Donation: **$0.10 per sale** to Nile Garden Elementary futsal team

## Git repo

Everything above lives in a private git repo. If the website project needs a specific file, ask the app maintainer to export it — do not clone the app repo just to fetch marketing assets.
