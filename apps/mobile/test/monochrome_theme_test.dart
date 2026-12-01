import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_delivery/app_surface.dart';
import 'package:food_delivery/brand.dart';
import 'package:food_delivery/main.dart';
import 'package:food_delivery/partner_widgets.dart';
import 'widget_test.dart' show FakeApi;

void main() {
  for (final dark in [false, true]) {
    for (final glow in GlowAccent.values) {
      testWidgets(
        'monochrome controls on ${glow.name} glow remain readable and tappable, dark $dark',
        (tester) async {
          tester.view.physicalSize = const Size(320, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final semantics = tester.ensureSemantics();
          try {
            int taps = 0;
            await tester.pumpWidget(
              GlowSettings(
                accent: glow,
                onChanged: (_) {},
                child: MaterialApp(
                  theme: dark ? AppBrand.darkTheme : AppBrand.theme,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(2)),
                    child: child!,
                  ),
                  home: AppScaffold(
                    body: SafeArea(
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          const Text('Your delivery workspace'),
                          const SizedBox(height: 12),
                          PartnerHero(
                            eyebrow: 'waweigg',
                            title: 'Ready to deliver',
                            message: 'Receive nearby pickups.',
                            icon: Icons.delivery_dining,
                            action: FilledButton(
                              onPressed: () => taps++,
                              child: const Text('Go online'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () => taps++,
                            child: const Text('View orders'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            for (final label in ['Go online', 'View orders']) {
              await tester.dragUntilVisible(
                find.text(label),
                find.byType(ListView),
                const Offset(0, -180),
              );
              await tester.pumpAndSettle();
              await tester.tap(find.text(label));
              await tester.pumpAndSettle();
            }
            expect(taps, 2);
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            final button = tester.widget<FilledButton>(
              find.byType(FilledButton),
            );
            final theme = Theme.of(tester.element(find.byType(FilledButton)));
            expect(
              theme.scaffoldBackgroundColor,
              dark ? Colors.black : Colors.white,
            );
            expect(
              (button.style ?? theme.filledButtonTheme.style)!.backgroundColor!
                  .resolve({}),
              dark ? Colors.white : Colors.black,
            );
          } finally {
            semantics.dispose();
          }
        },
      );
    }
  }

  testWidgets(
    'edge glow and brightness persist independently through settings and restart',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      const storage = FlutterSecureStorage();
      final api = FakeApi('CUSTOMER');
      Future<void> settings() async {
        await tester.pumpAndSettle();
        await tester.tap(find.text('Account'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(FoodDeliveryApp(api: api, storage: storage));
      await settings();
      await tester.tap(find.text('Burgundy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blue').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Follow device'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<GlowSettings>(find.byType(GlowSettings)).accent,
        GlowAccent.blue,
      );
      expect(await storage.read(key: 'waweigg.edgeGlow'), 'blue');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(FoodDeliveryApp(api: api, storage: storage));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(
        tester.widget<GlowSettings>(find.byType(GlowSettings)).accent,
        GlowAccent.blue,
      );
      await settings();
      expect(find.text('Blue'), findsOneWidget);
    },
  );
}
