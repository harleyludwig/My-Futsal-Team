# Brand Guide

## Voice & tone

**Coach-to-coach, not marketing-to-user.** The reader is a busy parent volunteer who just wants their weekend to be less stressful. Talk like a friend at the sideline, not a SaaS landing page.

- Short sentences. Concrete verbs.
- Say what the app *does*, not what it *empowers you to*.
- Never call the user a "power user," "hero," or "champion."
- Confidence, not hype. "Your roster stays on your device" beats "Enterprise-grade local-first architecture."

### The signature line
> **Built by a Dad for Dad coaches.**

Use it once on the home page. Don't overuse it.

### Words we use
roster, court, schedule, stats, drag-and-drop, formation, goalie, sub, tactical board, local, private, one-time

### Words we avoid
platform, ecosystem, solution, empower, unlock, revolutionize, seamless, AI, subscribe, sign up, community

## Colors

The app's default palette (feel free to keep or evolve):

| Token          | Hex       | Use                                                    |
| -------------- | --------- | ------------------------------------------------------ |
| `--brand-blue` | `#1E5FCC` | Primary — buttons, links, headings                     |
| `--brand-navy` | `#0B1E45` | Deep contrast — dark headers, hero backgrounds         |
| `--brand-teal` | `#3AB0A2` | Accent — highlights, badges                            |
| `--court-tan`  | `#E8D9B5` | Warm neutral — matches the futsal court look           |
| `--ink`        | `#111418` | Body text (light mode)                                 |
| `--paper`      | `#FAFBFC` | Body background (light mode)                           |
| `--muted`      | `#6B7280` | Captions, secondary text                               |

**Dark mode is required.** The app itself supports light, dark, and system — the site should too. Invert `ink`/`paper` and darken `court-tan` toward `#3A2F1F` for the dark palette.

**Smart contrast rule:** the app's own smart-contrast system exists because black and white team colors blend into system backgrounds. Follow the same principle on the site: never let a colored element rely on a color-only cue against a background that might match it.

## Typography

- **Headings:** a geometric sans (Inter, Manrope, or Söhne). Bold weights. Tight line-height.
- **Body:** the same family at 400/500. 16–18px on desktop, 15–16px on mobile.
- **Numbers / stats:** use a tabular-figures variant so scores line up.
- Avoid decorative or sport-jersey fonts — the app is understated, the site should be too.

## Logo & icon

- The app icon is the primary mark: a stylized blue futsal court on a gradient. See `../../marketing/` or the Xcode `Assets.xcassets/AppIcon.appiconset/` for the source PNGs.
- On light backgrounds, use the icon as-is.
- On the deep navy hero background, the icon reads fine at 96px+; below that, add a 4px light halo or place on a white rounded-square card.
- **Do not** recolor the icon, add taglines to it, or place text over it.

## Photography & imagery

- Real screenshots > mockups. Show the app doing real work.
- If you use lifestyle photos, prefer kids playing indoor soccer / futsal — not stock stadium shots. No faces of identifiable minors without a release.
- Keep imagery warm and grounded (school gym, recreation center) — not stadium-slick.

## Do / Don't

**Do**
- Lead with the coach's problem, not the app's features.
- Show the drag-and-drop court in motion (short looping video or GIF).
- Say "one-time $0.99" every time price comes up — the "no subscription" angle is a selling point.
- Mention the Nile Garden donation prominently.

**Don't**
- Compare directly to competitor apps by name.
- Promise features that don't exist yet (no roadmap teasing).
- Use "AI," "smart" (in the buzzword sense), or "cloud" — the app is deliberately none of those.
- Collect emails, analytics, or use third-party trackers without saying so in the site's own privacy notice. The app is privacy-first; the site has to match.
