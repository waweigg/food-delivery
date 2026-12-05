# Customer browsing before signup

The customer app opens into discovery after the text startup. Signup is not a launch prerequisite.

The customer listing follows the supplied visual reference with the **waweigg** name in text, a compact delivery-location header, glowing light/dark surfaces and rounded food-photo cards. Availability and distance come from the restaurant service. Bookmark controls save a restaurant for this visit; View menu and View location are separate actions. Existing location coverage checks and checkout authentication still govern browsing and orders.

1. Choose a delivery location manually or use the existing optional location permission flow.
2. Browse the approved nearby catalog, search/filter listings, open menus and see prices without an account. **View location** opens the business's public address and available pickup coordinates.
3. Build a draft basket and enter a delivery address locally.
4. Tap **Continue to order**. New customers see the account creation form first. Existing customers choose **Already have an account? Sign in**.
5. After successful customer authentication, return to the same basket/address and fetch a fresh server quote for the order review.
6. Confirm **Place test order** separately. Authentication never places an order automatically. Payments and delivery settings remain the existing local test setup.

The catalog currently contains the approved food outlets and fictional Malappuram fixtures. Listings and location details come from the existing restaurant microservice's public catalog. Authentication and orders still use their separate services; no new hosted dependency is required.

## Cancellation, errors and account boundaries

- Closing signup or switching to login preserves the guest basket and delivery selection.
- Signup errors and a rejected restaurant/delivery/admin login cannot create an order. The guest draft remains available for retry.
- The local draft-retention flag applies only while checkout authentication is open. It never authorizes API access. Normal customer sign-out/session cleanup continues to clear private addresses and basket data.
- Already authenticated customers proceed directly to order review.
- A review screen reached without a session also requires customer authentication, then refreshes its quote and waits for an explicit order confirmation.
- Preview-only offline sample baskets remain previews; they cannot place orders.

The supplied presentation is a workflow reference. The user's requested sequence takes precedence: location and browsing come before required signup. Restaurant and delivery apps keep their dedicated login flows.

## Verification

`apps/mobile/test/guest_checkout_test.dart` covers guest location/menu browsing, public location details, signup-to-review-to-order, existing customer login, cancellation, failed signup, rejected roles, fresh quotes after authentication and normal sign-out cleanup. The accessibility suite also checks the guest review fallback button. Use the standard mobile `flutter analyze` and `flutter test` commands.
