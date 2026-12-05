# Project branding

Use **waweigg** in lowercase text throughout the customer, restaurant and delivery apps and the admin website. Do not display the earlier blue/orange logo or a brand symbol. Functional icons, restaurant food photos and account controls remain part of the interface.

The customer header uses theme-aware text. The shared startup screen animates only the name and respects reduced motion. Android's native startup has no logo; the iOS launch screen displays the name as text. Light and dark mode retain their monochrome surfaces, contrasting buttons and configurable edge glow.

Android and iOS require raster launcher icons. These contain only the white **waweigg** name on black, generated from `apps/mobile/assets/branding/wordmark.svg` into `wordmark.png`. All three app editions share this text-only asset and keep their existing display names and application IDs.

To regenerate the source PNG, use `node scripts/render-brand-wordmark.cjs` with `@resvg/resvg-js` available, or pass the module's path as the first argument and a font file as the second. The committed PNG is ready to use without a rendering dependency. Then run `dart run flutter_launcher_icons` in `apps/mobile` to refresh the Android/iOS assets. CI and local setup already run that icon-generation step.

The earlier interactive chat mockup and color reference boards are historical previews, not live app builds. Their visual state is not automatically synchronized with project edits.
