# waweigg - food delivery

Customer, restaurant and delivery experiences now have three separately installed Flutter Android/iOS apps with matching-account login. The admin workspace uses a browser. The backend runs as separate identity, restaurants, orders, payments and drivers services with PostgreSQL, Docker Compose and Kubernetes manifests.

## Partners: run on your Android phone

On a Windows laptop, install Git, Node.js 24+, Docker Desktop, Flutter SDK and Android Studio. Open Docker Desktop using Linux containers. Enable USB debugging on your Android phone, connect it with a data cable and accept its authorization prompt.

```powershell
git clone https://github.com/waweigg/food-delivery.git
cd food-delivery
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\setup-partner.ps1
```

The command defaults to the customer app. Add `-App restaurant` or `-App delivery` to install/run the other apps; all three can coexist on a phone. See [app editions and partner color references](docs/app-editions.md).

After cloning, the final command handles local configuration, service startup, first-run demo accounts, USB forwarding and launching the app. It preserves existing configuration and data on later runs. No original developer paths or Pixel emulator are required.

**Read [the partner setup guide](docs/partner-setup.md)** for installation steps, credentials, role walkthroughs, options and troubleshooting. The default admin URL is http://localhost:8088/admin-ui/. Local passwords are generated per laptop in `.local/demo-credentials.json`; they are not stored in GitHub.

To start only the backend, without a phone or Flutter:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\setup-partner.ps1 -BackendOnly
```

Customers can browse delivery locations, public business locations and menus without login, then sign up or log in when continuing to an order. Their draft basket is retained through checkout authentication. See [the customer guest workflow](docs/customer-guest-workflow.md).

## Local testing scope

The sample Malappuram restaurants, menu prices, addresses, payments and payouts are development fixtures. The customer app filters restaurants by delivery location. The app includes restaurant fulfillment, driver dispatch, pickup and PIN-confirmed completion; local settlement, verification, recovery and pilot controls are documented separately. Hosting, production payment/payout accounts, store publication and iOS device verification remain separate work. Setup does not enable a paused checkout or change pilot controls.

The current [Monochrome Glow theme](docs/brand/monochrome-glow.md) uses black/white buttons and backgrounds with Burgundy, Blue, Red or Yellow edge accents in Settings.

The latest customer and partner UI uses text branding, an animated text startup, food covers, light/dark settings and responsive spacing. Android/iOS native projects are already tracked; partner setup does not regenerate or overwrite them. Internal `com.example` IDs still need owned release identifiers before distribution.

## Development references

- [Local demo and role flows](docs/local-demo-guide.md)
- [Architecture](docs/architecture.md) and [Kubernetes manifests](deploy/k8s/README.md)
- [Progress and verification record](docs/progress.md)
- [Business decisions](docs/decisions.md) and [deployment](docs/deployment.md)
- [Authentication](docs/day-02-identity-and-access.md), [restaurant onboarding](docs/day-03-restaurant-onboarding.md) and [menu management](docs/day-04-menu-management.md)

Keep `.env`, `.local`, generated APKs and SDK folders out of version control. Use the complete Compose stack for the partner workflow; historical API-only setup notes are not a substitute for it.
