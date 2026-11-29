# OpenPath design: Pulli

How OpenPath looks, and why. Read this before changing any colour, font or icon. It replaces the old green and ochre tokens that CLAUDE.md §11 described.

**The idea:** the look comes from Tamil Nadu's own visual world, not from an app template.
- **Colour** comes from Kanchipuram silk, using the weavers' own names for the colours. A Kanchipuram sari pairs a body colour with a contrasting border, so each screen uses one body colour (peacock blue) and at most one contrast colour.
- **Structure** comes from the pulli kolam: a grid of dots that a line loops around. In OpenPath, dots appear only where they carry information.
- **Type** is by Indian designers, drawn for Tamil first.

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
| `--mambazham` | mambazham, mango | `#f2a900` | `#f5be3c` | Fills only (the sun and flower in the picture PIN), never text on a light surface |
| `--mambazham-ink` | | `#7f5300` | `#f5be3c` | Text: needs an answer, wildcard, no update, (new), simulated voice |
| `--mambazham-tint` | | `#fbefd2` | `#3a2e12` | Date banners on the plan, the teacher's poll notice, the live row's flash when an update arrives |
| `--ilai` | ilai pacchai, leaf green | `#2f6b2f` | `#7bc47b` | Eligible now, likely eligible, good fit, have it, on track, plan done, checks passed |
| `--ilai-tint` | | `#e1efdf` | `#183019` | Reserved for a "done" surface |
| `--mai` | mai, pen ink | `#18212b` | `#e6eeee` | Text: the blue-black of a school ink pen |
| `--muted` | | `#4f5d63` | `#9fb3b7` | Secondary text, English lines under Tamil |
| `--no` | | `#5d6a6f` | `#92a2a6` | Not for you (not eligible) |
| `--sunnambu` | sunnambu, lime-wash | `#f3f5f4` | `#0d1517` | Page background |
| `--maavu` | maavu, kolam rice flour | `#ffffff` | `#152125` | Surfaces: cards on the teacher page, sheets |
| `--tint` | | `#e8eff0` | `#1c2c30` | Flat fills: cards, tiles, rows, the dot strip |
| `--line` | | `#c3cfd1` | `#2c4045` | Borders on controls and table cells only |
| `--band` | | `#0a4f5e` | `#123b43` | The phone's header band, like a sari's contrast border |
| `--on-band`, `--band-muted`, `--band-alert`, `--band-btn` | | `#ffffff`, `#cfe6ea`, `#ffd27a`, `#0e5e6f` | `#e6eeee`, `#a9c9cf`, `#ffd27a`, `#1b4c56` | Text, the status line, offline or waiting, and buttons in the band |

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
| Headings, both scripts | **Anek Tamil** | 700 | Ek Type; Tamil by Aadarsh Rajan |
| Body and controls | **Mukta Malar** | 400, 600 | Ek Type; Tamil by Aadarsh Rajan, with Latin drawn to sit at the Tamil's weight |
| JSON and codes only | the system monospace | 400 | |

- **Files:** `app/fonts/`, woff2, one Tamil and one Latin subset per weight, 140 KB in all (budget 300 KB). Both families are under the SIL Open Font License 1.1 ([Anek](https://github.com/EkType/Anek), [Mukta](https://github.com/EkType/Mukta)).
- **Loading:** `@font-face` with `font-display: swap` and Google Fonts' `unicode-range`, so a page fetches only the scripts it shows. `app/sw.js` precaches all six files, so the app looks the same in airplane mode. No font CDN, ever (CLAUDE.md §2.5).
- **Fallbacks:** Noto Sans Tamil, Nirmala UI and Latha, then the system sans.
- **Sizes:** body 15 px with line height 1.5; phone screen titles 22 px; the teacher home headline 30 to 46 px. English lines under Tamil are 0.84 em in `--muted`.
- **Rules:** normal letter spacing, no italics, no all-caps labels.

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

The phone's header is a `--band` strip, and the browser's theme colour matches it (`theme_color` in the manifest, and the light and dark `theme-color` metas in `app/index.html`), so on Android the status bar and the header read as one border. The teacher page's theme colour is its white header (`--maavu`).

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
| The teacher home page screenshots | `python scripts/teacher_shots.py` (after any teacher-page change) |
| Anything the phone caches | Bump `CACHE` in `app/sw.js` (now `op-v10`) |

**For the deck and video:** peacock `#0e5e6f`, band `#0a4f5e`, crimson `#9b2335`, mango `#f2a900` (fills) with `#7f5300` (text), leaf `#2f6b2f`, ink `#18212b`, lime-wash `#f3f5f4`, rice flour `#ffffff`. Headings in Anek Tamil Bold, body in Mukta Malar.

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
