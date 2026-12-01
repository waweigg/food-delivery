import 'dart:ui';
import 'package:flutter/material.dart';

/// Floating glass navigation with a full-height active capsule.
class FloatingMenuBar extends StatelessWidget {
  const FloatingMenuBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    this.basketCount = 0,
  });
  final int selectedIndex, basketCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = MediaQuery.disableAnimationsOf(context);
    const labels = ['Explore', 'Saved', 'Basket', 'Account'];
    const icons = [
      Icons.home_outlined,
      Icons.bookmark_border_rounded,
      Icons.shopping_bag_outlined,
      Icons.person_outline_rounded,
    ];
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? .30 : .12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(40),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface.withValues(alpha: dark ? .92 : .94),
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(
                      color: colors.onSurface.withValues(
                        alpha: dark ? .20 : .12,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: List.generate(labels.length, (i) {
                          final selected = selectedIndex == i;
                          final foreground = selected
                              ? colors.onSurface
                              : colors.onSurfaceVariant;
                          final icon = Icon(
                            icons[i],
                            size: 27,
                            color: foreground,
                          );
                          return Expanded(
                            child: Semantics(
                              button: true,
                              onTap: () => onSelected(i),
                              selected: selected,
                              label: i == 2 && basketCount > 0
                                  ? 'Basket, $basketCount items'
                                  : labels[i],
                              child: ExcludeSemantics(
                                child: AnimatedContainer(
                                  duration: reduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? colors.onSurface.withValues(
                                            alpha: dark ? .12 : .07,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(34),
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(34),
                                      onTap: () => onSelected(i),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                          vertical: 11,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            if (i == 2)
                                              Badge(
                                                isLabelVisible: basketCount > 0,
                                                label: Text('$basketCount'),
                                                child: icon,
                                              )
                                            else
                                              icon,
                                            const SizedBox(height: 5),
                                            Text(
                                              labels[i],
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 11,
                                                height: 1.2,
                                                fontWeight: selected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: foreground,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
