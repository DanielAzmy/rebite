# ReBite local API

Working backend copy imported from `/Users/danielazmy/Downloads/rebite-backend`.
Requires **Node.js 24+** and npm. SQLite is built into Node; no separate database service is needed.

```bash
cd /Users/danielazmy/Documents/ChatGPT/Repite/backend
npm install
npm run setup
npm run seed
npm start
```

- API: http://localhost:4000/api/v1
- Interactive Swagger: http://localhost:4000/docs/
- OpenAPI JSON: http://localhost:4000/openapi.json
- Health: http://localhost:4000/health

`npm run dev` enables Node's file watcher. The server binds to `127.0.0.1` by default.
To stop a foreground server, press Ctrl+C. Codex starts the local server in a persistent terminal session.
If that session ends, run `npm start` again from this directory.

## Local accounts

Run `npm run seed` once. It preserves existing accounts and adds demo offers if no unexpired demo offers remain.
All four demo accounts use password `RebiteLocal!2026`:

| Role | Email |
| --- | --- |
| Admin | admin@rebite.local |
| Provider | provider@rebite.local |
| Customer | customer@rebite.local |
| Charity | charity@rebite.local |

These are development credentials; never seed them into a public deployment.

```bash
curl http://localhost:4000/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"customer@rebite.local","password":"RebiteLocal!2026"}'
```

Use the returned `access_token` with `Authorization: Bearer TOKEN`, or the Swagger Authorize button.
New providers/charities start pending review; an admin approves them through
`POST /api/v1/admin/accounts/{id}/decisions` with `{"action":"approve"}`.
Create an order with an `Idempotency-Key` header and e.g.
`{"offer_id":"ID","quantity":1,"fulfillment":"pickup","payment_method":"none"}`
for donations, or `payment_method: "cash"` for discounted offers.
The provider can accept, mark ready, then complete a pickup order.

## Storage and configuration

`npm run setup` creates `.env` with random signing secrets without overwriting an existing file.
SQLite state is in `data/rebite.sqlite`, including users, hashed refresh-token identifiers,
offers, inventory, orders, complaints, and review history. Uploads are in `uploads/`.
Both are ignored by Git. Back up the database and uploads together with the server stopped.
Mutating requests save the local repository in a SQLite transaction before the response ends.
This snapshot adapter is intended for one local process and small datasets; do not run multiple
servers or the seed command against the same database while serving requests.

`CORS_ORIGIN` accepts comma-separated web origins. Set it to the actual Flutter web origin.
An iOS simulator can use localhost; Android emulator uses `http://10.0.2.2:4000/api/v1`.
Physical devices require a LAN bind/address and corresponding platform cleartext/network configuration.
The Flutter app is connected; see the project root README for launch instructions and UI coverage.

## Verified scope and remaining work

Implemented locally: registration/login/profile, refresh rotation/logout, role and approval checks,
photo/document uploads with basic signature checks, authenticated meal image retrieval,
offers/favorites, inventory reservation and order transitions, cash/donation flows,
admin reviews/metrics/moderation, complaints, and notification listing/read updates.

External integrations return explicit 501 responses: social sign-in, password recovery,
online checkout, and payment webhooks. Online reservation is disabled to avoid unusable orders.
No email/SMS/push delivery is configured. Option catalogues are local demo values; legal URLs are null.
Private registration documents are not served publicly. Full document-to-registration ownership
validation, production upload scanning/retention, real catalogues/legal content, cursor pagination,
notification generation/delivery, and production database concurrency remain unfinished.
The original OpenAPI document is a draft: the local server URL is fixed, but it is not a promise
of complete schema parity (notably timestamps, pagination, registration documents and disabled integrations).
Do not treat this local backend as production-final.

## Checks

```bash
npm test
npm run openapi:check
npm audit
```

Tests cover the local offer/order lifecycle, pending-provider restrictions, protected fields,
inventory/idempotency, actor isolation, token rotation, validation, docs/health, and data survival
across a separate process restart. The OpenAPI check validates parsing and internal references only.
