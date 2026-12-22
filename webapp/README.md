# Smart Secretariat · web app (React)

The web version of Smart Secretariat, in the « Ivoire & encre » design (day and
night, French and Arabic). Android stays on Flutter. This folder is separate
from the live web demo: nothing here is deployed yet.

## Run it

```sh
npm ci
npm run dev                     # the shared Firebase demo project
VITE_BACKEND=demo npm run dev   # fictional data in the page, no network
```

In demo mode the sign-in page offers one button per role.

| Command | What it does |
| --- | --- |
| `npm run build` | Production build in `dist/`, on Firebase |
| `npm run build:demo` | One file, `dist-demo/index.html`, that opens from disk |
| `npm run typecheck`, `npm run lint`, `npm test` | Checks |

## How it is built

- `src/data/` is the only part that knows where data lives. Screens use the
  `Api` interface (`api.ts`). `clientApi.ts` and `clientAdmin.ts` implement it
  over Firestore, or over memory for demos and tests. The ministry's server
  (`server/`, Spring Boot) will be a second implementation; no screen changes.
- `src/app/`: session, menu, live lists, look (automatic, device, day, night).
- `src/ui/`: the shared parts (buttons, fields, windows, menus).
- `src/features/`: one file or folder per page; `admin/` is the super-admin's.
- `src/styles/tokens.css` holds every colour and size. A test refuses a raw
  colour anywhere else and checks the contrast of each pair.
- Words come from the Flutter app's `lib/l10n/*.arb`, so both apps say the
  same thing. `src/i18n/web.ts` adds the few that only the web needs.

## Security

- Roles in the browser only decide what is shown. The server decides what is
  allowed: `firestore.rules` today, the Spring Boot API later.
- The page carries a strict Content-Security-Policy: no inline script, no
  third-party script, connections only to Firebase.
- Signing out closes every live list. PINs and passwords are never stored in a
  record nor written to the activity log.
- « Mot de passe oublié ? » answers the same whether or not the account exists.
- `frame-ancestors`, HSTS and `nosniff` are HTTP headers: set them on the web
  server that will serve `dist/`.

## Not here yet

Point du jour, convocations, meetings, instructions, performance, calls, the
directors' own space, editing the directory, the protocol calendar and the
lobby screen. Until then they stay in the Flutter app, on the same data.
