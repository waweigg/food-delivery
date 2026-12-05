import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_delivery/app_surface.dart';
import 'package:food_delivery/brand.dart';
import 'package:food_delivery/customer_header.dart';
import 'package:food_delivery/storefront.dart';
import 'location_test.dart' show CoverageApi;

Future<void> reveal(WidgetTester tester, Finder finder) async {
  final scrollable = find
      .descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      )
      .first;
  tester.state<ScrollableState>(scrollable).position.jumpTo(0);
  await tester.pump();
  await tester.scrollUntilVisible(finder, 180, scrollable: scrollable);
  await tester.pumpAndSettle();
}

void main() {
  for (final (width, scale, dark) in [
    (360.0, 1.0, false),
    (360.0, 1.0, true),
    (320.0, 2.0, true),
  ]) {
    testWidgets(
      'branded restaurant listing is usable at $width, scale $scale, dark $dark',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final semantics = tester.ensureSemantics();
        var saved = false, accountOpened = false;
        var menuOpened = 0;
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppBrand.darkTheme : AppBrand.theme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: StatefulBuilder(
                builder: (context, setState) => AppScaffold(
                  body: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        CustomerHeader(
                          location: 'Malappuram demo area',
                          onLocation: () {},
                          onAccount: () => accountOpened = true,
                        ),
                        const SizedBox(height: 24),
                        RestaurantTile(
                          restaurant: const {
                            'id': 'mlp-demo-malabar',
                            'name': 'Malabar Biriyani House (Demo)',
                            'address': 'Fictional pickup, Malappuram',
                            'isOpen': true,
                            'latitude': 11.074,
                            'longitude': 76.0745,
                            'distanceMetres': 850,
                          },
                          saved: saved,
                          onSave: () => setState(() => saved = !saved),
                          onTap: () => menuOpened++,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('waweigg'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(CustomerHeader),
              matching: find.byType(Image),
            ),
            findsNothing,
          );
          await reveal(tester, find.byTooltip('Save restaurant'));
          await tester.tap(find.byTooltip('Save restaurant'));
          await tester.pumpAndSettle();
          expect(saved, isTrue);
          expect(find.byTooltip('Unsave restaurant'), findsOneWidget);
          await reveal(tester, find.text('View menu'));
          expect(find.text('850 m away'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await tester.tap(find.text('View menu'));
          await tester.pumpAndSettle();
          expect(menuOpened, 1);
          await reveal(tester, find.text('View location'));
          await tester.tap(find.text('View location'));
          await tester.pumpAndSettle();
          expect(find.text('Fictional pickup, Malappuram'), findsOneWidget);
          expect(find.textContaining('11.07400, 76.07450'), findsOneWidget);
          await tester.ensureVisible(find.text('Close location'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Close location'));
          await tester.pumpAndSettle();
          await reveal(tester, find.byTooltip('Your account'));
          await tester.tap(find.byTooltip('Your account'));
          expect(accountOpened, isTrue);
          await tester.pumpWidget(const SizedBox.shrink());
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets(
    'text header keeps location selection ahead of guest restaurant browsing',
    (tester) async {
      final api = CoverageApi();
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(MaterialApp(home: Storefront(api: api)));
        await tester.pumpAndSettle();
        expect(find.text('waweigg'), findsOneWidget);
        expect(api.calls, isEmpty);
        await tester.tap(find.text('Delivering to'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Use Malappuram demo location'));
        await tester.pumpAndSettle();
        expect(api.calls.single['latitude'], 11.074);
        await reveal(tester, find.text('Nearby kitchen'));
        expect(find.text('Currently closed'), findsOneWidget);
        expect(find.text('Sign in'), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        semantics.dispose();
      }
    },
  );
}
