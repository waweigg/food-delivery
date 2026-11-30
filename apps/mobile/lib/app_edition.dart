import 'package:flutter/services.dart' show appFlavor;

/// Installed application identity, never a user-selectable permission.
enum AppEdition {
  customer('waweigg', 'CUSTOMER'),
  restaurant('waweigg Restaurant', 'RESTAURANT'),
  delivery('waweigg Delivery', 'DRIVER');

  const AppEdition(this.title, this.role);
  final String title, role;
  bool get isCustomer => this == customer;
  static AppEdition get current => switch (appFlavor) {
    'restaurant' => restaurant,
    'delivery' => delivery,
    null || 'customer' => customer,
    _ => throw StateError('Unknown waweigg app flavor: $appFlavor'),
  };
}
