import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_delivery/app_edition.dart';
import 'package:food_delivery/main.dart';
import 'widget_test.dart' show FakeApi, signIn;

class RestoredWrongRoleApi extends FakeApi {
  RestoredWrongRoleApi(super.role);
  @override
  bool get signedIn => !loggedOut;
}

void main() {
  for (final edition in AppEdition.values) {
    testWidgets('${edition.name} rejects a mismatched restored session', (
      tester,
    ) async {
      final api = RestoredWrongRoleApi(
        edition.isCustomer ? 'DRIVER' : 'CUSTOMER',
      );
      await tester.pumpWidget(FoodDeliveryApp(api: api, edition: edition));
      await tester.pumpAndSettle();
      expect(api.loggedOut, isTrue);
      if (edition.isCustomer) {
        await tester.tap(find.text('Account'));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('dashboard'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
    });
    for (final wrongRole in [
      'CUSTOMER',
      'RESTAURANT',
      'DRIVER',
      'ADMIN',
    ].where((r) => r != edition.role)) {
      testWidgets('${edition.name} rejects $wrongRole after authentication', (
        tester,
      ) async {
        final api = FakeApi(wrongRole);
        await tester.pumpWidget(FoodDeliveryApp(api: api, edition: edition));
        await signIn(tester);
        expect(api.loggedOut, isTrue);
        expect(find.textContaining('different app'), findsOneWidget);
        expect(find.textContaining('dashboard'), findsNothing);
        expect(find.text('Sign in'), findsOneWidget);
      });
    }
    testWidgets('${edition.name} has only its own entry flow', (tester) async {
      await tester.pumpWidget(
        FoodDeliveryApp(api: FakeApi(edition.role), edition: edition),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Explore'),
        edition.isCustomer ? findsOneWidget : findsNothing,
      );
      if (!edition.isCustomer) {
        expect(find.text('Create a customer account'), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
      }
      await signIn(tester);
      expect(
        find.text('Online status'),
        edition == AppEdition.delivery ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Manage menu'),
        edition == AppEdition.restaurant ? findsOneWidget : findsNothing,
      );
      expect(find.text('My restaurants'), findsNothing);
      expect(find.text('Driver centre'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
