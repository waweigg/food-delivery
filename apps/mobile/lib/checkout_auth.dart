import 'package:flutter/material.dart';
import 'api_client.dart';
import 'identity_screen.dart';
import 'shopping_state.dart';

/// Ask for an account only when a guest chooses to continue to checkout.
/// Returning from this route never places an order automatically.
Future<bool> authenticateForCheckout(
  BuildContext context,
  ApiClient api,
  ShoppingState shopping,
) async {
  if (api.signedIn) return true;
  if (shopping.authenticatingCheckout) return false;
  shopping.authenticatingCheckout = true;
  try {
    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => IdentityScreen(
          api: api,
          returnAfterLogin: true,
          initialMode: AuthMode.signUp,
        ),
      ),
    );
    return completed == true && api.signedIn;
  } finally {
    shopping.finishCheckoutAuthentication(refresh: context.mounted);
  }
}
