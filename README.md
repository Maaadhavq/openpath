# OpenPath

A voice-first career and scheme guide for rural Tamil Nadu students in Classes 9 to 12. Team 5fire, VIT Chennai, for the Citi India Hackathon 2026 finale.

- **Phone:** an installable web app (PWA). The scheme rules, the 14 paths and the 4-week plan run on the phone and work in airplane mode.
- **Voice:** the phone records a 16 kHz WAV and sends it to `/api/talk`. Saaras v4 turns it into text and Sarvam-105B matches it to one of the picture options. The student confirms every answer by tapping the picture. The language model never decides who is eligible.
- **Teacher:** `/teacher` opens on a home page for teachers (what it does, real screenshots, privacy, Sign in). Behind the class code is the workspace for 10-B: Overview (who chose a path, who needs help, what's coming up, live activity), Students (search, filters, a detail drawer per student), Actions (one card per blocker with steps, a parent message and a print view) and **Ask OpenPath** (questions about the class, documents and schemes). The phone sends only the roll number, path, plan progress (overall and per week), the kind of next step and one blocker, plus a new student's first name; never community, income, gender, documents or answers.
- **Ask OpenPath:** common questions are answered by rules from the class data (no AI call). Other questions go to Sarvam-105B with roll numbers in place of names. It never decides eligibility; each student's phone does that.
- **New students:** on the lock screen, "New student" asks for a roll number (26 or above; 01 to 25 are the sample class), an optional first name (shown to the teacher) and 3 pictures as a PIN. Their progress queues offline and syncs when the network returns; a roll number not on the roster appears on the teacher page with that first name (or "New student"), marked (new).

**Live:** [student app](https://openpath.rrex.cc/) · [teacher dashboard](https://openpath.rrex.cc/teacher/).

**Panel prep:** `docs/DEEP_DIVE.md` explains the whole project and has 60 hard questions with answers, plus what to do when the demo breaks.

`CLAUDE.md` is the full build brief. `reference/openpath_prototype.html` is the Round 2 prototype the app was ported from.

[Wireframes](docs/wireframes/README.md) cover the student and teacher flows. The [native Flutter student app](student_flutter/README.md) uses the same offline rules and demo API. [Flutter and server account groundwork](docs/FLUTTER_FOUNDATION.md) describes the pilot identity model and reusable student journey fixtures.

## Run locally

```
python -m venv .venv
.venv\Scripts\activate                 # macOS/Linux: source .venv/bin/activate
pip install -r server/requirements.txt -r server/requirements-dev.txt
playwright install chromium
uvicorn server.main:app --reload --port 8000
```

Open http://localhost:8000 (the microphone works on localhost) and http://localhost:8000/teacher/ in a second tab.

Settings come from `.env` (git-ignored; see `.env.example`). With `FAKE_SARVAM=1`, voice answers return Kavya's canned answers and the app shows "(simulated voice)". For passcode-protected voice, enter `DEMO_PASSCODE` in Settings. Set `PUBLIC_VOICE=1` on a hosted demo to offer voice without a passcode. Public voice has a shared request limit and a daily cap on Sarvam calls. The teacher dashboard and class reset still require their own authorization.

The service worker serves the app cache-first. After changing anything in `app/`, bump `CACHE` in `app/sw.js`, or tick "Update on reload" in DevTools.

## Tests

```
pytest server/tests        # API: talk pipeline (Sarvam mocked), limits, sync schema, privacy, roster
pytest tests/e2e           # browser: 47 rule tests, port vs prototype, offline, voice (fake), sync, teacher
```

The e2e run saves phone (390×844) and laptop (1280×800) screenshots in `test-results/`.

## Voice clips

```
python scripts/gen_audio.py              # needs SARVAM_API_KEY and TTS_SPEAKER; about Rs 4 for all 52 clips
```

It writes `app/audio/*.mp3` and `app/audio/index.json`. Commit them and bump `CACHE`.

## Measuring on real Tamil speech

1. Put 16 kHz mono WAVs in `eval/samples/` (adults who agreed only; the folder is git-ignored). Convert phone recordings with `ffmpeg -i in.m4a -ac 1 -ar 16000 out.wav`.
2. List them in `eval/manifest.csv`: `file, speaker_id, condition (quiet|noisy), question_id, reference_text, expected_option_id`.
3. Run the server with the real key, then `python eval/run_eval.py --base-url http://localhost:8000 --passcode <code>`.

It writes `eval/results/<time>.json` and `.md` (a table for the slide) and copies the summary to `app/data/eval_results.json`, which the Checks tab shows.

## Deploy (Render, free plan)

`render.yaml` defines one web service: the app, `/teacher` and the API on one origin. Set `SARVAM_API_KEY`, `DEMO_PASSCODE` and `TTS_SPEAKER` in the Render dashboard; never in the repo. Pushing to GitHub does not deploy by itself: press "Manual Deploy" in the Render dashboard after each push. Before each deploy, bump `CACHE` in `app/sw.js`; afterwards, open `/api/health`, then open the app on the phone twice. Free servers sleep after 15 minutes: open `/teacher` early, and its polling keeps the server awake.
