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
`secretariat.sg@`, `directeur@`, `directeur.arts@`, `accueil@`, `ecran@`.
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
  `accounts`, `devices`. After `ready` (each connection) read everything again.
  Close code 4401: signed out.
- **Errors** are `application/problem+json` with a stable `code` to translate:
  `signed-out`, `not-authorized`, `csrf`, `wrong-credentials`, `wrong-pin`,
  `wrong-code`, `locked`, `invalid` (with `fields`), `not-found`, `wrong-state`,
  `stale` (read again, someone changed it), `conflict`, `email-in-use`,
  `weak-password`, `weak-pin`, `last-super-admin`, `person-needed`,
  `wrong-person`, `wrong-photo`, `photo-too-large`, `wrong-category`,
  `wrong-appointment`, `cannot-be-summoned`, `wrong-line`, `range-too-long`.
- **Edits** (`PUT`) send the `version` that was read.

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
- Pictures are decoded and redrawn, never stored as received.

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
