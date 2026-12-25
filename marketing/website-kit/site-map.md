# Site Map

A small marketing site — 4 core pages, 1 legal page. Don't over-build.

```
/                    Home
/features            Features (deep dive)
/support             Support & FAQ
/giving-back         The Nile Garden story
/privacy             Privacy policy (already exists — see sources.md)
```

## `/` — Home

The one page most visitors will ever see. Structure top-to-bottom:

1. **Hero**
   - Headline: a tagline from `copy-bank.md`
   - Subhead: the 50-word pitch, trimmed
   - Primary CTA: "Get it on the App Store" (App Store badge)
   - Right side (desktop) / below (mobile): phone mockup with a real screenshot (Home tab or Court tab)
   - Small line under the CTA: "$0.99 · one-time · no subscription"

2. **The pitch, in three tiles**
   - Roster · Court · Schedule — one icon + one sentence each
   - Keep it scannable in under 5 seconds

3. **Show the court**
   - A short looping video or animated screenshot of the drag-and-drop tactical board
   - Caption: "Move players. Rotate subs. That's it."

4. **Feature grid** (6 tiles from `feature-list.md`)
   - Custom forms · Season rollover · Goalie tracking · TryoutDay interop · Smart color contrast · 100% local

5. **The "Built by a Dad for Dad coaches" strip**
   - Photo / illustration (optional)
   - 2–3 sentences on why the app exists
   - Signature line

6. **Giving back**
   - "10¢ from every sale supports the Nile Garden Elementary School futsal team."
   - Link to `/giving-back`

7. **Final CTA**
   - App Store badge again
   - Price reminder

8. **Footer**
   - Links: Features · Support · Privacy · Giving Back · Contact
   - © line
   - `support@oso-creations.com`

## `/features` — Features

Full walk-through of everything in `feature-list.md`, but visual. Group into the same categories:

- Roster
- Court
- Schedule
- Stats
- Team branding
- Season lifecycle
- Import / Export (mention TryoutDay interop here)
- Privacy

Each section: heading + 2–3 sentences + one screenshot. Don't just dump the list — pick the best 4–5 items per section and show them.

## `/support` — Support & FAQ

- Contact: `support@oso-creations.com` — big and obvious
- FAQ section (use the FAQ block from `copy-bank.md`)
- Optional: a "known issues" or "changelog" section for the currently-shipping version
- No form. Just the mailto.

## `/giving-back` — The Nile Garden story

- Why the donation exists
- Where the money goes (uniforms, equipment for the rec team)
- Optional: a photo of the team (with parental consent)
- Total donated to date (updated periodically)

Keep it under 300 words. This is a trust signal, not a fundraising page.

## `/privacy` — Privacy Policy

**Do not rewrite.** Use the existing HTML at `marketing/privacy-policy.html` in the app repo. Either:
- Serve that file as-is, or
- Copy its content into a page that matches the site's styling — but preserve the wording exactly.

## Navigation

- Top nav (desktop): Features · Support · Giving Back · [App Store badge]
- Mobile: hamburger with the same items
- Persistent footer on every page

## Technical notes

- **Static site.** No backend needed. Use Astro, Eleventy, Next.js static export, or plain HTML — dealer's choice.
- **No analytics** (or if you must, use a privacy-respecting one like Plausible and disclose it in the site's own privacy notice).
- **No cookie banner needed** if there are no trackers.
- **Fast.** Target a Lighthouse performance score of 95+. The audience is on phones on the sideline.
- **App Store Smart App Banner** meta tag in `<head>` on every page so mobile Safari surfaces the install prompt.
- **Open Graph** tags with the app icon and a hero screenshot for shareability.
- **Favicon:** derived from the app icon.
