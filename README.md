# OpenPath

OpenPath is a Tamil and English career and government scheme guide for students in Classes 9–12 in rural Tamil Nadu. Team 5fire at VIT Chennai built it for the Citi India Hackathon 2026.

[Open the student app](https://openpath.rrex.cc/) · [Open the teacher dashboard](https://openpath.rrex.cc/teacher/)

The demo runs on the team's Linux server and is published through a Cloudflare Tunnel.

- **Students** can install the web app, explore career paths, check scheme eligibility on their phone, and follow a four-week plan offline.
- **Voice** is optional and requires an internet connection. Sarvam suggests a picture answer from the recording, and the student confirms by tapping. Story cards fall back to the device's Tamil voice when no recorded clip is shipped. The live demo offers voice without a passcode and caps public requests. Private deployments require a demo passcode by default and can opt in with `PUBLIC_VOICE=1`.
- **Teachers** sign in with a class code to see students’ paths, plan progress, and blockers. Scheme eligibility answers stay on the student’s device.

## Run locally

With Python 3.10 or newer, run these commands from the repository root in PowerShell:

```powershell
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r server/requirements.txt -r server/requirements-dev.txt
Copy-Item .env.example .env
```

Set `DEMO_PASSCODE` in `.env` and use `FAKE_SARVAM=1` to try simulated voice. Enter the passcode in the student app’s Settings to unlock voice locally. Set a long random `FAMILY_SECRET` to sign family-account HMACs and tokens; without it the server falls back to the teacher/demo code for local development.

```powershell
uvicorn server.main:app --reload --port 8000
```

[Local student app](http://localhost:8000/) · [Local teacher dashboard](http://localhost:8000/teacher/)

## Tests

```powershell
playwright install chromium
pytest server/tests
pytest tests/e2e
```

[Flutter student app](student_flutter/README.md)
