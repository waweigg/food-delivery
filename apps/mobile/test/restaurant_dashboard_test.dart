import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_delivery/api_client.dart';
import 'package:food_delivery/app_edition.dart';
import 'package:food_delivery/main.dart';
import 'package:food_delivery/menu_screens.dart';
import 'package:food_delivery/restaurant_screens.dart';
import 'widget_test.dart' show FakeApi, restaurantFixture, signIn;

class RestaurantApi extends FakeApi {
  RestaurantApi({this.restored = false}) : super('RESTAURANT');
  final bool restored;
  final paths = <String>[];
  List<Map<String, dynamic>> owned = [
    {...restaurantFixture, 'id': 'test-coconut', 'name': 'Coconut & Curry'},
  ];
  bool failMembership = false, showOrder = false;
  @override
  bool get signedIn => restored && !loggedOut;

  @override
  Future<dynamic> request(
    String path, {
    Map<String, dynamic>? body,
    bool captureToken = false,
  }) async {
    paths.add(path);
    if (path == '/restaurant-onboarding/mine') {
      if (failMembership) throw const ApiException('Connection unavailable');
      return owned;
    }
    if (path == '/restaurant-onboarding/test-coconut/menu') {
      return {'currency': 'INR', 'menuVersion': 1, 'categories': <dynamic>[]};
    }
    final ticket = {
      'order_id': 'coconut-order-0001',
      'state': 'NEW',
      'alerted': false,
      'deadline': '2026-12-02T12:00:00Z',
      'quote': {
        'totalMinor': 21000,
        'items': [
          {'name': 'Kerala meals', 'quantity': 1},
        ],
      },
    };
    if (path == '/orders/kitchen/test-coconut') {
      return showOrder ? [ticket] : <dynamic>[];
    }
    if (path == '/orders/kitchen/test-coconut/coconut-order-0001') {
      return ticket;
    }
    return super.request(path, body: body, captureToken: captureToken);
  }
}

Future<void> start(WidgetTester tester, RestaurantApi api) async {
  await tester.pumpWidget(
    FoodDeliveryApp(api: api, edition: AppEdition.restaurant),
  );
  if (api.restored) {
    await tester.pumpAndSettle();
  } else {
    await signIn(tester);
  }
}

void main() {
  testWidgets(
    'dashboard actions remain reachable on a narrow screen with large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await start(tester, RestaurantApi());
      await tester.ensureVisible(find.text('Manage menu'));
      await tester.pumpAndSettle();
      expect(find.text('Restaurant profile'), findsOneWidget);
      await tester.ensureVisible(find.text('Order queue'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('switching assigned outlets clears the previous order queue', (
    tester,
  ) async {
    final api = RestaurantApi()..showOrder = true;
    api.owned.add({
      ...restaurantFixture,
      'id': 'test-malabar',
      'name': 'Malabar kitchen',
    });
    await start(tester, api);
    await tester.ensureVisible(find.text('Order coconut-'));
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Malabar kitchen').last);
    await tester.pumpAndSettle();
    expect(api.paths, contains('/orders/kitchen/test-malabar'));
    expect(find.text('Order coconut-'), findsNothing);
    expect(find.text('My restaurants'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'login opens the owned kitchen with direct menu and profile access',
    (tester) async {
      final api = RestaurantApi();
      await start(tester, api);
      expect(find.text('Coconut & Curry'), findsOneWidget);
      expect(find.text('My restaurants'), findsNothing);
      expect(find.text('Order queue'), findsOneWidget);
      expect(api.paths, contains('/orders/kitchen/test-coconut'));
      await tester.ensureVisible(find.text('Manage menu'));
      await tester.tap(find.text('Manage menu'));
      await tester.pumpAndSettle();
      expect(api.paths, contains('/restaurant-onboarding/test-coconut/menu'));
      expect(tester.widget<MenuScreen>(find.byType(MenuScreen)).manage, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Restaurant profile'));
      await tester.tap(find.text('Restaurant profile'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<RestaurantEditor>(find.byType(RestaurantEditor))
            .restaurant!['id'],
        'test-coconut',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Coconut & Curry'), findsNothing);
    },
  );

  testWidgets('restored restaurant sessions open the owned dashboard', (
    tester,
  ) async {
    final api = RestaurantApi(restored: true);
    await start(tester, api);
    expect(find.text('Coconut & Curry'), findsOneWidget);
    expect(find.text('Order queue'), findsOneWidget);
    expect(api.paths, isNot(contains('/api/auth/sign-in/email')));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('orders open directly from the dashboard with the owned ID', (
    tester,
  ) async {
    final api = RestaurantApi()..showOrder = true;
    await start(tester, api);
    await tester.ensureVisible(find.text('Order coconut-'));
    await tester.tap(find.text('Order coconut-'));
    await tester.pumpAndSettle();
    expect(find.text('Order details'), findsOneWidget);
    expect(find.text('1 × Kerala meals'), findsOneWidget);
    expect(
      api.paths,
      contains('/orders/kitchen/test-coconut/coconut-order-0001'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an expired session closes private menu routes', (tester) async {
    final api = RestaurantApi();
    await start(tester, api);
    await tester.ensureVisible(find.text('Manage menu'));
    await tester.tap(find.text('Manage menu'));
    await tester.pumpAndSettle();
    api.loggedOut = true;
    api.sessionEnded.value++;
    await tester.pumpAndSettle();
    expect(find.byType(MenuScreen), findsNothing);
    expect(find.text('Coconut & Curry'), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('unassigned accounts never request another restaurant queue', (
    tester,
  ) async {
    final api = RestaurantApi()..owned = [];
    await start(tester, api);
    expect(find.text('No restaurant assigned'), findsOneWidget);
    expect(
      api.paths.where((path) => path.startsWith('/orders/kitchen/')),
      isEmpty,
    );
    expect(find.text('My restaurants'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'membership failures retry and pending profiles do not open orders',
    (tester) async {
      final api = RestaurantApi()..failMembership = true;
      api.owned.first['status'] = 'PENDING';
      await start(tester, api);
      expect(find.text('Connection unavailable'), findsOneWidget);
      api.failMembership = false;
      await tester.ensureVisible(find.text('Retry'));
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Coconut & Curry'), findsOneWidget);
      expect(find.text('Approval required for orders'), findsOneWidget);
      expect(find.text('Manage menu'), findsOneWidget);
      expect(
        api.paths.where((path) => path.startsWith('/orders/kitchen/')),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
