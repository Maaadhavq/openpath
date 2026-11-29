# Flutter and server account groundwork

The [native student app](../student_flutter/README.md) uses Material 3 with Android as the first build target and safe areas for iOS. The bottom bar includes Discover, Paths, Plan, Support, and the active student's profile. Tamil and English are separate modes, with Tamil selected by default. The teacher dashboard remains responsive web. Both student clients use the current demo API when configured.

The Flutter app now has a server-side family account for the protected **Ranjan** family (`1234567890`). `POST /api/family/login` takes the family phone; the server stores only a keyed HMAC, the family name and an opaque family id, and returns a signed token. Family-linked progress carries the opaque id and token, and `/api/reset` keeps those rows. The app caches the family record and student profiles locally, so the family still opens offline. Other demo families remain local.

## Current and intended identity

| Flow | Today | With server accounts |
|---|---|---|
| Student on a shared phone | Family number and picture PIN unlock local progress. Ranjan also signs in to a server family account; the server stores only an HMAC of its phone. Other demo families stay local and unverified. | A school-provisioned enrollment links a server account to an opaque student ID and a class membership. Store local progress under that ID. Keep a device-local lock so each student can continue offline after setup. |
| Joining a class | Roll and optional first name can create a row in the sample class via progress sync. | The school provisions or verifies enrollment. Keep roll numbers as display labels scoped to a class. Require explicit confirmation before attaching old device progress to an enrollment. |
| Teacher workspace | A shared code opens the seeded 10-B class. | Each teacher signs in as an individual. The server checks assigned school and class memberships when listing students, reading details, or answering class questions. |
| Persistence | The class store holds demo data in memory and reseeds on restart. | Persist accounts, memberships, shared progress, and sync acknowledgments. Leave the sensitive profile and eligibility inputs on the student's device. |

Store role and membership assignments on the server. Resolve the acting identity from the authenticated session for every request. Keep held documents, scheme eligibility, answers, picture PIN, and profile photo on the phone along with the rest of the private profile. The raw family phone is sent only to the family sign-in endpoint; the server stores a keyed HMAC, never the number, and sync events carry only the opaque family id. The shared progress projection contains the path, stage, plan progress, next task kind, and one blocker. The server adds roster identity and display name from the enrollment.

## Pilot API scope

Define a separate, versioned API for accounts before enrolling real students. The existing demo uses shared codes and accepts progress with a client-supplied roll number.

| Operation | Current demo route | Pilot access and behavior |
|---|---|---|
| Family sign-in | `POST /api/family/login` | Normalize the phone, compare its keyed HMAC with the family account, and return an opaque family id plus a signed token. Cache the token for offline use and refresh it on 401. The raw phone is never stored. |
| Sign in, restore session, sign out | Student lock and teacher code | An authenticated session returns the current account's profiles and memberships. An offline unlock restores local work. Switching profiles clears the previous profile from memory and binds uploads to the corresponding session. |
| Submit progress | `POST /api/sync` | Students submit their own enrollment's progress. Keep opaque event IDs and acknowledgments for offline retries. Pause queued uploads on session expiry or membership failure and resume only with a matching active enrollment. |
| Class roster, student detail, and teacher questions | `GET /api/class`, `GET /api/student/{roll}`, `POST /api/ask` | A teacher can access these only for assigned classes. Check that the student belongs to the authorized class on every detail request. Use only the shared view to answer class questions. |
| Voice and reset | `POST /api/talk`, `POST /api/reset` | Voice remains optional and online, with only audio and question ID in its body. Use a tap when offline. Keep reset scoped to sample data. |

Test cross-class access, student self-access, revoked sessions, retries after outages, and profile switching on a shared phone before a pilot. Use the current PWA's offline and sync tests as behavioral references.

## Porting the student engine

Bundle [questions.json](../app/data/questions.json) and [paths.json](../app/data/paths.json) for offline use. Port recommendation, eligibility, planning, and progress projection from [engine.js](../app/js/engine.js). The [versioned journey fixtures](../tests/fixtures/student_journeys.v1.json) contain synthetic inputs and expected outputs and run against the web engine through `pytest tests/e2e/test_port.py`. Use the same JSON file in Dart tests. Its `shared_progress` value is the engine projection, before the transport adds event metadata. The demo's wire format is validated by [server/schemas.py](../server/schemas.py).
