# Smart Secretariat server

The ministry's own server: Spring Boot and PostgreSQL. It replaces Firebase for
the pilot, on an internal network without internet. The Android app and the
React web app use the same API.

## Run it for development

Needs Java 21 and PostgreSQL 16 or later.

```sh
createuser smartsec --pwprompt && createdb smartsec --owner smartsec
SMARTSEC_DB_PASSWORD=... ./mvnw spring-boot:run -Dspring-boot.run.profiles=demo
```

The `demo` profile fills an empty database with a fictional ministry. Every
password is `demo1234`: `admin@demo.mr`, `ministre@`, `secretariat@`, `sg@`,
`secretariat.sg@`, `cabinet@`, `directeur@`, `directeur.arts@`, `protocole@`,
`discours@`, `accueil@`, `ecran@`.
Never use this profile in a ministry.

## Tests

```sh
createdb smartsec_test --owner smartsec    # user and password: smartsec
./mvnw test                                # or TEST_DB_URL, TEST_DB_USER, TEST_DB_PASSWORD
```

They talk to the running server over HTTP and WebSocket, on a real PostgreSQL.
Each test empties that database.

## The API

`openapi.json` is the contract; a test fails when the code and the file differ.
After a wanted change: `./mvnw test -Dtest=OpenApiTest -Dopenapi.write=true`.

- **Names** are those of `lib/data/models.dart`. Dates are ISO 8601 in UTC.
- **Browser:** `GET /api/auth/me` first (it sets the `XSRF-TOKEN` cookie, even
  with a 401), then `POST /api/auth/login`. The session is an HttpOnly cookie.
  Every write sends the `XSRF-TOKEN` value back in the `X-XSRF-TOKEN` header.
- **Android:** `POST /api/auth/device/enrol` once with the code, then
  `/api/auth/device/sign-in` with the PIN; or `/api/auth/token` with an e-mail.
  Then `Authorization: Bearer <token>`.
- **Live:** WebSocket on `/api/live`, same sign-in. Each message is
  `{"topic", "hostId"?, "id"?}`: read that list again. Topics: `appointments`,
  `visits`, `wall`, `notices`, `summons`, `presence`, `audiences`,
  `instructions`, `folders`, `meetings`, `calls`, `people`, `photoRequests`,
  `staffCategories`, `directorates`, `visitorCategories`, `organs`, `settings`,
  `accounts`, `devices`, `grants`, `speeches`, `reminders`, `preferences`. After `ready` (each connection) read everything again.
  Close code 4401: signed out.
- **Errors** are `application/problem+json` with a stable `code` to translate:
  `signed-out`, `not-authorized`, `csrf`, `wrong-credentials`, `wrong-pin`,
  `wrong-code`, `locked`, `invalid` (with `fields`), `not-found`, `wrong-state`,
  `stale` (read again, someone changed it), `conflict`, `email-in-use`,
  `weak-password`, `weak-pin`, `last-super-admin`, `person-needed`,
  `wrong-person`, `wrong-photo`, `photo-too-large`, `wrong-category`,
  `detail-needed`, `file-too-large`, `wrong-file`, `wrong-pdf`, `locked-pdf`,
  `wrong-sound`, `wrong-appointment`, `cannot-be-summoned`, `wrong-line`, `range-too-long`.
- **Edits** (`PUT`) send the `version` that was read.

## The MVP features

- **Urgent or normal:** `urgent` on appointments, visits, meetings, requests,
  speeches and notices; `priority` or `urgency` on instructions, folders, summons.
- **« Autre »:** a visitor category with `needsDetail` requires `categoryDetail`.
- **Directeur de Cabinet** (`cabinetDirector`): reads the Minister's calendar,
  meetings and requests, adds to the calendar, changes only what he added.
- **Missions, protocol, speeches:** permissions the super-admin gives to a named
  person for one office (`/api/grants`). They read `/api/calendar`, where
  everything that is not their work is only a busy time without a title.
