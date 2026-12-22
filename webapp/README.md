# Smart Secretariat · web app (React)

The web version of Smart Secretariat, in the « Ivoire & encre » design (day and
night, French and Arabic). Android stays on Flutter. This folder is separate
from the Flutter web app. Each push to `main` that touches it is tested, then
put online at https://smart-secretariat-react.web.app, on the same demo data
(`.github/workflows/deploy-webapp.yml`).

## Run it

```sh
npm ci
npm run dev                     # the shared Firebase demo project
VITE_BACKEND=demo npm run dev   # fictional data in the page, no network
VITE_BACKEND=server npm run dev # the ministry's server, on 127.0.0.1:8080 or SERVER_URL
```

In demo mode the sign-in page offers one button per role.

| Command | What it does |
| --- | --- |
| `npm run build` | Production build in `dist/`, on Firebase |
| `npm run build:server` | The same for the ministry's server, in `dist-server/`; no Firebase in it |
| `npm run build:demo` | One file, `dist-demo/index.html`, that opens from disk |
| `npm run typecheck`, `npm run lint`, `npm test` | Checks |

## How it is built

- `src/data/` is the only part that knows where data lives. Screens use the
  `Api` interface (`api.ts`). `clientApi.ts` and `clientAdmin.ts` implement it
  over Firestore, or over memory for demos and tests. `server/` implements it over
  the ministry's own server. The screens do not know which one they have.
- `src/app/`: session, menu, live lists, look (automatic, device, day, night).
- `src/ui/`: the shared parts (buttons, fields, windows, menus).
- `src/features/`: one file or folder per page; `admin/` is the super-admin's.
- `src/styles/tokens.css` holds every colour and size. A test refuses a raw
  colour anywhere else and checks the contrast of each pair.
- Words come from the Flutter app's `lib/l10n/*.arb`, so both apps say the
  same thing. `src/i18n/web.ts` adds the few that only the web needs.

## Security

- Roles in the browser only decide what is shown. The server decides what is
  allowed: `firestore.rules` for the demo, the API for the ministry.
- The page carries a strict Content-Security-Policy: no inline script, no
  third-party script, connections only to Firebase, or only to the address it
  came from when it is built for the ministry's server.
- Signing out closes every live list. PINs and passwords are never stored in a
  record nor written to the activity log.
- « Mot de passe oublié ? » answers the same whether or not the account exists.
- `frame-ancestors`, `nosniff` and the permissions are HTTP headers:
  `firebase.json` sets them online. The ministry's web server must send the
  same ones, and HSTS.

## On the ministry's server

`npm run build:server`, then one web server (nginx, Caddy…) gives both parts at
one address, over HTTPS: the files of `dist-server/`, with `index.html` for any
unknown path, and `/api/` passed on to the Spring Boot server, WebSocket
included (`/api/live`). Keep the `Host` header, and set
`SMARTSEC_FORWARD_HEADERS=native` on the server.

- The session is an HttpOnly cookie: no script sees it. Each write sends back
  the `XSRF-TOKEN`.
- `src/data/server/link.ts`: a list is read again when `/api/live` says it
  changed. Without network the last value stays on screen, and everything is
  read again on return.
- An edit sends the version it was opened on. If someone changed the record
  meanwhile, it is refused in words and nothing is lost.
- A sign-out made without network is told to the server at the next opening,
  before anything else.
- The super-admin gives a new tablet code, PIN or password from « Comptes et
  rôles ». Whoever got a password from them is asked to choose their own.

## Calls

`src/app/calls.tsx` holds the one call a page is in: ringing, answering, busy,
missed. The records two devices exchange go through the `Api`; the sound goes
straight from one to the other (WebRTC, `src/lib/callMedia.ts`). A microphone
needs HTTPS. Demo mode and the tests use a stand-in without sound, and the
person called « answers » after four seconds.

## Not here yet

- Changing a whole repeated series at once (cancelling it works).
- Moving an appointment by dragging it with a finger; its window does the same.
- Never tried on the real Firebase project: sign-in, writes, and the sound of a
  call between two devices.
- Only the demo is online. The build for the ministry's server was tried with a
  demo server on one machine, never on the ministry's network.

## The MVP features

- `src/app/entrusted.ts`: who may add events, read and send speeches (`useRights`),
  whom the head of office calls in, and the sound chosen for each alert.
- `src/features/alerts.tsx` rings by itself: the reminder before an event, a
  missing speech, a VIP at the door. The heads of office hear only what cannot wait.
- Speeches and voice notes are stored in Firestore documents (`files/`), so 900 KB
  at most in the demo. The ministry's server takes larger files.
- Demo accounts: `protocole@`, `discours@` and `cabinet@demo.mr`.
