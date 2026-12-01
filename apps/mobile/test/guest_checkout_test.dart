import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_delivery/api_client.dart';
import 'package:food_delivery/main.dart';
import 'package:food_delivery/storefront.dart';
import 'package:food_delivery/shopping_state.dart';

class RequoteApi extends GuestCheckoutApi {
  @override
  Future<dynamic> request(
    String path, {
    Map<String, dynamic>? body,
    bool captureToken = false,
  }) async {
    if (!path.endsWith('/quote')) {
      return super.request(path, body: body, captureToken: captureToken);
    }
    quotes++;
    final price = authenticated ? 19000 : 18000;
    return {
      'currency': 'INR',
      'items': [
        {'name': 'Biriyani', 'quantity': 1, 'lineMinor': price},
      ],
      'subtotalMinor': price,
      'deliveryMinor': 3000,
      'otherMinor': 0,
      'totalMinor': price + 3000,
    };
  }
}

class GuestCheckoutApi extends ApiClient {
  bool authenticated = false, rejectSignup = false;
  String role = 'CUSTOMER';
  int quotes = 0, orders = 0;
  final paths = <String>[];
  @override
  bool get signedIn => authenticated;
  @override
  Future<dynamic> request(
    String path, {
    Map<String, dynamic>? body,
    bool captureToken = false,
  }) async {
    paths.add(path);
    if (path == '/catalog/coverage') {
      return {
        'restaurants': [
          {
            'id': 'r',
            'name': 'Local Kitchen',
            'address': 'Sample pickup road, Malappuram',
            'latitude': 11.074,
            'longitude': 76.0745,
            'isOpen': true,
          },
        ],
        'hasMore': false,
      };
    }
    if (path.endsWith('/menu')) {
      return {
        'currency': 'INR',
        'categories': [
          {
            'id': 'm',
            'name': 'Mains',
            'items': [
              {
                'id': 'dish',
                'name': 'Biriyani',
                'description': 'Sample dish',
                'priceMinor': 18000,
                'currency': 'INR',
                'available': true,
              },
            ],
          },
        ],
      };
    }
    if (path == '/api/auth/sign-up/email' ||
        path == '/api/auth/sign-in/email') {
      if (rejectSignup) throw const ApiException('Please try again.', 400);
      authenticated = true;
      return {};
    }
    if (path == '/dashboard') {
      return {
        'user': {'id': 'guest-new', 'name': 'Customer', 'role': role},
      };
    }
    if (path == '/api/auth/sign-out') {
      authenticated = false;
      sessionEnded.value++;
      return {};
    }
    if (path.endsWith('/quote')) {
      if (!authenticated) {
        throw StateError('Guest checkout must authenticate before quoting');
      }
      quotes++;
      return {
        'currency': 'INR',
        'items': [
          {'name': 'Biriyani', 'quantity': 1, 'lineMinor': 18000},
        ],
        'subtotalMinor': 18000,
        'deliveryMinor': 3000,
        'otherMinor': 0,
        'totalMinor': 21000,
      };
    }
    if (path == '/orders') {
      if (!authenticated || role != 'CUSTOMER') {
        throw const ApiException('Sign in required', 401);
      }
      orders++;
      return {
        'id': 'local-order',
        'payment_state': 'UNPAID',
        'quote': {
          'items': [
            {'name': 'Biriyani', 'quantity': 1, 'lineMinor': 18000},
          ],
          'totalMinor': 21000,
        },
      };
    }
    throw StateError('Unexpected endpoint: $path');
  }
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label);
  if (target.evaluate().isEmpty) {
    await tester.dragUntilVisible(
      target,
      find.byType(ListView).last,
      const Offset(0, -200),
    );
  } else {
    await tester.ensureVisible(target);
  }
  await tester.pumpAndSettle();
  await tester.tap(target.hitTestable().last);
  await tester.pumpAndSettle();
}

Future<void> guestBasket(WidgetTester tester, GuestCheckoutApi api) async {
  await tester.pumpWidget(FoodDeliveryApp(api: api));
  await tester.pumpAndSettle();
  expect(find.text('Explore'), findsOneWidget);
  await tapLabel(tester, 'Select location');
  await tapLabel(tester, 'Use Malappuram demo location');
  await tapLabel(tester, 'View location');
  expect(
    find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Sample pickup road, Malappuram'),
    ),
    findsOneWidget,
  );
  expect(find.textContaining('Pickup coordinates:'), findsOneWidget);
  await tapLabel(tester, 'Close location');
  await tapLabel(tester, 'Local Kitchen');
  await tapLabel(tester, 'Add');
  await tester.pageBack();
  await tester.pumpAndSettle();
  await tapLabel(tester, 'Basket');
  await tapLabel(tester, 'Delivery address');
  await tapLabel(tester, 'Use Malappuram demo address');
  expect(api.authenticated, isFalse);
  expect(api.quotes, 0);
  expect(api.orders, 0);
}

