# ReBite

Arabic-first Flutter app connected to the local Node/Express backend.

## Run locally

Start the backend (Node.js 24+):

```bash
cd backend
npm install
npm run setup
npm run seed  # Only while the API is stopped
npm start
```

In another terminal, from the project root:

```bash
flutter pub get
flutter run -d chrome --web-port 3000
```

Open http://localhost:3000. The backend allows this origin by default.
API documentation: http://localhost:4000/docs/.

Demo accounts: `customer@rebite.local`, `provider@rebite.local`,
`charity@rebite.local`, `admin@rebite.local`. Password: `RebiteLocal!2026`.

The default API address is `http://localhost:4000/api/v1` on web/iOS simulator,
and `http://10.0.2.2:4000/api/v1` on Android emulator. Override it with:

```bash
flutter run --dart-define=REBITE_API_URL=https://your-api.example/api/v1
```

A physical device needs a reachable LAN/HTTPS address; its localhost is the phone itself.
Android cleartext is enabled only in the debug manifest. Release deployments should use HTTPS.
If using another Flutter web port, add its exact origin to backend `.env` `CORS_ORIGIN` and restart the API.

## Connected flows

- Onboarding leads to real login by default.
- Customer/provider/charity registration uses server dropdown IDs. Organization uploads are submitted before registration and the first-step fields are preserved.
- Access and refresh tokens stay in memory. Requests refresh expired access tokens, and logout revokes the refresh token. Restarting/reloading the app requires signing in again; tokens are not written to preferences or browser storage.
- Customer/active-charity home loads offers, favorites, order history, account data and notifications. Favorites persist on the backend. Pickup reservations support free donations and cash purchases, with idempotent retry keys. Requested/accepted orders can be cancelled.
- Approved provider accounts have a dashboard with live counts, meal creation/editing, optional JPG/PNG photos, donation/cash pricing, quantity and expiry controls, pause/resume, and order transitions. Admins can review and approve pending accounts. Charity accounts continue to receive donations.
- Pull down to reload the customer home. Error screens support retry and returning to login.

Online payments, social login and recovery remain unavailable until backend providers are configured.
Delivery checkout, profile editing,
complaint management and notification read actions are not yet exposed in these screens.
Uploaded meal photos are displayed on the provider dashboard and customer home. Missing meal photos use a neutral placeholder. No invented discounts or restaurant distances are shown for API data.
The backend still uses demo catalogues and has the limitations documented in `backend/README.md`.

Use `--dart-define=REBITE_PREVIEW_HOME=true` only for the isolated mock UI preview.
The separate sample offers screen and recovery walkthrough remain unused by the normal app flow.

## Verification

```bash
flutter analyze
flutter test
flutter test --dart-define=REBITE_LIVE_API=true test/live_api_test.dart
```

The live test requires the seeded localhost API. It favorites a meal, creates and cancels a test order,
and restores the prior favorite state. Cancelled test orders remain in local order history.

## Architecture

Widgets handle rendering, form controllers and navigation. Feature view models handle asynchronous
commands, loading and error state. They depend on interfaces and typed models in `domain/`.
`data/` implementations own endpoint paths, request/response mapping and translate transport errors
to `AppFailure`. `ApiClient` is private to this infrastructure boundary; presentation does not import it.

`lib/app/composition_root.dart` constructs one shared client and its repositories per app instance.
`AppScope` provides only repository interfaces; `ReBiteApp(dependencies: ...)` supports injected test
implementations. There is no global API-client singleton. Registration upload sequencing and reuse of
uploaded file references on retry live in `RegistrationViewModel`.

Tests in `test/view_models_test.dart` verify behavior against fake repositories and enforce the import
boundary: feature presentation/domain may not import networking or concrete data implementations.

### Physical iPhone on local Wi-Fi

Set backend `.env` `HOST=0.0.0.0`, restart it, and connect the iPhone and Mac to the same Wi-Fi.
Use the Mac's LAN address (currently `192.168.1.7`) when launching; do not use localhost on the phone:

```bash
flutter run -d 00008150-000D1C422693401C --dart-define=REBITE_API_URL=http://192.168.1.7:4000/api/v1
```

Allow ReBite's Local Network permission on the iPhone. The address can change when joining another
network. Check `http://192.168.1.7:4000/health` in Safari on the phone to confirm network reachability.
Changing `REBITE_API_URL` requires relaunching the Flutter build with that define, not just hot reload.

### Provider dashboard

Sign in as `provider@rebite.local` with `RebiteLocal!2026`, then select **إضافة وجبة**.
Prices are entered in EGP; the repository converts them to integer minor units. New offers use pickup.
Total quantity includes already reserved portions and cannot be reduced below those commitments.
Paused meals disappear from discovery; existing orders remain actionable. Moderated offers cannot be
republished by their owner. Use a future expiry when renewing an expired meal.

`flutter test --dart-define=REBITE_LIVE_API=true test/live_provider_test.dart` exercises authenticated
photo upload, creation, editing, customer visibility, and pause/resume against the local API. It leaves
a paused test offer for inspection.

### Platform admin dashboard

Sign in as `admin@rebite.local` with `RebiteLocal!2026`. The dashboard adapts from bottom navigation
on phones to a side rail on wide screens. Overview figures come from the API; sales represent paid
order totals, not platform revenue.

Accounts support name/email/organization search, role/status filters, details, approval, rejection,
suspension and reinstatement. Rejection/suspension requires a reason. Admin accounts are protected.
Meals support search, status filters, hiding with a reason and restoring unexpired offers. Orders
have a searchable, read-only history. Complaints support reading their message history and changing
status. Actions require confirmation and reload the data after success.

Admin networking and JSON mapping live in `features/admin/data`, with typed domain contracts and an
`AdminViewModel`. Screens do not access the API client. Private registration-document review and
staff-role management are not included in this dashboard yet.
