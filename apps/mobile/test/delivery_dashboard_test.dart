import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_delivery/account_settings.dart';
import 'package:food_delivery/app_edition.dart';
import 'package:food_delivery/main.dart';
import 'widget_test.dart' show FakeApi, signIn;

class DashboardDriverApi extends FakeApi {
  DashboardDriverApi({this.restored = false}) : super('DRIVER');
  final bool restored;
  bool serverOnline = false;
  String status = 'APPROVED', deliveryState = 'ASSIGNED';
  final calls = <({String path, Map<String, dynamic>? body})>[];
  List<Map<String, dynamic>> rows = [];
  Completer<dynamic>? pendingProfile;
  @override
  bool get signedIn => restored && !loggedOut;
  Map<String, dynamic> get driver => {
    'user_id': 'u1',
    'name': 'Test driver',
    'vehicle': 'TEST-TAXI',
    'status': status,
    'online': serverOnline,
    'eligible': serverOnline,
  };
  @override
  Future<dynamic> request(
    String path, {
    Map<String, dynamic>? body,
    bool captureToken = false,
  }) async {
    calls.add((path: path, body: body));
    if (path == '/driver/me') return pendingProfile?.future ?? driver;
    if (path == '/driver/offers') {
      return rows
          .where((row) => row['state'] != 'PENDING' || serverOnline)
          .map(
            (row) => {
              ...row,
              if (row['state'] == 'ACCEPTED' &&
                  row['order_id'] == 'active-order-001')
                'dispatch_state': deliveryState,
            },
          )
          .toList();
    }
    if (path == '/driver/availability') {
      serverOnline = body!['online'] as bool;
      return {'online': serverOnline};
    }
    if (path == '/driver/location' || path == '/driver/notifications') {
      return {'ok': true};
    }
    if (path == '/driver/offers/pending-offer/decline') {
      rows.removeWhere((row) => row['id'] == 'pending-offer');
      return {};
    }
    if (path == '/driver/offers/pending-offer/accept') {
      rows = [
        {...activeOffer},
      ];
      return {'state': 'ACCEPTED'};
    }
    if (path == '/driver/deliveries/active-order-001') {
      if (body?['action'] == 'pickup') deliveryState = 'PICKED_UP';
      return {
        'state': deliveryState,
        'address': {
          'street': 'Private sample delivery address',
          'phone': '0000000000',
        },
      };
    }
    return super.request(path, body: body, captureToken: captureToken);
  }
}

const activeOffer = <String, dynamic>{
  'id': 'active-offer',
  'order_id': 'active-order-001',
  'state': 'ACCEPTED',
  'dispatch_state': 'ASSIGNED',
  'pickup': 'Sample kitchen',
};
const pendingOffer = <String, dynamic>{
  'id': 'pending-offer',
  'order_id': 'pending-order-001',
  'state': 'PENDING',
  'pickup': 'Sample pickup',
  'expires_at': '2027-01-01T12:00:00Z',
};

Future<void> start(WidgetTester tester, DashboardDriverApi api) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    FoodDeliveryApp(api: api, edition: AppEdition.delivery),
  );
  if (api.restored) {
    await tester.pumpAndSettle();
  } else {
    await signIn(tester);
  }
}

List<String> mockGps(WidgetTester tester) {
  final calls = <String>[];
  const channel = MethodChannel('flutter.baseflow.com/geolocator');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return switch (call.method) {
          'isLocationServiceEnabled' => true,
          'checkPermission' || 'requestPermission' => 2,
          'getCurrentPosition' => {
            'latitude': 11.074,
            'longitude': 76.0745,
            'accuracy': 5.0,
            'timestamp': DateTime.now().millisecondsSinceEpoch,
            'altitude': 0.0,
            'altitude_accuracy': 0.0,
            'heading': 0.0,
            'heading_accuracy': 0.0,
            'speed': 0.0,
            'speed_accuracy': 0.0,
          },
          _ => null,
        };
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  return calls;
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  final scrollable = find
      .descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      )
      .first;
  tester.state<ScrollableState>(scrollable).position.jumpTo(0);
  await tester.pump();
  await tester.scrollUntilVisible(finder, 220, scrollable: scrollable);
  await tester.pumpAndSettle();
}

