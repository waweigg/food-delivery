# Three installed apps, one platform

waweigg now builds three separate mobile applications from the shared Flutter source. This uses [Flutter product flavors](https://docs.flutter.dev/deployment/flavors) on Android and [shared Xcode schemes/configurations](https://docs.flutter.dev/deployment/flavors-ios) on iOS. These are audience variants, not a role selector within the app.

| Build flavor | Installed name | Required server role | Entry experience |
| --- | --- | --- | --- |
| `customer` | waweigg | CUSTOMER | Restaurant discovery; account and order login |
| `restaurant` | waweigg Restaurant | RESTAURANT | Restaurant login → assigned restaurant dashboard with live orders, menu and profile |
| `delivery` | waweigg Delivery | DRIVER | Delivery login → own dashboard with online status, order offers and active deliveries |

Admin remains a separate website at the local gateway's `/admin-ui/` path. Admin accounts do not open a mobile dashboard. Customer apps no longer expose restaurant registration or driver applications; partners require an onboarded account with the matching role, managed through the existing development seed/admin workflows.

Each flavor has its own installed package/bundle identity, native session storage and settings. The existing customer ID is preserved for development upgrades. Existing restaurant/delivery sessions in the old combined app will be rejected there after updating; sign in to the matching newly installed app instead. The apps can coexist on one phone and talk to the same backend.

| Flavor | Android development ID | iOS development bundle ID |
| --- | --- | --- |
| customer | `com.example.food_delivery` | `com.example.foodDelivery` |
| restaurant | `com.example.food_delivery.restaurant` | `com.example.foodDelivery.restaurant` |
| delivery | `com.example.food_delivery.delivery` | `com.example.foodDelivery.delivery` |

These are existing/derived development identifiers, not registered production store identifiers. Before publishing, replace them with owned identifiers and configure release signing, separate store listings and icons. iOS schemes are configured here; building, signing and device verification require a Mac/Xcode and remain unverified on Windows.

## Run a selected app

From the repository root on a Windows partner laptop:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\setup-partner.ps1 -App customer
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\setup-partner.ps1 -App restaurant
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\setup-partner.ps1 -App delivery
```

Run one command at a time. After an app is installed, stop that Flutter session with Ctrl+C before starting the next command. Previous apps remain installed. Use the same laptop's `.local/demo-credentials.json` and choose the matching account. See [partner setup](partner-setup.md) for prerequisites and USB debugging.

Manual Flutter development, from `apps/mobile` with a connected phone and USB forwarding already set up:

```powershell
flutter run --flavor customer --dart-define=API_BASE_URL=http://localhost:8088
flutter run --flavor restaurant --dart-define=API_BASE_URL=http://localhost:8088
flutter run --flavor delivery --dart-define=API_BASE_URL=http://localhost:8088
```

The pubspec default is `customer`. Explicitly select flavors when building APKs/app bundles. On a Mac, the same flavor names select the shared iOS schemes; use a reachable private HTTPS backend for physical iPhone testing.

The original Windows Gradle workaround also accepts `-App customer|restaurant|delivery`, as do `run-android.ps1` and `open-pixel-review.ps1`. It is specific to the original workstation; partner laptops should use `setup-partner.ps1`.

## Login and authorization

The app checks the role returned by `/dashboard` after authentication and when restoring a saved session. A mismatch signs out the session and displays a message instead of opening the other role's screen. Partner apps offer sign-in and password recovery; customer account creation stays in the customer app. This is a UX boundary. Backend authentication, restaurant memberships, driver approvals and endpoint permissions remain the actual security controls. Changing a build flavor or installing a different APK never grants a new server role.

No microservices, databases, payment environments or admin controls are duplicated. Pilot settings and development payments remain unchanged.

## Current theme and archived color references

The implemented mobile theme is now **Monochrome Glow**: white/black buttons on black/white backgrounds, with Burgundy, Blue, Red or Yellow edge accents chosen in Settings. See [current tokens and rendered Flutter previews](brand/monochrome-glow.md).

The following palette reference is an archive of the earlier color studies.

Open [the interactive light/dark color reference](brand/color-reference.html) locally in a browser. Download the file from GitHub first; GitHub's code view does not execute its preview. It works offline and can be printed to PDF. Choose customer, restaurant or delivery to compare the same palette across roles. These are design examples with sample content, not app screenshots or a connected order flow.

**Ember** was the earlier implemented theme; it has been replaced by Monochrome Glow. **Lagoon**, **Indigo**, **Coral**, **Cobalt** and **Saffron** are proposals only; selecting them in the reference does not change the mobile apps. The [PNG comparison boards](brand/previews/) show light/dark pairs for all six palettes across customer, restaurant and delivery. They are design reference artwork rather than running-app screenshots.

| Direction | Light primary / dark primary | Light background / dark background | Character |
| --- | --- | --- | --- |
| Ember (previous) | `#AA4D0E` / `#FFB68A` | `#FAF8F5` / `#171312` | Warm orange, cream and charcoal |
| Lagoon (proposal) | `#087568` / `#81DBC5` | `#F4FAF8` / `#101C19` | Deep teal, mint and forest |
| Indigo (proposal) | `#5145CD` / `#BDB4FF` | `#F7F7FC` / `#171522` | Rich indigo, lavender and ink |
| Coral (proposal) | `#AD3353` / `#FFA9C0` | `#FFF7F7` / `#211318` | Berry coral, blush and plum |
| Cobalt (proposal) | `#2459B8` / `#A4C8FF` | `#F5F8FF` / `#101924` | Royal blue, sky and midnight |
| Saffron (proposal) | `#875600` / `#F4CF7B` | `#FFFAF0` / `#1D180E` | Golden ochre, vanilla and espresso |

### Earlier Ember study tokens (historical)

| Token | Light | Dark |
| --- | --- | --- |
| Primary action | `#AA4D0E` | `#FFB68A` |
| Text on primary | `#FFFFFF` | `#40200C` |
| Page background | `#FAF8F5` | `#171312` |
| Card surface | `#FFFFFF` | `#241E1B` |
| Primary text | `#202B36` | `#F5EEE8` |
| Secondary text | `#5F6B77` | `#CFC0B4` |
| Soft accent | `#FFEBDD` | `#442C22` |
| Field outline | `#E1E5E8` | `#68574F` |

All apps share the palette; installed names and task-specific interfaces distinguish roles. Keep order-state colors consistent across apps, always with a text label. The reference checks primary-action text and body/secondary text contrast at 4.5:1 or higher. Low-emphasis outlines are decorative; use a clear focus indicator for controls. Layout checks remain necessary for final app screens.