Future<void> createAccount(WidgetTester tester) async {
  for (final field in {
    'Name': 'Guest Customer',
    'Email': 'guest@example.test',
    'Password': 'development-only-123',
    'Confirm password': 'development-only-123',
  }.entries) {
    await tester.enterText(
      find.widgetWithText(TextFormField, field.key),
      field.value,
    );
  }
  await tapLabel(tester, 'Create account');
}

void main() {
  testWidgets(
    'guest browses locations and menu, then signup resumes the same basket without placing an order',
    (tester) async {
      final api = GuestCheckoutApi();
      await guestBasket(tester, api);
      await tapLabel(tester, 'Continue to order');
      expect(find.text('Create your account'), findsOneWidget);
      await createAccount(tester);
      expect(find.text('Order review'), findsOneWidget);
      expect(find.text('INR 210.00'), findsOneWidget);
      expect(find.text('Demo home, Malappuram, Kerala'), findsOneWidget);
      expect(api.quotes, 1);
      expect(api.orders, 0);
      await tapLabel(tester, 'Place test order');
      expect(api.orders, 1);
      expect(find.text('Test order placed'), findsOneWidget);
    },
  );

  testWidgets('cancelled signup preserves guest basket and location', (
    tester,
  ) async {
    final api = GuestCheckoutApi();
    await guestBasket(tester, api);
    await tapLabel(tester, 'Continue to order');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Biriyani'), findsOneWidget);
    expect(find.text('Demo home, Malappuram, Kerala'), findsOneWidget);
    expect(api.quotes, 0);
    expect(api.orders, 0);
    await tapLabel(tester, 'Continue to order');
    expect(find.text('Create your account'), findsOneWidget);
  });

  testWidgets('existing customer can choose login and continue to review', (
    tester,
  ) async {
    final api = GuestCheckoutApi();
    await guestBasket(tester, api);
    await tapLabel(tester, 'Continue to order');
    await tapLabel(tester, 'Already have an account? Sign in');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'customer@example.test',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'development-only-123',
    );
    await tapLabel(tester, 'Sign in');
    expect(find.text('Order review'), findsOneWidget);
    expect(api.orders, 0);
  });

  testWidgets(
    'review fallback re-quotes after signup and requires a separate order confirmation',
    (tester) async {
      final api = RequoteApi();
      final cart = ShoppingState()
        ..add('r', 'Local Kitchen', {
          'id': 'dish',
          'name': 'Biriyani',
          'currency': 'INR',
          'priceMinor': 18000,
        })
        ..setDelivery({
          'street': 'Demo address',
          'phone': '0000000000',
          'latitude': 11.074,
          'longitude': 76.0745,
        });
      await tester.pumpWidget(
        MaterialApp(
          home: QuoteReview(api: api, shopping: cart),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('INR 210.00'), findsOneWidget);
      await tapLabel(tester, 'Create account to order');
      await createAccount(tester);
      expect(find.text('INR 220.00'), findsOneWidget);
      expect(api.quotes, 2);
      expect(api.orders, 0);
      expect(cart.authenticatingCheckout, isFalse);
    },
  );

  testWidgets(
    'normal customer sign-out still clears private address and basket',
    (tester) async {
      final api = GuestCheckoutApi();
      await guestBasket(tester, api);
      await tapLabel(tester, 'Continue to order');
      await createAccount(tester);
      final cart = tester
          .widget<QuoteReview>(find.byType(QuoteReview))
          .shopping;
      expect(cart.authenticatingCheckout, isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
    expect(find.text('Review basket'), findsOneWidget);
      await tapLabel(tester, 'Account');
      await tapLabel(tester, 'Sign out');
      expect(cart.delivery, isEmpty);
      expect(cart.lines, isEmpty);
    },
  );

  for (final failure in ['signup error', 'wrong role']) {
    testWidgets('$failure keeps guest draft and cannot place an order', (
      tester,
    ) async {
      final api = GuestCheckoutApi()
        ..rejectSignup = failure == 'signup error'
        ..role = failure == 'wrong role' ? 'RESTAURANT' : 'CUSTOMER';
      await guestBasket(tester, api);
      await tapLabel(tester, 'Continue to order');
      await createAccount(tester);
      expect(
        find.text(
          failure == 'signup error'
              ? 'Please try again.'
              : 'This account belongs to a different app. Sign in with a customer account in waweigg.',
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Biriyani'), findsOneWidget);
      expect(find.text('Demo home, Malappuram, Kerala'), findsOneWidget);
      expect(api.quotes, 0);
      expect(api.orders, 0);
    });
  }
}