Future<void> goOnline(WidgetTester tester) async {
  await reveal(tester, find.text('Go online'));
  await tester.tap(find.text('Go online'));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'login opens online status, offers and active deliveries directly',
    (tester) async {
      final api = DashboardDriverApi();
      final gps = mockGps(tester);
      await start(tester, api);
      expect(find.text('Delivery dashboard'), findsOneWidget);
      expect(find.text('Driver centre'), findsNothing);
      expect(find.text('You are offline'), findsOneWidget);
      await reveal(tester, find.text('Active deliveries'));
      await reveal(tester, find.text('Order offers'));
      expect(
        api.calls.map((call) => call.path),
        containsAll(['/driver/me', '/driver/offers']),
      );
      expect(gps, isEmpty);
      expect(
        api.calls.where((call) => call.path == '/driver/availability'),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'restored sessions open the dashboard without resuming location sharing',
    (tester) async {
      final api = DashboardDriverApi(restored: true)..serverOnline = true;
      final gps = mockGps(tester);
      await start(tester, api);
      expect(find.text('Delivery dashboard'), findsOneWidget);
      expect(find.text('You are offline'), findsOneWidget);
      expect(api.serverOnline, isFalse);
      expect(gps, isEmpty);
      expect(
        api.calls.where((call) => call.path == '/api/auth/sign-in/email'),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'offers require explicit location consent and accept into active deliveries',
    (tester) async {
      final api = DashboardDriverApi()
        ..rows = [
          {...pendingOffer},
        ];
      final gps = mockGps(tester);
      await start(tester, api);
      await tester.tap(find.text('Go online'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(gps, isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(api.serverOnline, isFalse);
      expect(gps, isEmpty);
      await goOnline(tester);
      expect(find.text('You are online'), findsOneWidget);
      expect(gps, contains('getCurrentPosition'));
      await reveal(tester, find.text('Accept offer'));
      await tester.tap(find.text('Accept offer'));
      await tester.pumpAndSettle();
      expect(
        api.calls.any(
          (call) => call.path == '/driver/offers/pending-offer/accept',
        ),
        isTrue,
      );
      await reveal(tester, find.text('Confirm pickup'));
      expect(find.text('Confirm pickup'), findsOneWidget);
      expect(find.text('Accept offer'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('active pickup opens directly and finished jobs are excluded', (
    tester,
  ) async {
    final api = DashboardDriverApi()
      ..rows = [
        {...activeOffer},
        {
          ...activeOffer,
          'id': 'old-offer',
          'order_id': 'completed-order',
          'dispatch_state': 'DELIVERED',
        },
      ];
    await start(tester, api);
    await reveal(tester, find.text('Confirm pickup'));
    expect(find.text('Order complete'), findsNothing);
    await tester.tap(find.text('Confirm pickup'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Food collected'));
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Customer delivery PIN'));
    expect(api.deliveryState, 'PICKED_UP');
    expect(find.text('Customer delivery PIN'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'settings and sign-out stop availability before leaving the dashboard',
    (tester) async {
      final api = DashboardDriverApi();
      final gps = mockGps(tester);
      await start(tester, api);
      await goOnline(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(AccountSettingsScreen), findsOneWidget);
      expect(api.serverOnline, isFalse);
      final gpsCount = gps.length;
      await tester.pump(const Duration(seconds: 16));
      expect(gps.length, gpsCount);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('You are offline'), findsOneWidget);
      await goOnline(tester);
      final beforeLogout = api.calls.length;
      await tester.tap(find.byTooltip('Sign out'));
      await tester.pumpAndSettle();
      final logoutCalls = api.calls.skip(beforeLogout).toList();
      expect(logoutCalls.first.path, '/driver/availability');
      expect(logoutCalls.first.body, {'online': false});
      expect(
        logoutCalls.map((call) => call.path),
        contains('/api/auth/sign-out'),
      );
      expect(find.text('Sign in'), findsOneWidget);
    },
  );

  testWidgets('backgrounding stops location sharing and resume stays offline', (
    tester,
  ) async {
    final api = DashboardDriverApi();
    final gps = mockGps(tester);
    await start(tester, api);
    await goOnline(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    expect(api.serverOnline, isFalse);
    final gpsCount = gps.length;
    await tester.pump(const Duration(seconds: 31));
    expect(gps.length, gpsCount);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('You are offline'), findsOneWidget);
    expect(gps.length, gpsCount);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'expiry closes settings and ignores a late private profile response',
    (tester) async {
      final api = DashboardDriverApi();
      await start(tester, api);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      api.loggedOut = true;
      api.sessionEnded.value++;
      await tester.pumpAndSettle();
      expect(find.byType(AccountSettingsScreen), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      final lateApi = DashboardDriverApi();
      await start(tester, lateApi);
      final pending = Completer<dynamic>();
      lateApi.pendingProfile = pending;
      await tester.tap(find.byTooltip('Refresh deliveries'));
      await tester.pump();
      lateApi.loggedOut = true;
      lateApi.sessionEnded.value++;
      await tester.pumpAndSettle();
      final count = lateApi.calls.length;
      pending.complete({...lateApi.driver, 'name': 'Private previous driver'});
      await tester.pumpAndSettle();
      expect(lateApi.calls.length, count);
      expect(find.text('Private previous driver'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
    },
  );

  testWidgets(
    'large text fits dashboard and pending drivers cannot go online',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final api = DashboardDriverApi()..status = 'PENDING';
      final gps = mockGps(tester);
      await start(tester, api);
      expect(find.text('Administrator approval is required.'), findsOneWidget);
      expect(find.text('Go online'), findsNothing);
      await reveal(tester, find.text('Order offers'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(gps, isEmpty);
      expect(api.calls.where((call) => call.path == '/driver/offers'), isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
