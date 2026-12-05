# waweigg local demo

The brand spelling is **waweigg**. All apps use the name in text without a brand symbol, including the customer browsing header, animated startup, partner dashboards, admin website and Android/iOS launcher assets. Internal package IDs and Docker volumes are retained so existing installations and data remain intact.

**New partner laptop? Start with [the one-command Android setup guide](partner-setup.md).** It creates local configuration and accounts and uses the SDK/phone connected to that laptop.

## Open each role

Install the matching **customer**, **restaurant** or **delivery** app with `setup-partner.ps1 -App customer|restaurant|delivery` (choose one value). These are separate installed apps now; do not try restaurant/delivery logins in the customer app. See [app editions](app-editions.md).

- Customer: open the customer app without signing in → select Malappuram demo location → browse restaurants / View location / open a menu → Add → Basket → Delivery address → Use Malappuram demo address → Continue to order → create a customer account or choose Already have an account? Sign in → review the fresh quote → Place test order → Make test payment. See [guest checkout workflow](customer-guest-workflow.md). The example chicken dum biriyani costs ₹180 plus ₹30 delivery, total ₹210. All payments are simulated.
- Restaurant: restaurant app → sign in with the matching restaurant login → its own restaurant dashboard. Each sample restaurant has its own account: Malabar Biriyani House uses restaurant@waweigg.test, Coconut & Curry uses coconut@waweigg.test, and Chaya Corner uses chaya@waweigg.test. The dashboard shows that restaurant's live paid-order queue, with direct Manage menu and Restaurant profile actions. Open an order to accept it, prepare it and mark it ready.
- Delivery: delivery app → sign in with the delivery login → its delivery dashboard. Online status, Order offers and Active deliveries are available directly. The driver is approved but initially offline. Go online still requires explicit location consent and fresh GPS. Returning from Settings or reopening/backgrounding the app keeps availability offline until the driver chooses Go online again. Sign-out stops availability before ending the session. For emulator dispatch testing use a simulated location near latitude 11.074, longitude 76.0745. Keep the dashboard open; the existing freshness and foreground-only rules apply.
- Admin: open http://localhost:8088/admin-ui/ on the laptop. Sign in with the admin login. The web workspace has overview, restaurant and driver reviews, dispatch/manual offers, delivery resolution, searchable order history/cancellation, full refund requests, payment reconciliation and ledger export, plus user access controls. Refunds require a rejected/expired restaurant ticket or failed delivery. Settlement allocation and payouts remain disabled until the funds rules are set. Admin sessions are memory-only and sign-in is required after refresh. Backend role checks protect every admin API; a customer cannot gain admin access by opening this URL.

## Credentials and fixtures

The six local-only logins are stored in `.local/demo-credentials.json`, which is excluded from version control and never served by the admin website. It contains customer, delivery and admin accounts plus three separate restaurant accounts. The restaurant fields are `restaurant` (Malabar), `restaurantCoconut` and `restaurantChaya`. New laptops generate separate passwords; local operator password changes remain in this ignored file. Do not use these demo accounts for production.

Restaurant login and restored sessions open the assigned restaurant dashboard directly. It shows the owned restaurant name, approval/listing status, menu/profile actions and an automatically updating kitchen queue. Settings and sign-out stay available there. Pending or suspended profiles show their approval status and menu/profile actions without requesting kitchen orders; an unassigned account can register its restaurant. The demo assigns one shop to each login. An existing operator with multiple assigned outlets can switch between them inside the dashboard. Membership and order permissions remain checked by their respective microservices. Expired sessions close private menu, profile and order routes and return to sign-in.

`node scripts/seed-malappuram-demo.mjs` creates or reuses these fixtures. Its operator steps are limited to development containers and exact @waweigg.test accounts; they are audited and do not alter existing administrators. Re-running intentionally resets only these sample restaurants/menus and the demo driver's approval/offline state. It never resets an existing unknown account's password.

For an existing installation, `node scripts/seed-malappuram-demo.mjs --restaurant-accounts-only` separates the three restaurant logins without resetting menus, restaurant settings, orders or driver state. Partner setup automatically applies this upgrade once. It revokes the restaurant demo sessions, so sign in again. Ownership is reconciled in both the identity and restaurant microservices, and setup checks that each owner can access its own profile, menu and kitchen queue while the other two sample restaurants return 404.

The three fictional restaurants are Malabar Biriyani House (Demo), Coconut & Curry (Demo), and Chaya Corner (Demo). Each has three Kerala-inspired dishes. Names, prices, pickup points and all-day hours are test fixtures, not verified real businesses or merchant partnerships. The Malappuram delivery shortcut is debug-only and uses synthetic contact details. Production checkout, hosting and physical-device launch checks remain deferred.

## Layout

The customer flow uses 20 px page/card spacing, consistent section gaps, a compact home banner, wrapping restaurant actions, safe-area basket controls and responsive typography. The admin workspace uses a responsive sidebar, bounded content area, consistent table/cell spacing and a mobile-width layout. No external fonts, analytics or third-party assets are required.

Day 11: customer My test orders → paid order shows the delivery PIN and tracking timeline. Delivery dashboard → Active deliveries → Confirm pickup → Food collected → enter the customer's PIN → Complete delivery. Completed/failed jobs are excluded from active deliveries, and new offers have a separate section. Only share the PIN at handover. Admin web → Deliveries handles reported issues and documented exceptions. See day-11-delivery.md. Customer, delivery and admin logins remain valid; restaurant staff use the login assigned to the order's restaurant.

## Test on a physical phone

**Android on a partner's Windows laptop:** Use `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/setup-partner.ps1`. See [prerequisites and options](partner-setup.md).

**Original developer PC build workaround:** `scripts/build-pixel-apk.ps1 -PhysicalAndroid` uses the original checkout's sibling `work/flutter` folder and is not the partner setup command. It produces `apps/mobile/build/app/outputs/flutter-apk/waweigg-android-usb.apk` (add `-Online` if Gradle needs dependencies). For manual installation of that build with a phone connected and authorized:

```powershell
adb -d reverse tcp:8088 tcp:8088
adb -d install -r apps/mobile/build/app/outputs/flutter-apk/waweigg-android-usb.apk
```

Use the configured gateway port if it differs from 8088. Open waweigg on the phone and keep the USB connection and Docker stack running during backend tests. After reconnecting the cable, run the reverse command again if needed. For test orders, sign in to the local admin and open a staffed window in **Pilot** if checkout is paused. Recovery codes arrive in the local Mailpit inbox.

**iPhone:** Build and sign the Flutter app on a Mac with Xcode and an Apple Account or use an existing signed TestFlight setup. Set `--dart-define=API_BASE_URL=https://YOUR_PRIVATE_API_HOST` to a private HTTPS API the iPhone can reach. The Windows loopback address used by the Android USB build is specific to that setup. See [Apple's device testing guide](https://developer.apple.com/documentation/xcode/building-and-running-an-app) for signing and pairing steps.
