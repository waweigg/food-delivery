import 'dart:ui' show Tristate;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_delivery/brand.dart';
import 'package:food_delivery/floating_menu_bar.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'floating menu remains accessible at narrow width and large text, dark $dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final semantics = tester.ensureSemantics();
        try {
          int selected = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? AppBrand.darkTheme : AppBrand.theme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(2)),
                child: child!,
              ),
              home: StatefulBuilder(
                builder: (context, setState) => Scaffold(
                  extendBody: true,
                  body: ListView(children: const [SizedBox(height: 1200)]),
                  bottomNavigationBar: FloatingMenuBar(
                    selectedIndex: selected,
                    basketCount: 2,
                    onSelected: (i) => setState(() => selected = i),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          for (final (label, index) in [
            ('Saved', 1),
            ('Basket', 2),
            ('Account', 3),
            ('Explore', 0),
          ]) {
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
            expect(selected, index);
            expect(tester.takeException(), isNull);
            final node = tester.getSemantics(
              find.bySemanticsLabel(index == 2 ? 'Basket, 2 items' : label),
            );
            expect(
              node.getSemanticsData().flagsCollection.isSelected,
              Tristate.isTrue,
            );
          }
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
