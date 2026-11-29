# OpenPath: the full deep dive, for answering any question

Read this before the finale. Part A is what you need to *know*. Part B is the panel stress test: the hard questions, with answers you can say out loud. Part C is what to do when the demo breaks.

Everything here is checked against the code on 29 Nov 2026. Where a number is not measured yet, it says so. **Never claim more than this page claims.**

## Read this first: the two-minute version

**What it is:** a Tamil, voice-first phone app for rural students in Classes 9–12. It gives three career paths that fit what she already does, plus one she'd never have considered, a 4-week plan, and a check of 11 scholarships with the documents she's missing. It all works in airplane mode. Her class teacher gets a live workspace: who chose a path, who is stuck on what, and what to do this week.

**Five lines to land:**
1. **The AI never decides eligibility.** Tested rules on the phone do, and all 47 rule tests pass on every phone. The AI only turns her speech into one of the pictures, and she confirms by tapping.
2. **Caste, income and gender never leave her phone.** The server rejects them, and tests prove it.
3. **It works without a signal.** Everything except voice and sync runs in airplane mode, and updates reach the teacher seconds after the signal returns.
4. **No gender bias in paths:** 0 of 1,000 gender swaps changed a recommendation.
5. **The teacher gets a to-do list, not just a dashboard:** one card per blocker, with who, what to do, where, and a parent message.

**Say these honestly, and never more:**
- **Voice** is real Sarvam (Saaras v4 and Sarvam-105B), switched on 29 Nov, but **not tested on a phone before the demo**. If it fails: "Voice needs a signal; tapping always works." If the screen shows "(simulated voice)", say it's simulated.
- **No Tamil accuracy number has been measured.** Don't quote one.
- The class on the teacher page is **sample data**. Kavya's phone is the only live row, and there's no real student data.
- Two Tamil Nadu scheme rules (Pudhumai Penn, Tamil Pudhalvan) come from **news reports** and are being checked against the government orders.
- Sync has **no login** today. The pilot adds QR enrollment by the teacher.

**If something breaks:** tap the picture. Reset demo on the teacher page clears the phones too. The free server takes a minute to wake, so open `/teacher` early.

---

# Part A: know the project

## A1. The 60-second version

> Rural students in Tamil Nadu mostly know two careers: teacher and nurse. Scholarships exist, but students miss them because nobody tells them, the forms are in English, and a missing bank account or income certificate quietly blocks them.
>
> OpenPath is a phone app in Tamil. A student answers three questions by voice or by tapping pictures. She gets three career paths that fit what she already does, plus one she would never have considered, a 4-week plan, and a check of 11 scholarships with the documents she's missing. It works in airplane mode, and her caste, income and gender never leave her phone.
>
> Her class teacher gets a workspace: who chose a path, who is stuck and on what, and what to do about it this week. The AI only understands her speech. It never decides who is eligible: tested rules on the phone do.

## A2. The problem, and who it's for

- **Kavya** (the persona): 15, Class 10, government school in Ramanathapuram. She keeps her family shop's accounts. She knows of teacher and nurse. The family shares one phone, and the signal is patchy.
- **Ms Selvi**, her class teacher: 40 students, little time, no counselling training.
- **Success measure:** the share of students who move on to Class 11, ITI, college or an apprenticeship. Pilot target: **+5 percentage points, +8 for girls**, at about **₹5,000 per extra student**.
- **Riskiest assumption:** that teachers act on blockers every week. The pilot measures blockers cleared per week.

## A3. The demo flow (what the panel sees)

1. **Welcome page** (new today): "Your path, in your language", a family phone number box, New family. Tap **Open the demo family** (98765 43210).
2. **Family page:** Kavya, Anbu, and any students added on this phone. Tap **Kavya** and enter her picture PIN: **sun, leaf, star**. Anbu's is fish, moon, flower.
3. **Discover:** three questions (work at home, favourite subject, how she likes to work). She can **speak** (Saaras v4 transcribes; Sarvam-105B picks the matching picture; she confirms with a tap) or **tap a picture**. Kavya's answers: *accounts, science, help*.
4. **Details:** "Fill Kavya's sample details" (girl, Class 10, government school since Class 6, Tamil medium, MBC, ₹1–2.5 lakh, first graduate; has Aadhaar and community certificate; no bank account, no income certificate). These stay on the phone. A student added through the family page fills these while being added, so she skips this step.
5. **Skills, then Paths:** nursing, lab technician and accounts assistant, plus agriculture field assistant as the **wildcard**. She chooses **Lab technician**.
6. **Plan:** 4 weeks, **7 steps**, shown as dots (one per step, filled when done).
7. **Airplane mode on.** Support still works:
   - **Pudhumai Penn:** "Eligible later", missing a bank account linked to Aadhaar.
   - **PM YASASVI pre-matric:** "Likely eligible".
   - Open "Get ready to apply". Tick a plan step: the header says "1 update waiting".
8. **Airplane mode off:** "Synced". On the laptop, Kavya's row updates: Lab technician, 1/7, blocker *bank account*, with the raw event showing no caste or income.
9. **Checks:** 47/47 rule tests, 0 of 1,000 gender swaps changed, timing, 0 network calls in the student flow.

## A4. How it is built

