import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_delivery/main.dart';
import 'package:food_delivery/api_client.dart';
import 'package:food_delivery/app_edition.dart';

const restaurantFixture = <String, dynamic>{
  'id': 'test-restaurant',
  'name': 'Test restaurant',
  'address': 'Sample pickup address',
  'latitude': 11.074,
  'longitude': 76.0745,
  'timezone': 'Asia/Kolkata',
  'hours': <dynamic>[],
  'status': 'APPROVED',
  'active': true,
  'temporaryClosedUntil': null,
  'version': 1,
};

class FakeApi extends ApiClient {
  FakeApi(this.role);
  final String role;
  bool expired = false;
  bool loggedOut = false;
  @override
  Future<dynamic> request(
    String path, {
    Map<String, dynamic>? body,
    bool captureToken = false,
  }) async {
    if (path == '/dashboard') {
      if (expired) throw const ApiException('Session expired', 401);
      return {
        'user': {'id': 'u1', 'name': 'Tester', 'role': role},
        'restaurants': [],
        'driver': {'id': 'd1', 'approved': true},
      };
    }
    if (path == '/api/auth/sign-out') loggedOut = true;
    if (path == '/restaurant-onboarding/mine') return [restaurantFixture];
    if (path.startsWith('/orders/kitchen/')) return <dynamic>[];
    if (path == '/driver/me') {
      return {
        'user_id': 'u1',
        'name': 'Test driver',
        'vehicle': 'TEST-TAXI',
        'status': 'APPROVED',
        'eligible': false,
        'online': false,
      };
    }
    if (path == '/driver/offers') return <dynamic>[];
    if (path.startsWith('/catalog/restaurants')) {
      return <dynamic>[];
    }
    return <String, dynamic>{};
  }
}

Future<void> signIn(WidgetTester tester) async {
  await tester.pumpAndSettle();
  if (find.text('Account').evaluate().isNotEmpty) {
    await tester.tap(find.text('Account'));
  }
  await tester.pumpAndSettle();
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Email'),
    'tester@example.test',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Password'),
    'correct-password',
  );
  await tester.ensureVisible(find.text('Sign in'));
  await tester.tap(find.text('Sign in'));
  await tester.pumpAndSettle();
}

void main() {
  for (final role in ['CUSTOMER', 'RESTAURANT', 'DRIVER']) {
    testWidgets('$role gets the server-assigned dashboard and can sign out', (
      tester,
    ) async {
      final api = FakeApi(role);
      await tester.pumpWidget(
        FoodDeliveryApp(
          api: api,
          edition: AppEdition.values.firstWhere((e) => e.role == role),
        ),
      );
      await signIn(tester);
      expect(find.textContaining('dashboard'), findsOneWidget);
      expect(
        find.text('Manage users'),
        role == 'ADMIN' ? findsOneWidget : findsNothing,
      );
      final signOut = role != 'CUSTOMER'
          ? find.byTooltip('Sign out')
          : find.text('Sign out');
      await tester.ensureVisible(signOut);
      await tester.tap(signOut);
      await tester.pumpAndSettle();
      expect(api.loggedOut, isTrue);
      expect(find.text('Sign in'), findsOneWidget);
    });
  }
  testWidgets('expired session returns to sign-in', (tester) async {
    final api = FakeApi('CUSTOMER');
    await tester.pumpWidget(FoodDeliveryApp(api: api));
    await signIn(tester);
    api.expired = true;
    await tester.ensureVisible(find.text('Refresh'));
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Session expired'), findsOneWidget);
  });
}
