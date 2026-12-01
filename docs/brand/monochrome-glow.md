# Current application theme: Monochrome Glow

All three mobile apps use the same monochrome theme with static, diffuse color at the top and bottom edges. It replaces Ember as the implemented app theme. The admin website has its separate web styling.

| Element | Light mode | Dark mode |
| --- | --- | --- |
| Page base | White `#FFFFFF` | Black `#000000` |
| Primary and outlined action buttons | Black `#000000` | White `#FFFFFF` |
| Button text | White `#FFFFFF` | Black `#000000` |
| Card / input surface | White `#FFFFFF` | Charcoal `#141414` |
| Main text and icons | Black `#000000` | White `#FFFFFF` |
| Secondary text | `#575757` | `#B5B5B5` |
| Neutral selection | `#EDEDED` | `#242424` |
| Border | `#D5D5D5` | `#484848` |

The base is exactly black/white; the edge light intentionally tints limited areas. The glow paints behind the page and never overlays text, opaque buttons, photos or cards. Text links and inactive filters use monochrome styling; disabled controls remain visibly disabled. Semantic success/error colors are retained for status messages.

## Select a glow

In any app: **Settings → Edge glow → Burgundy / Blue / Red / Yellow**. Change **Theme** independently to Light, Dark or Follow device. Both preferences are stored locally and restored after restarting that app. The default glow is Burgundy with a subtle blue lower edge.

| Choice | Top glow | Bottom glow |
| --- | --- | --- |
| Burgundy | `#8B1E48` | `#3D45D6` |
| Blue | `#3459FF` | `#761C56` |
| Red | `#E12E4B` | `#7B1B43` |
| Yellow | `#E6B633` | `#8D4A00` |

The glow uses a bounded radial shader rather than an animated blur. It ignores taps and screen readers. The floating bottom menu, login, profiles, restaurant kitchen, driver workspace, menu, basket, review, payment and tracking pages share this surface. Existing text-only startup and safe-area spacing remain.

## Rendered Flutter examples

These previews render the actual Flutter widgets with fictional local fixtures. They are not photographs of a physical phone. No real orders, credentials or customer details appear.

| Glow | Light | Dark |
| --- | --- | --- |
| Burgundy | [Light preview](current/monochrome-burgundy-light.png) | [Dark preview](current/monochrome-burgundy-dark.png) |
| Blue | [Light preview](current/monochrome-blue-light.png) | [Dark preview](current/monochrome-blue-dark.png) |
| Red | [Light preview](current/monochrome-red-light.png) | [Dark preview](current/monochrome-red-dark.png) |
| Yellow | [Light preview](current/monochrome-yellow-light.png) | [Dark preview](current/monochrome-yellow-dark.png) |

Earlier Ember/Lagoon/Indigo/Coral/Cobalt/Saffron PNG boards and their offline chooser remain archived design studies. They are no longer a description of the implemented app theme.
