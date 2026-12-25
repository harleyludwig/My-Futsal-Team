# Assets Needed

The checklist to gather before starting the build. Items marked **(exists)** are already in the app repo — see `sources.md` for exact paths.

## Icons & logos

- [ ] App icon PNG — 1024×1024 master **(exists)**
- [ ] App icon PNG — 512×512, 256×256, 128×128 (site favicon set)
- [ ] Favicon `.ico` (16 + 32 + 48 stacked)
- [ ] Apple touch icon 180×180
- [ ] Open Graph image 1200×630 (icon + app name on brand background)
- [ ] Twitter card image 1200×675

## App Store badges

- [ ] "Download on the App Store" badge — Apple's official SVG
      Get from: https://developer.apple.com/app-store/marketing/guidelines/
      Follow Apple's clear-space rules; **do not** recolor or restyle.

## Screenshots (from the actual app)

Take these on an iPhone 15 Pro simulator (or the newest device you have) with the built-in sample-team dev option enabled so the screens look populated. Save at 2x resolution.

- [ ] Home tab with a populated schedule and stats
- [ ] Court tab with 5v5 in a formation (Diamond or Balanced)
- [ ] Court tab mid-drag (a player being moved) — for the animation still
- [ ] Roster tab with 12+ players including photos
- [ ] Schedule tab showing upcoming + past games
- [ ] Post-game entry sheet showing goals + goalie saves
- [ ] Settings → Team Information with team colors visible
- [ ] Settings → Import & Export section

Also grab an **iPad** set (iPad Pro 12.9") of the same 8 screens for the iPad marketing section.

## Motion / video

- [ ] 3–5 second silent loop (MP4 + WEBM) of the drag-and-drop court in action
- [ ] Optional: 20-second walkthrough with captions (no voiceover)

## Written content

Every doc in this kit — `app-overview.md`, `brand-guide.md`, `feature-list.md`, `copy-bank.md`, `site-map.md`. All the words needed to build the site are already here.

## Legal

- [ ] Privacy policy — use `marketing/privacy-policy.html` from the app repo as-is **(exists)**
- [ ] No terms-of-service needed for a static marketing site (the app itself is under Apple's EULA)

## Photography (optional but nice)

- [ ] A photo of a real futsal court or indoor gym (creative-commons or your own)
- [ ] A photo of the developer at a game, sideline coaching (goes on `/giving-back` if you want a face on the story)
- [ ] Nile Garden team photo (**with parental consent**) for `/giving-back`

**Do not** use stock imagery of a professional stadium, adult league, or outdoor stadium soccer — the vibe is school gym, not FIFA.

## Analytics & tooling (opinionated)

- [ ] Domain (something like `myfutsalteam.app`)
- [ ] Hosting — Netlify, Vercel, Cloudflare Pages, or GitHub Pages
- [ ] Optional analytics — Plausible or Fathom if you want traffic numbers *without* compromising the privacy stance. If you add one, disclose it on the site's own privacy notice.
- [ ] DNS + email forwarding for `support@oso-creations.com` (already active)

## Nice-to-haves (v2 of the site)

- [ ] Testimonial quotes from other coaches (collect over time)
- [ ] A short "changelog" page mirroring App Store release notes
- [ ] A press kit ZIP (icon + screenshots + description in one download) for bloggers