- **Events:** an appointment whose `kind` is not `visit`; `visitorName` is its title.
- **Speeches:** `POST /api/files?kind=speech`, then `POST /api/speeches`. The
  highest `number` is the current version. With `speechWanted`, the writer and
  the secretary are told 30 minutes before the event if it is missing.
- **Voice instructions:** `POST /api/files?kind=voice`, then `voice` and
  `voiceSeconds` in `POST /api/instructions`; the title becomes optional.
- **« Faire venir »:** `GET /api/summons/targets` gives the buttons,
  `POST /api/summons/call` rings (without `personId`: the head's own secretary).
- **Reminders:** a `reminders` message `reminderMinutes` before each event, then
  `GET /api/reminders`.
- **Do Not Disturb:** `until` in `PUT /api/presence/offices/{office}`.
- **Sounds and boxes:** `/api/preferences`, and one layout per screen under
  `/api/preferences/layouts/{screen}` (per tablet, or per account in a browser).

## The Android app on this server

- On the sign-in page, « Adresse du serveur » takes the server's name or
  address (`10.0.0.5:8080`), checks that a Smart Secretariat server answers and
  remembers it. Empty: the online demo. A build can carry it instead:
  `--dart-define=SERVER=https://...`.
- Plain `http` is accepted only for private addresses, with a warning on the
  sign-in page: for tests. The pilot needs `https`. The app does not use
  certificates installed by hand on a tablet, so the ministry's certificate must
  come from a recognised authority or be built into the app.
- `lib/data/server/` holds the whole connection. Its tests run on a demo server:
  `SERVER_URL=http://localhost:8080 flutter test test/server` (use an empty
  database first; add `SHOTS=folder` for a picture of each page).
- **Undoing a tap:** `POST /api/folders/{id}/recall` (the SG takes back a visa
  the Minister's side has not used yet) and `/take-back` (a hand-back);
  `POST /api/appointments/{id}/done` marks an appointment as held.

## Security, in short

- Signed-in people are read from the database at each request: a role or a
  tablet taken away stops at once, live connections included.
- Two barriers: the kind of account for each address (`SecurityConfig`), then
  the office, the person and the state in each action (`User.must…`).
  The Minister's and the SG's offices cannot read each other.
- Passwords and PINs: Argon2id with a secret kept outside the database. Tokens
  and enrolment codes are stored as fingerprints only.
- 5 wrong tries: a pause that doubles. 15 wrong PINs: the tablet must be
  assigned again. 20 failures from one address in 10 minutes: a pause.
- The audit log is written by the server with each action; the database
  refuses to change or delete a line.
- The lobby's screen never receives visitors' names, only numbers.
- Pictures are decoded and redrawn, never stored as received. PDFs are written
  again without scripts, links, forms or attached files. Sounds are only checked
  by their first bytes.
- Speeches and voice notes are never kept in a browser's cache.

## Settings

| Variable | Meaning |
| --- | --- |
| `SMARTSEC_PEPPER` | Required. `openssl rand -base64 48`. Losing it makes every password and PIN unusable: keep a copy apart from the database backups. |
| `SMARTSEC_DB_URL`, `_DB_USER`, `_DB_PASSWORD` | PostgreSQL |
| `SMARTSEC_ADMIN_EMAIL`, `_ADMIN_PASSWORD` | First start only: creates the super-admin. Remove the password afterwards. |
| `SMARTSEC_PORT` | 8080 by default |
| `SMARTSEC_ALLOWED_ORIGINS` | Only if the web app is served from another address |
| `SMARTSEC_FORWARD_HEADERS` | `native`, only behind a reverse proxy |

## Left for when the ministry's machine is known

HTTPS certificate (required: browsers only allow the microphone and secure
cookies over HTTPS), installation as a service, backups and their restore test,
a separate PostgreSQL role that cannot alter the audit table, and moving the
Android app from Firebase to this API.
