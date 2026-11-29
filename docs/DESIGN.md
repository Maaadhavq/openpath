# OpenPath design: Pulli

How OpenPath looks, and why. Read this before changing any colour, font or icon.

**The idea:** the look comes from Tamil Nadu's own visual world, not from an app template.
- **Colour** comes from Kanchipuram silk, using the weavers' own names for the colours. A Kanchipuram sari pairs a body colour with a contrasting border, so each screen uses one body colour (peacock blue) and at most one contrast colour.
- **Structure** comes from the pulli kolam: a grid of dots that a line loops around. In OpenPath, dots appear only where they carry information.
- **Type** pairs Geist for Latin text with Tamil families by Ek Type.

**Why it matters:** interfaces made with AI tools tend to look alike because they keep the defaults (Inter, Tailwind's indigo, the same components), and models reproduce the average of what they were trained on. The usual cure is to name a specific palette, type and structure from the product's own world. The sources are at the end.

## Colour

Every token is defined in the `:root` block of `app/app.css` and `teacher/teacher.css`, with a dark set under `prefers-color-scheme: dark`. The two files carry the same tokens.

| Token | Tamil name | Light | Dark | Use |
|---|---|---|---|---|
| `--mayil` | mayil kazhuthu, peacock's neck | `#0e5e6f` | `#5fc2cf` | Primary: buttons, links, the chosen card, plan dots, the live dot |
| `--on-mayil` | | `#ffffff` | `#08262c` | Text on a mayil button |
| `--mayil-tint` | | `#d9ecef` | `#14373d` | The chosen card, the live row, hover |
| `--arakku` | arakku, lac crimson | `#9b2335` | `#f28b82` | Needs help, blockers, failed checks |
| `--arakku-tint` | | `#f7e3e5` | `#3c1d21` | The teacher's "How you can help" card |
| `--mambazham` | mambazham, gold | `#EFCD8B` | `#EFCD8B` | Small brand and tertiary accents only; never a large surface |
| `--on-mambazham` | | `#18212b` | `#18212b` | Text on a small gold accent |
| `--mambazham-ink` | | `#7f5300` | `#EFCD8B` | Text for needs an answer, wildcard, no update, new, and simulated voice |
| `--mambazham-tint` | | `#fbefd2` | `#3a2e12` | Teacher poll notice and the live row's flash when an update arrives |
| `--ilai` | ilai pacchai, leaf green | `#2f6b2f` | `#7bc47b` | Eligible now, likely eligible, good fit, have it, on track, plan done, checks passed |
| `--ilai-tint` | | `#e1efdf` | `#183019` | Reserved for a "done" surface |
| `--mai` | mai, pen ink | `#18212b` | `#e6eeee` | Text: the blue-black of a school ink pen |
| `--muted` | | `#4f5d63` | `#9fb3b7` | Secondary text, English lines under Tamil |
| `--no` | | `#5d6a6f` | `#92a2a6` | Not for you (not eligible) |
| `--sunnambu` | sunnambu, lime-wash | `#f3f5f4` | `#07090a` | Page background |
| `--maavu` | maavu, kolam rice flour | `#faf9f6` | `#0c1011` | Card, sheet and phone-header surfaces |
| `--tint` | | `#e8eff0` | `#151c1d` | Flat fills for cards, tiles, rows, and progress |
| `--line` | | `#c3cfd1` | `#2b383b` | Borders on controls and table cells |
| `--band` | | `#0a4f5e` | `#0b2024` | Retired: the phone header now uses `--maavu` |
| `--on-band`, `--band-muted`, `--band-alert`, `--band-btn` | | `#ffffff`, `#cfe6ea`, `#ffd27a`, `#0e5e6f` | `#e6eeee`, `#a9c9cf`, `#ffd27a`, `#16343a` | Retired with the band |

**Status words keep one colour each, everywhere** (the mapping is the prototype's; `STATUS` in `app/js/ui.js`):

| Colour | Words on screen |
|---|---|
| `--ilai` | Eligible now, Likely eligible, Good fit, Have it, On track, Plan done, Pass |
| `--mambazham-ink` | Needs an answer, Wildcard, No update, (new), Simulated voice; the likely, later, if and ask marks in rule traces |
| `--arakku` | Needs help, Missing (documents), Fail |
| `--no` | Not for you |
| `--mai`, no colour | Eligible later, Depends on course |
| `--mayil` | The live dot, the chosen card |

Colour never carries meaning alone: every status is also a word.

**Contrast:** every text colour meets WCAG AA (4.5:1) on each surface it is drawn on, in light and dark. Status words are plain text with no pill behind them, so each one is checked against the page, surfaces, tints, the chosen card and the teacher's live row (and its flash). `tests/e2e/test_design.py` measures 44 pairs per theme in the browser, from the page's own CSS variables, on the student app and the teacher page. On 28 Nov the lowest were 4.6:1 in light and 4.8:1 in dark, both "Not for you" on the live row's tint. The old grey measured 3.7:1 and was replaced. The plan dots are graphics and need 3:1; mayil gets at least 6:1.

## Type

| Role | Font | Weights | Designer |
|---|---|---|---|
| Latin headings, body and controls | **Geist** | 100–900 variable | Vercel |
| Tamil headings | **Anek Tamil** | 700 | Ek Type; Tamil by Aadarsh Rajan |
| Tamil body and controls | **Mukta Malar** | 400, 600 | Ek Type; Tamil by Aadarsh Rajan |
| JSON and codes | System monospace | 400 | |

- **Files:** `app/fonts/` contains the Latin variable WOFF2 and the Tamil subsets. Geist is distributed under the SIL Open Font License 1.1 beside its [license](../app/fonts/Geist-OFL.txt). The file is the [Google Fonts Latin WOFF2](https://fonts.gstatic.com/s/geist/v5/gyByhwUxId8gMEwcGFU.woff2), from the [Geist project](https://github.com/vercel/geist-font). [Anek](https://github.com/EkType/Anek) and [Mukta](https://github.com/EkType/Mukta) also use OFL 1.1.
- **Loading:** `app/theme.css` defines the shared families and script ranges. The service worker caches that stylesheet and the four font files for offline use.
- **Fallbacks:** Noto Sans Tamil, Nirmala UI and Latha, then the system sans.
- **Sizes:** body 15 px with line height 1.5. Student screen titles are 24 px. English translations appear below Tamil at 0.88 em.
- **Rules:** use normal tracking and keep labels in sentence case.

## Motion

`app/theme.css` defines 120 ms and 200 ms durations and expo, quint and circ ease-out curves. Use these for deliberate actions such as opening a dialog or showing confirmation. Preserve focus and geometry during data refreshes. Reduced-motion preferences turn both shared durations off.

## Dots (pulli)

A dot always stands for something. If it doesn't, it isn't drawn.

| Where | What a dot means |
|---|---|
| The student's plan (strip under the title) | One dot per plan step, grouped by week; filled when done |
| The teacher's Students table and student drawer | The same dots, from the `weeks` field the phone syncs |
| Picture PIN entry | One dot per picture tapped, three in all |
| The teacher's live marker | One mayil dot before "live" |
| Empty states: the teacher's feed, a student screen with nothing yet | The kolam drawing below |
| The app icon | The kolam drawing below |

**The kolam drawing:** eight dots on a 3×3 grid with the centre left empty, and one unbroken line that loops around the four middle dots and crosses itself at the centre, as a sikku kolam is drawn. It is an inline SVG (`KOLAM` in `app/js/ui.js` and `teacher/teacher.js`) on a 60-unit grid, drawn in `currentColor`. The icon (`scripts/gen_icons.py`) draws the same figure with slightly wider loops, so the dots stay clear of the line at home-screen size.

**Never:** dots as wallpaper, dividers, bullets, loading spinners or backgrounds.

## Surfaces and layout

These carry over from the prototype:
- flat fills on `--tint`; borders only on controls and table cells
- no gradients, no decorative shadows (the toast keeps its one), no layered opacity
- one primary action per screen; touch targets of at least 44 px
- check every screen at 390×844 and 1280×800, light and dark

The phone's header uses `--maavu` with `--mai` text and a `--tint` divider. The browser's theme colour matches the surface (`theme_color` in the manifest and the light and dark `theme-color` metas in `app/index.html`). The teacher page's theme colour follows `--maavu`. Both views follow the system appearance until a dark-mode switch is used. The choice stays in the browser. On desktop, the landing page asks Student or Teacher before opening the student shell; mobile and installed PWA go straight to the student app. Student navigation uses five labeled, equal-width destinations above the device safe area. The profile destination shows the active student's name and their device-local photo or initial. The current destination uses a rounded teal-tint pill. The Plan agenda uses blue-tint month blocks for upcoming events and preserves their date precision; gold stays a small brand accent.

## Don't

- Peacocks, paisleys, temple outlines, sari borders or kolam drawings as decoration.
- Saffron, tricolour or "Incredible India" clichés; cream and terracotta (another AI default).
- Inter, Tailwind indigo, purple gradients, glass effects, emoji as icons.
- Pills, badges, eyebrow lines above headlines, decorative numbering.
- New colours outside this table. If a new meaning needs a colour, add a row here first.

## Changing the look

| What | How |
|---|---|
| A token | Change it in both stylesheets (light and both dark blocks), then run `pytest tests/e2e/test_design.py` |
| The icon | `python scripts/gen_icons.py` |
| Anything the phone caches | Bump `CACHE` in `app/sw.js` (now `op-v22`) |

**For the deck and video:** peacock `#0e5e6f`, band `#0a4f5e`, crimson `#9b2335`, gold `#EFCD8B`, leaf `#2f6b2f`, ink `#18212b`, lime-wash `#f3f5f4`, rice flour `#ffffff`. Use Geist for Latin text, Anek Tamil Bold for Tamil headings and Mukta Malar for Tamil body text.

## Sources

- **Why AI-made interfaces look alike:**
  - [UX Collective: AI design isn't ugly, it's fluent](https://uxdesign.cc/ai-design-isnt-ugly-it-s-fluent-and-thats-the-problem-131b2f4eb78c)
  - [DEV: blame Tailwind's indigo-500](https://dev.to/alanwest/why-every-ai-built-website-looks-the-same-blame-tailwinds-indigo-500-3h2p)
  - [DEV: the colour data](https://dev.to/kenimo49/why-ai-generated-uis-are-all-the-same-color-and-the-data-to-prove-it-12oe)
  - [DEV: fixing the AI look](https://dev.to/alanwest/how-to-fix-the-ai-generated-look-in-your-frontend-1ahh)
  - [Creative Bloq](https://www.creativebloq.com/ai/everything-looks-the-same-now-what)
  - [Vandelay Design](https://www.vandelaydesign.com/?p=61673)
- **Kanchipuram colours:**
  - [RMKV: the colours of Kanchipuram](https://rmkv.com/blogs/posts/the-colours-of-kanchipuram)
  - [Project LooM: the colours](https://projectloom.shobanarayan.com/the-colours/)
- **Kolam:**
  - [IGNCA heritage record](https://ignca.gov.in/ICH/ich_detail/ich00008.pdf)
  - [Sahapedia: kolam in Tamil culture](https://www.sahapedia.org/significance-of-kolam-tamil-culture)
  - [arXiv 2603.02343: pulli kolam as a data representation](https://arxiv.org/pdf/2603.02343)
  - [World Brand Design: MaThi identity by Kirukal](https://worldbranddesign.com/?p=416567)
- **Type:**
  - [EkType/Anek](https://github.com/EkType/Anek)
  - [EkType/Mukta](https://github.com/EkType/Mukta)
  - [Google Design: The New Wave of Indian Type](https://www.design.google/library/new-wave-indian-type-design)
- **Systems for the same users:**
  - [Kolibri Design System](https://design-system.learningequality.org): offline education, fonts loaded from the device
  - [UX4G](https://ux4g.gov.in/foundations): India's readability baseline for citizen services; we keep its plain language but not its Noto and indigo look