```
Phone (installed web app, works offline)              Laptop
  engine.js: rules, paths, plan  (no server needed)     /teacher: polls /api/class every 3 s
  voice.js: records 16 kHz WAV ──► /api/talk
  sync.js: queue in localStorage ──► /api/sync
  sw.js: caches the whole app (op-v10)
            │                                             │
            ▼                                             ▼
  FastAPI on Render (one service, one origin, HTTPS, in-memory store)
     /api/talk ──► Sarvam: Saaras v4 (speech to text) ──► Sarvam-105B (pick the option)
     /api/ask  ──► rules first; Sarvam-105B only for free text, with roll numbers instead of names
```

| Part | What it does | Key facts |
|---|---|---|
| **Phone app** | A plain-JavaScript web app (no framework, no build step). Installs from Chrome. | The service worker precaches everything (app, data, icons, fonts): **335 KB**. Works in airplane mode after the first load. |
| **Path matching** (`recommend`) | Scores 14 paths against the skills in her 3 answers | Dot product of path tags and answer skills. At most one "usual" career (teacher, nurse, engineer), a penalty for repeating the same main skill, at least one non-degree path. The wildcard is never a usual career and uses a new main skill. **It never reads her profile.** |
| **Scheme rules** (`evaluate`) | 11 schemes, 26 rule checks | Each check returns yes, no, unknown, likely, "later if she stays on track" or "depends on the course". The status is one of: eligible now, likely, later, depends on course, needs an answer, not for you. Each rule has a source and a check date (22 Nov 2026). |
| **Plan** (`makePlan`) | 4 weeks of steps | DIKSHA lessons, the missing documents, a visit, a decision. Missed steps move to the next week. |
| **Voice** | Speak instead of tap | Records mono 16 kHz WAV, at most 20 s, ignoring under 0.8 s. The server accepts at most 1.5 MB / 25 s, 20 requests a minute per address. Timeouts: speech 10 s, AI 12 s, one retry on 429/503. If the AI fails or replies badly, a **keyword fallback** suggests an option at 0.6 confidence. The picture is highlighted only at 0.5 confidence or more, and **nothing is recorded without her tap**. Audio is processed in memory and never written to disk or logs. |
| **Sync** | Progress reaches the teacher | An offline queue on the phone. It sends at start, when the signal returns, when the app opens, every 15 s, and retries after 2, 4 and 8 s. Batches of at most 50. Each event has an id, so resends are stored once, and for each student the newest event wins. A phone clock more than 2 minutes ahead gets the server's time. 600 syncs a minute per address. |
| **Teacher workspace** | `/teacher` | A home page, then a class code. Tabs: **Overview** (four figures, this week's blockers with names, live feed, path mix, coming up), **Students** (search, filters, dots per week, detail drawer), **Actions** (one card per blocker: who, what to do, where, a parent message in Tamil and English, a print view), **Ask OpenPath**. |
| **Ask OpenPath** | Questions in Tamil or English | **Rules answer the common questions without AI:** who needs help, no path yet, inactive, visits, deadlines, path mix, summary, documents, schemes. Free text goes to Sarvam-105B with **roll numbers in place of names**, and the names are put back after. A "private" rule refuses to list or count students by caste, community, religion, income or gender. 30 questions a minute per address. |
| **Reset demo** | Back to the sample class | Works both ways (new today). The phone's reset also resets the server if the demo passcode is saved. The teacher's reset makes every phone clear its demo data within 15 s, or when the app is opened. A server restart is not a reset. |

**Server routes:** `GET /api/health` · `POST /api/talk` · `POST /api/family/login` · `POST /api/sync` · `GET /api/class` · `GET /api/student/{roll}` · `POST /api/ask` · `POST /api/reset`. The student app is served at `/`, and the teacher page at `/teacher`.

**Stack:** Python 3.12, FastAPI, uvicorn (one worker), Pydantic v2 (`extra="forbid"`), httpx. Tests: pytest, respx (Sarvam mocked) and Playwright (real Chromium). Hosting: Render free plan, Singapore. Repo: github.com/Maaadhavq/openpath (public).

## A5. Privacy: three tiers, enforced in code

| Tier | Data | Who sees it |
|---|---|---|
| **Never leaves the phone** | gender, community, family income, documents held, marks, her answers, voice (only transcribed, never stored), scheme eligibility | the student only |
| **Family sign-in only** | family phone (sent once to `/api/family/login`; stored as a keyed HMAC, never raw), opaque family id, signed token | the family account |
| **Shared with her class teacher** | roll number, first name (students added on the phone), path, plan progress overall and per week, kind of next step, one blocker, time of last update | her class teacher |
| **Aggregates only** (Horizon 3) | counts by path, blocker and status, never a group under 10 | headmaster, block, district |

How it's enforced:
- The server's sync model forbids any extra field: sending `community`, `income`, `gender` or `answers` gets a 422.
- `/api/talk` accepts only `audio` and `question_id`, and the AI never receives the profile.
- A test captures the logs during a voice call and checks that the transcript isn't in them.
- The browser tests inspect the phone's real sync requests for profile values; sync events carry only the opaque family id, never the phone number. The phone appears only in the family-login request.
- Each student's data on the phone sits under her own profile, behind her picture PIN. After 5 wrong tries the phone waits 30 seconds.

## A6. The 11 schemes

| Scheme | By | When | Benefit (short) | Source |
|---|---|---|---|---|
| Pudhumai Penn | Tamil Nadu | entry to higher study | ₹1,000 a month during a degree, diploma or ITI | news reports (being checked against the G.O.) |
| Tamil Pudhalvan | Tamil Nadu | entry | ₹1,000 a month during higher education | news report, Aug 2024 (being checked) |
| 7.5% seats for government school students | Tamil Nadu | entry | 7.5% of professional course seats, fee waiver | DOTE Tamil Nadu |
| First graduate tuition concession | Tamil Nadu | entry | up to ₹27,500 a year off engineering tuition | DOTE Tamil Nadu |
| Central Sector Scholarship (CSSS) | India | entry | ₹12,000 a year for 3 years of a degree | NSP FAQ |
| AICTE Pragati | AICTE | entry | up to ₹30,000 fees + ₹2,000 a month | AICTE guidelines |
| PM YASASVI pre-matric | India | Class 9–10 | ₹4,000 a year | PIB, Oct 2024 |
| PM YASASVI post-matric | India | Class 11+ | ₹5,000–20,000 a year | PIB, Oct 2024 |
| Pre-matric for SC students | India | Class 9–10 | a yearly scholarship | Ministry of Social Justice |
| Post-matric for SC students | India | Class 11+ | fees and an allowance | NSP |
| Post-matric for ST students | India | Class 11+ | fees and an allowance | NSP |

OpenPath **does not submit applications**. A teacher or e-Sevai operator applies on the official portal; OpenPath gets her ready (documents, checklist).

## A7. The 14 paths

| After Class 10 | After Class 12 |
|---|---|
| Solar technician (ITI Electrician, 2 yr) | Nurse (DGNM, 3 yr), usual |
| Two-wheeler mechanic (ITI MMV, 2 yr) | Lab technician (DMLT, 2 yr) |
| Mobile repair technician (ITI Electronics, 2 yr) | Accounts assistant (B.Com, 3 yr) |
| Garment designer (diploma, 3 yr) | Agriculture field assistant (diploma, 2 yr) |
| Civil engineering diploma (polytechnic, 3 yr) | Teacher (D.El.Ed, 2 yr), usual |
| Computer operator (ITI COPA, 1 yr) | Pharmacist (D.Pharm, 2 yr) |
| Graphic designer (certificate, 1 yr) | Engineer (B.E., 4 yr), usual |

Each path card has the route, a short story from someone like her, and a place to visit.

## A8. What is real, what is simulated, what is not done

**This is the table to know cold.**

| Thing | Status on 29 Nov | What to say |
|---|---|---|
| Rules, paths, plan, offline use, privacy, sync, teacher workspace, Ask's rule answers, family sign-in, reset | **Real and live**, covered by 134 automated tests | "Built and tested." |
| Voice on the live server | **Switched to real Sarvam on 29 Nov, 15:40** (`FAKE_SARVAM=0`, key on Render; `/api/health` shows `"fake": false`). **The first test from a phone is still to do** (card in section C3). | After a passing test: "Real Tamil voice: Saaras v4 and Sarvam-105B." If it fails and can't be fixed in time: switch back to simulated, and the app shows "(simulated voice)". |
| Ask's free-text answers through Sarvam-105B | Real since the same switch; **not yet tried** | Rule answers (most questions) need no AI. |
| Measured Tamil accuracy (character error rate, answer accuracy, latency) | **Not measured.** No recordings yet, so the Checks tab says "Not measured yet". | Don't quote accuracy. "The evaluation harness is built; we record 40 adult samples and run it." If you ran it, quote the date and say "adult speakers". |
| Fixed Tamil audio clips (questions read aloud by Bulbul) | **Not generated** (needs the key and a chosen voice) | "Generated once with Bulbul for about ₹4 and shipped with the app." Only say "done" if they are. |
| Pudhumai Penn and Tamil Pudhalvan conditions | From news reports | "Being checked against the government orders by Joshnavi." |
| Real phone, airplane mode, sync | Run on Madhav's phone during the build | Rehearse it on Monday's phone. |

## A9. Numbers cheat sheet

| Number | Meaning |
|---|---|
| 47 / 47 | rule tests passing, run on every phone each time the app opens |
| 0 of 1,000 | random students whose paths changed when only their gender was flipped |
| 11 schemes, 26 checks, 14 paths, 3 questions | the content |
| ~20 ms | to check 10,000 random students × 11 schemes (Chromium on a laptop; a phone is slower but still well under a second) |
| 0 | network calls during a full student flow |
| 335 KB | the whole app kept on the phone, fonts included |
| 7 | steps in Kavya's lab technician plan |
| 25 | students in the sample class 10-B; new students use roll 26 and up |
| 3 s | teacher page refresh; 15 s phone sync and reset check |
| 13 / 80 ms | sync p50 / p95 with 40 phones at classroom pace (laptop, one worker) |
| 2,960 syncs, 0 errors | worst-case burst, about 160 a second |
| 97 + 37 = 134 | automated tests (server + browser), all passing |
| ₹0.49 / min | Saaras v4 speech to text |
| ₹10 / ₹25 per million tokens | Sarvam-105B input / output |
| ₹2 per 1,000 characters | Bulbul v4 Flash voice |

**Cost per voice conversation** (3 answers of about 10 s): speech about ₹0.25 plus AI about ₹0.03–0.05, so **about ₹0.3 at list price; we say "under ₹1"** until measured. Ask free text costs about ₹0.03 a question; rule answers cost nothing. Eligibility checks are free and unlimited, because they run on the phone.

## A10. The design (if asked why it looks the way it does)

The colours are Kanchipuram silk, named the way weavers name them: peacock blue (mayil) as the main colour, crimson (arakku) for "needs help", mango (mambazham) for "not yet", leaf green (ilai) for "yes". The dots come from the pulli kolam, and a dot only appears where it means something: one per plan step, the live student, the PIN. The fonts, Anek Tamil and Mukta Malar, are by Indian type designers and drawn for Tamil first. They're stored in the app, so it looks the same offline. Every text colour meets the WCAG AA contrast standard in light and dark, and a test checks it. Full detail: `docs/DESIGN.md`.

## A11. Limits we name ourselves (and the pilot fix)

| Limit | Pilot fix |
|---|---|
| Anyone with the link can post progress for any roll number (no login for sync, by design for the demo) | The teacher enrolls each phone with a QR code that ties a roll to that phone |
| Two phones choosing the same new roll overwrite each other; a typo makes a stray row | Same QR enrollment; the teacher can merge or remove rows |
| The family phone number isn't verified (no SMS offline) | OTP when online, or teacher-issued family codes |
| The picture PIN is a soft lock (216 combinations, slowed after 5 tries) | Fine against siblings; real accounts in the pilot |
| The class list lives in memory; a restart re-seeds it | Postgres |
| The free server sleeps after 15 idle minutes (about a minute to wake) | A paid instance; on Monday, open `/teacher` early |
| Without a separate TEACHER_CODE, the demo passcode also opens the teacher page | Set TEACHER_CODE for real classes (it's set on Render) |
| Voice tested with adult voices only | Test with teenagers in the pilot |

## A12. Roadmap in one breath

- **Horizon 1, built:** this finale build.
- **Horizon 2, pilot** in 10 Ramanathapuram schools, Jan–Jun 2027:
  - a teacher ↔ student loop
  - document camps (IPPB bank days, e-Sevai certificate drives)
  - Tamil parent voice notes with consent
  - Postgres and teacher sign-in by UDISE code
  - a headmaster weekly report
  - DIKSHA links and alumni stories
  - outcome tracking
- **Horizon 3, state scale:**
  - district dashboards (aggregates only, never under 10)
  - a signed rules pack maintained with the department
  - self-hosted AI4Bharat models
  - DigiLocker document checks with consent
  - NAPS apprenticeships and ITI seats
  - a Flutter app for 1 GB phones

## A13. How each output is decided (with Kavya's real numbers)

Everything here runs on the phone, from fixed data and rules in the app (`questions.json`, `paths.json`, `engine.js`). **No AI is involved in any of these outputs.** The numbers come from running the real engine on Kavya's profile (29 Nov).

**1. Skills: added up from her three answers.** Each answer option carries skill points, set by the team in `questions.json`.

| Her answer | Skill points |
|---|---|
| Home: Writing the accounts | numbers +2, people +1 |
| School: Science | science +2 |
| How she works: Helping people | care +2, people +1 |
| **Kavya's skills** | **numbers 2, people 2, science 2, care 2** |

**2. Paths: a score, then three fairness rules.** Each of the 14 paths has skill weights (`paths.json`). A path's score is the sum of (path weight × her skill points).

| Path | Weights | Score |
|---|---|---|
| Nurse (usual career) | care 3, science 2, people 1 | 3×2 + 2×2 + 1×2 = **12** |
| Lab technician | science 3, care 1, numbers 1 | **10** |
| Teacher (usual career) | people 3, care 2 | **10** |
| Accounts assistant | numbers 3, people 1, computers 1 | **8** |
| Pharmacist | science 3, care 1 | 8 |
| Engineer (usual career) | numbers 2, science 2, computers 1 | 8 |
| Agriculture field assistant | outdoors 3, science 2 | 4 |

Three rules then pick three paths, one at a time:
1. **At most one "usual" career** (nurse, teacher, engineer), so she sees new options. Nurse (12) is picked; Teacher scores 10 but is skipped.
2. **Variety:** a path whose main skill is already shown loses 2 points. Lab technician (science) is picked at 10. Then Accounts (numbers, 8) beats Pharmacist (science again: 8 − 2 = 6).
3. **At least one non-degree path** (ITI or diploma). This is already met: nurse and lab technician are diplomas.

**The wildcard** is the best-scoring path left that isn't a usual career and uses a main skill she hasn't been shown: Agriculture field assistant (outdoors, 4).

**Result:** Nurse, Lab technician and Accounts assistant, plus the wildcard Agriculture field assistant. **Gender is never read:** the same answers as a boy give exactly the same four paths.

**3. Scholarships: 26 checks from the official criteria, then one status.** Each check answers yes, no, don't know yet, likely, "later if she stays on track", or "depends on the course". The status is the first of these that applies:
1. A check fails, or the scheme's class window has passed → **Not for you**
2. A detail is unanswered or "not sure" → **Needs an answer**
3. It depends on the course she picks → **Depends on course**
4. It applies at a later stage, or she must stay on track → **Eligible later**
5. A check is only "likely" → **Likely eligible**
6. Everything passes now → **Eligible now**

Income is asked in bands, and the top of her band is compared with the limit, so ₹1–2.5 lakh counts as "up to ₹2.5 lakh".

Kavya (girl, Class 10, government school since Class 6, Tamil medium, MBC, ₹1–2.5 lakh, first graduate), with Lab technician chosen:

| Scheme | Why | Status |
|---|---|---|
| Pudhumai Penn | Girl ✓. Government school since Class 6, but only if she stays till Class 12. It pays during higher study. | **Eligible later** |
| PM YASASVI pre-matric | MBC gives "likely": BC/MBC must also be on the central OBC list, so she's asked to confirm. Income ✓, government school ✓, Class 9–10 now ✓. | **Likely eligible** |
| PM YASASVI post-matric | The same checks, but it starts in Class 11 | **Eligible later** |
| 7.5% quota, First graduate, CSSS, AICTE Pragati | These need engineering or medicine, engineering, a degree, or an AICTE technical course; DMLT is none of these | **Not for you** (with no path chosen: **Depends on course**) |
| Tamil Pudhalvan | For boys | **Not for you** |
| SC and ST scholarships | Community | **Not for you** |

Gender does change schemes, because the government's own criteria use it. As a boy, Pudhumai Penn and Pragati become Not for you, and Tamil Pudhalvan becomes Eligible later. Paths never change.

**Missing documents:** each scheme lists its documents. For the schemes she can get (now, likely or later), the documents she doesn't have are collected and ordered bank → income → community → Aadhaar. For Kavya: **bank account, then income certificate.**

**4. The 4-week plan: a fixed recipe** built from the chosen path and her missing documents.
- **Week 1:** a DIKSHA lesson about the work, and two more stories.
- **Week 2:** the path's subject for 20 minutes a day, and the first two missing documents.
- **Week 3:** any further documents, and the path's visit.
- **Week 4:** the decision. For a Class 10 student on a path after Class 12, it's the Class 11 group. For a path after Class 10, it's the list of ITIs or polytechnics. Otherwise it's the colleges.

Kavya with Lab technician gets **7 steps**:
1. a DIKSHA lesson
2. two more stories
3. science practice
4. a bank account
5. an income certificate
6. a visit to a government hospital lab
7. deciding on the Biology group in Class 11

A missed step moves to the next week.

**5. What the teacher sees:** worked out on the server from the shared fields only.
- **Blocker:** the first missing document (Kavya: bank account), or "no path yet".
- **Status** (first match):
  - no path → Not started
  - all steps done → Plan done
  - no update for 7+ days → No update
  - a document blocker → Needs help
  - otherwise → On track
- **Actions:** students grouped by blocker, with fixed guidance (where to go, what to bring) and a parent message.
- **Ask OpenPath:** keyword rules compute answers from the same fields. Only free text goes to Sarvam-105B, with roll numbers instead of names, and never about eligibility.

**6. Voice: the only AI output a student sees.** The AI gets the question, its options (labels and keywords) and her transcript, with six worked examples. It must reply with one option and a confidence. The server accepts the reply only if it names one of that question's options. The picture lights up at confidence 0.5 or more, and she taps to confirm. If the reply is unusable, a keyword match is used instead, but only when exactly one option's keyword appears.

**One line for the panel:** "Every result is a rule you can read: skill points from her answers, a scored match with three fairness rules for paths, the government's criteria for schemes, and a fixed recipe for the plan. The AI only turns her voice into a picture she confirms."

---

# Part B: the stress test, with answers

Short answers first; add detail only if they lean in. **Bold** = the line to land.

## B1. Product and impact

1. **"Who exactly is this for?"** Students in Classes 9–12 in rural Tamil Nadu government schools, especially girls, and their class teachers. **The first decision point is after Class 10:** Class 11 group, ITI or polytechnic.
2. **"Why would a 15-year-old use this?"** It starts from what she already does (shop accounts, repairing things, looking after siblings), takes three taps or three sentences in Tamil, and shows money she can get. No typing, no English, no signal needed.
3. **"Isn't career guidance a counsellor's job?"** There's usually no counsellor. **OpenPath puts the structure in the phone and gives the teacher a five-minute weekly to-do list.** It's support for teachers, not a replacement.
4. **"How do you know students will act on the plan?"** We don't yet; that's what the pilot measures. The plan is deliberately small (seven steps over four weeks), missed steps roll over instead of failing, and the teacher sees who stalled.
5. **"How will you measure impact?"** Transition rate after Class 10, by school, compared with matched schools. +5 points overall and +8 for girls is the target. Inputs we see weekly: paths chosen, steps done, blockers cleared, students inactive 7+ days.
6. **"What's the riskiest assumption?"** **That teachers act on blockers each week.** We measure blockers cleared per week per class from day one.
7. **"Why the wildcard path?"** Because "teacher or nurse" is the default when you've never seen anything else. The wildcard is never a usual career and draws on a different skill: Kavya gets *agriculture field assistant*.
8. **"What does 'later' mean on Pudhumai Penn?"** She meets it at the point of joining higher study, if she stays on track (she's in Class 10 now). The missing bank account is the blocker to fix now.
9. **"Do you submit scholarship applications?"** **No.** A teacher or e-Sevai operator submits on the official portal. We get her ready: which documents, where to get them, a checklist.
10. **"What happens after the 4 weeks?"** Re-route: a new plan from where she is. The pilot adds the decision steps through to results in May.
11. **"What about parents?"** Actions has a ready parent message in Tamil and English to copy into WhatsApp. The pilot adds Tamil voice notes, with consent, because parents decide on the Class 11 group and ITI.
12. **"Why Classes 9–12 and not college?"** The leak happens at Class 10: students drop out or drift into the default. College has more support.

## B2. AI and voice

13. **"What does the AI actually do?"** Two things. **It turns her spoken answer into one of the pictures, and she confirms by tapping.** And it answers teachers' free-text questions from shared class data, with roll numbers instead of names. It never decides eligibility and never sees her profile.
14. **"If the AI is wrong, does she miss a scholarship?"** **No.** Eligibility comes only from tested rules on the phone. A wrong voice match is just a highlighted picture she doesn't tap.
15. **"Which models, and why Sarvam?"** Saaras v4 for speech to text, Sarvam-105B to pick the option, Bulbul v4 Flash for the fixed Tamil audio. They're Indian-language models with good Tamil, through one API, so we had real Tamil voice in a weekend. The pipeline can move to self-hosted AI4Bharat models so the state owns it.
16. **"Is the voice in your demo real?"** **Yes, whenever your words appear on screen without "(simulated voice)":** that's Saaras v4 transcribing and Sarvam-105B picking the picture, live. If a call fails, the app says so and she taps. If you switched back to simulated mode, the app shows "(simulated voice)"; say so plainly. Never call the voice "measured": we haven't run the accuracy evaluation.
17. **"How accurate is the Tamil?"** Only quote measured numbers (character error rate and answer accuracy from `eval/run_eval.py`, with the date and "adult speakers"). If not measured: **"We've built the harness; we haven't measured on real recordings yet, so I won't quote a number."**
18. **"What if she mixes Tamil and English, or speaks a dialect?"** Saaras is built for Indian-language speech and has a `codemix` mode we planned to compare with `transcribe`. The server can also send key terms (கணக்கு, ITI, DMLT) to help. It's a switch, `STT_KEYTERMS`, off until we've measured it. The AI is told that students mix Tamil and English with informal spelling. If the model is unsure, nothing is highlighted and she taps.
19. **"What if the AI replies with garbage or goes down?"** The reply must be valid JSON with one of that question's option ids; anything else is rejected. Then a keyword match on the transcript is the fallback. If speech-to-text fails, the app says so and she taps. **Tapping always works.**
20. **"Hallucination in Ask OpenPath?"** Most questions are answered by rules from class data, with no AI. For free text, the AI gets only the shared class data (roll numbers, no names) and reference notes. It's instructed to:
- use nothing else
- name the source when it mentions a scheme
- say "I don't know" when the notes don't cover the question
- never judge eligibility

The "private" rule refuses group lists by caste, income or gender before the AI is ever called.
21. **"Do you store voice recordings?"** **No.** Audio is transcribed in memory and discarded. We never log audio or transcripts, and a test proves the transcript isn't in the logs.
22. **"Why not on-device speech?"** Good Tamil speech-to-text on a ₹8,000 phone isn't practical yet. Voice is the only feature that needs the signal; everything else is offline. Self-hosted or on-device models are Horizon 3.
23. **"Latency?"** The design budget is about 3–4 s (speech about 1.5 s plus AI about 2 s). Quote only the measured p50/p90 if you have them.

## B3. Privacy, security, ethics

24. **"What data do you collect?"** For the teacher: roll number, first name (if added on the phone), path, plan progress, kind of next step, one blocker, time of last update. **Caste, income, gender, documents, marks, answers and eligibility never leave the phone.** The raw family phone is sent only to the family sign-in endpoint; the server stores a keyed HMAC, never the number, and sync events carry only an opaque family id.
25. **"How do I know that's true and not just a slide?"** The server rejects any extra field with a 422; tests send community, income, gender and name and check the rejection. The browser tests inspect the phone's real sync requests. The Checks tab counts network calls (0) in the student flow. The code is public.
26. **"Can a teacher find out a student's caste?"** **No: it's never sent or stored,** and Ask refuses to list or count students by caste, community, religion, income or gender.
27. **"DPDP Act? Children's data needs parental consent."** We minimise: sensitive data stays on the device, and the server holds only the shared tier. For the pilot: verifiable parental consent at enrollment through the school, a privacy notice in Tamil, data in Indian regions, and deletion on request. We use no real student data today; the class is sample data.
28. **"Shared family phone: can a sibling see her data?"** Each student has her own picture-PIN profile, and wrong guesses are slowed (5 tries, then 30 s). It's a soft lock, good against siblings and not a bank vault. The pilot adds real accounts.
29. **"Can someone fake a student's progress?"** Ordinary demo rows still accept sync without a login, so anyone with the link could post for a roll number. The protected Ranjan family uses a signed family token. That is acceptable for a demo with sample data. **Pilot: the teacher enrolls each phone with a QR code.**
30. **"What about the family phone number? Isn't that personal data?"** It is sent only when the family signs in; the server stores a keyed HMAC, never the raw number, and sync events carry only the opaque family id. There is no SMS verification yet, so knowing the number is enough to open that family account; the picture PIN still protects each student's local profile.
31. **"Script injection, spam, abuse?"** Names with markup are rejected (422), and quotes are shown as text. There are rate limits on sync (600/min), voice (20/min), Ask (30/min) and wrong teacher codes (20/min). Memory is bounded.
32. **"Is the gender test meaningful?"** Path matching takes the profile only so the test can prove it's ignored. 1,000 random students with gender flipped: 0 changed. It runs on every phone at every launch.
33. **"Could the rules be biased?"** The rules are the government's criteria (community, income, school type), coded with sources. We don't add our own criteria. Paths never use the profile at all.

## B4. Rules and correctness

34. **"How do you know the scheme rules are right?"** Each rule has a source and a check date; 47 rule tests cover them; the two Tamil Nadu schemes encoded from news reports are being checked against the G.O.s. **A rule changes only with an official source, and its test and date change together.**
35. **"Rules change every year. Who maintains this?"** Pilot: a versioned rules pack maintained with the department. Horizon 3: signed and pushed to phones.
36. **"What if a student enters wrong details?"** The result is only as good as what she enters, so we say "likely" and "needs an answer" instead of guessing. The teacher or e-Sevai operator checks documents when applying.
37. **"Why on the phone and not the server?"** Privacy (caste and income never leave), offline use, and cost (unlimited checks for free). It's also fast: 10,000 students × 11 schemes in about 20 ms.
38. **"What's 'Depends on course'?"** Some schemes depend on the course she joins (for example, the first graduate concession is for engineering through counselling). It's shown as conditional, not yes or no.

## B5. Technology and scale

39. **"Why a web app, not native?"** It installs from Chrome, works offline, updates without a store, and runs on any Android with Chrome. It's 335 KB. **Flutter for the pilot** for very low-end phones and shared use.
40. **"How does offline actually work?"** A service worker caches the whole app on first load. Rules and plans run in JavaScript on the phone, and progress goes into a local queue that sends when the signal returns. We tested airplane mode, a signal dropping six times, and a week offline (120 updates).
41. **"What if two updates arrive out of order or twice?"** Each event has a unique id, so duplicates are ignored. For each student the newest timestamp wins. Wrong phone clocks are handled.
42. **"How many students can it handle?"** Measured on one worker: 40 phones at classroom pace with p95 80 ms; a burst of 2,960 syncs at about 160 a second with 0 errors. The free demo server is small; **a pilot uses a paid instance and Postgres.**
43. **"Why in-memory and no database?"** A deliberate demo choice: one origin, no database to run. **The pilot moves to Postgres**; the store is one module, so the change is contained.
44. **"What happens if the server restarts during the demo?"** The sample class re-seeds automatically; phones keep their data and resend. The server waking from sleep takes about a minute, so open `/teacher` early.
45. **"How did you test?"** 134 automated tests: 97 server tests (voice pipeline with Sarvam mocked, limits, sync rules, privacy, Ask) and 37 browser tests in real Chromium. These cover offline use, sync, the teacher page, contrast in both themes, fonts offline, family sign-in and reset. Plus a load test and a stress test, documented in `docs/STRESS_TEST.md`.
46. **"Accessibility?"** Tamil first with English under it, voice or pictures (low literacy), 44 px touch targets, WCAG AA contrast in light and dark (tested), and it works offline.

## B6. Cost and sustainability

47. **"What does it cost per student?"** Voice is about ₹0.3 per conversation at list price ("under ₹1" until measured). Ask is about ₹0.03 per free-text question. Eligibility checks are ₹0. Hosting is a few thousand rupees a month for a pilot. **The cost is dominated by people (teachers, camps), not tech.**
48. **"Who pays at scale?"** The state education department (Samagra Shiksha) or CSR. The ₹5,000 per extra student is the full programme cost, including teacher time and document camps, not just the app.
49. **"Why would the government adopt this?"** It uses their schemes, their DIKSHA content and their e-Sevai network. It gives district dashboards (aggregates only), and it can be self-hosted so the state owns the pipeline.
50. **"What's your moat?"** The offline rules engine with sourced, tested Tamil Nadu scheme rules; the privacy design; and the teacher action loop. The value is in the rules pack and the school relationships, not the code.

## B7. Team and process

51. **"Who built what?"**
    - **Madhav:** architecture, server, AI, deployment.
    - **Rohit:** the PWA, voice UI, sync and teacher page; drives the demo.
    - **Nischay:** Tamil speech, recordings, audio, evaluation.
    - **Joshnavi:** scheme rules and sources.
    - **Jeevika:** product, user flow, deck, copy and the privacy review.
52. **"What changed since Round 2?"** Round 2 was one offline HTML page with browser speech and a simulated teacher row. Now:
    - an installable offline app
    - a real Sarvam voice pipeline
    - a live server with offline sync
    - a full teacher workspace with Ask OpenPath
    - new students and family sign-in
    - a redesign
    - 134 tests

    The 47 rule tests still give the same results as the prototype, and a test proves the port matches.
53. **"What would you do with three more months?"** Do the pilot in 10 schools: QR enrollment, Postgres, the teacher ↔ student loop, document camps, parent voice notes, and outcome tracking after the results.

## B8. Gotchas (stay calm, be honest)

54. **"Your dashboard shows 22 of 25. Is that real data?"** **No, it's a sample class.** Kavya's phone is the live row. We use no real student data.
55. **"The voice says 'simulated'. So it doesn't work?"** Only if you switched back to simulated mode: "We kept voice simulated to protect the live demo. The real Sarvam pipeline is built and tested in code, and tapping is the core path anyway." Then show tapping. If real voice failed live: "It needs a good signal here; tapping always works."
56. **"Can't the student just lie to get 'eligible'?"** She can, the same as on any paper form. Eligibility is confirmed with documents when applying through official channels. We help her get ready; we don't grant anything.
57. **"Isn't a picture PIN insecure?"** It's a soft lock for a shared family phone, and we say so. It stops casual snooping by siblings, and guessing is slowed.
58. **"Why not ChatGPT?"** We need Indian-language speech and a provider that fits Indian data rules. More importantly, the AI is deliberately small in this system: speech understanding and teacher Q&A only.
59. **"What if the teacher misuses the dashboard?"** The teacher only gets the shared tier (path, progress, one blocker). Nothing sensitive is there to misuse, and Ask refuses group lists by protected traits.
60. **"Prove it works offline, right now."** Airplane mode on, reload, go through Support. It works. That's the demo.

---

# Part C: when the demo breaks

## C1. Fast recoveries

| Problem | Do this |
|---|---|
| Teacher page "Could not reach the server" | The free server is waking: wait about a minute. Open `/teacher` 15 minutes before presenting. |
| Voice fails or is slow | "Voice needs a signal; tapping always works." Tap the picture. |
| Voice errors on every try | Switch back to simulated: Render dashboard → openpath → Environment → set `FAKE_SARVAM` to `1` → **Save and deploy** (about a minute). Or ask Claude to switch back. |
| Phone shows an old look or old behaviour | Reload the app twice (the version is in Settings: should be op-v10). |
| Kavya's row didn't update | Check the phone says "Synced". Is the teacher page the front tab? (Background tabs refresh once a minute.) |
| Need a clean start | Reset demo on the teacher page (clears the phones too), or on the phone with the demo passcode saved. |
| Phone stuck on a family | Settings → Reset demo, or "Switch family" on the family page. |
| Everything is down | Run locally: `uvicorn server.main:app --port 8000` and use a tunnel, or show the screenshots and the tests. |

## C2. Before Monday (checklist)

- [x] **Real voice switched on** (29 Nov, 15:40): the key is on Render and `FAKE_SARVAM=0`.
- [ ] **Run the real voice test** (C3). If it fails and can't be fixed in time, set `FAKE_SARVAM` back to 1. The app labels the result honestly either way.
- [ ] **At minimum, a 30-second voice check** before recording the video and again before presenting: as Kavya, speak one answer. Words in quotes with no "(simulated voice)" means it works. An error means switch back (C1).
- [ ] If voice is real: record and run the eval (40 samples, adults) so you can quote a number, or decide not to quote one.
- [ ] Optional: choose `TTS_SPEAKER` and run `scripts/gen_audio.py` (about ₹4) so the questions are read aloud.
- [ ] Full run on the demo phone: install, demo family, Kavya, airplane mode, sync, Checks.
- [ ] The demo passcode is saved in the phone's Settings; the class code is ready on the laptop.
- [ ] Open `/teacher` 15 minutes early; mirror the phone with scrcpy.
- [ ] Everyone reads A8 (real vs simulated) and B8 (gotchas).

## C3. Real voice test card

**Before you start**
- Open the teacher page on the laptop first. It wakes the free server; the first call after a sleep can take a minute.
- On the phone:
  - reload the app
  - check that the **demo passcode is saved in Settings** (otherwise voice says "Enter the demo passcode in Settings")
  - allow the microphone when Chrome asks
- A quiet room for round 1. Speak normally for 2–5 seconds, then tap **Stop**.
- Cost: about ₹0.1 per answer, so the whole card costs about ₹1 of the ₹100 credit.

**Round 1: the demo lines (all three must pass).** Open the demo family, then Kavya (sun, leaf, star).

| Question on screen | Say | The picture that should light up |
|---|---|---|
| What work do you often do at home or at the shop? | நான் எங்க கடையில கணக்கு எழுதுவேன் | Writing the accounts (கணக்கு எழுதுவது) |
| What do you like at school? | எனக்கு அறிவியல் ரொம்ப பிடிக்கும் | Science (அறிவியல்) |
| How do you like to work? | மத்தவங்களுக்கு உதவி செய்யப் பிடிக்கும் | Helping people (மக்களுக்கு உதவுவது) |

**A pass looks like this:**
- your words appear in quotes, **with no "(simulated voice)"**
- the right picture lights up
- the app asks you to confirm
- you tap the picture to confirm

**Round 2: understanding, not just keywords (nice to have).** On the Skills screen, tap **Answer again** to start the questions over.

| Question | Say | Expect |
|---|---|---|
| Home or shop | எங்க தோட்டத்துல வேலை செய்வேன் | Field and garden work |
| School | எனக்கு கணக்கு பாடம் தான் பிடிக்கும் | Maths: the same word கணக்கு as round 1, but this question means the subject |
| How you work | I like making things with my hands | With my hands (English works too) |
| Any question | தெரியல | Nothing lights up, and the app says "I didn't catch that. Tap the closest picture." |

**Ask OpenPath on the laptop:**
- "Who needs help this week?" comes back instantly from the rules, with no AI.
- "How should I talk to parents about ITI?" should come back as a written answer from Sarvam-105B.

**What the server log shows** (Render logs, no audio or words ever logged):

| Log line | Meaning |
|---|---|
| `talk ok … source=llm` with `stt_ms`, `llm_ms`, `total_ms` | Working; the timings are your latency numbers |
| `talk ok … source=keywords llm_error=…` | Speech worked, but the AI's reply was unusable or timed out; the keyword match saved it |
| `talk stt_failed … status=401` or `403` | The key was rejected: check `SARVAM_API_KEY` on Render (no spaces), and the credit |
| `talk stt_failed … status=400` or `422` | Sarvam rejected the request format: a code fix |
| `talk stt_failed … kind=timeout` | Sarvam was slow: try again; if it repeats, switch back |
| `ask source=llm` | Ask's AI answered |

**Decision:** if round 1 passes 3 of 3, keep real voice for Monday. If it fails and can't be fixed in time, switch back to simulated (`FAKE_SARVAM=1`) and say "Voice needs a signal; tapping always works."
