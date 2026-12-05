import 'package:flutter/material.dart';
import 'api_client.dart';
import 'app_surface.dart';
import 'brand.dart';
import 'kitchen_screen.dart';
import 'menu_screens.dart';
import 'restaurant_screens.dart';

class RestaurantDashboard extends StatefulWidget {
  const RestaurantDashboard({
    super.key,
    required this.api,
    required this.revision,
    required this.onSettings,
    required this.onSignOut,
    this.busy = false,
  });
  final ApiClient api;
  final int revision;
  final bool busy;
  final Future<void> Function() onSettings, onSignOut;

  @override
  State<RestaurantDashboard> createState() => _RestaurantDashboardState();
}

class _RestaurantDashboardState extends State<RestaurantDashboard> {
  List<Map<String, dynamic>> restaurants = [];
  String? selectedId, error;
  bool loading = true;
  int requestRevision = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(RestaurantDashboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) load();
  }

  Future<void> load() async {
    final revision = ++requestRevision;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.api.request('/restaurant-onboarding/mine');
      final rows = (result as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
      if (mounted && revision == requestRevision) {
        setState(() {
          restaurants = rows;
          if (!rows.any((row) => row['id'] == selectedId)) {
            selectedId = rows.isEmpty ? null : rows.first['id'] as String;
          }
        });
      }
    } on ApiException catch (failure) {
      if (mounted && revision == requestRevision) {
        setState(() {
          restaurants = [];
          selectedId = null;
          error = failure.message;
        });
      }
    } catch (_) {
      if (mounted && revision == requestRevision) {
        setState(() {
          restaurants = [];
          selectedId = null;
          error = 'Could not load your restaurant. Please try again.';
        });
      }
    } finally {
      if (mounted && revision == requestRevision) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> navigate(Future<void> Function() action) async {
    final navigator = Navigator.of(context);
    final home = ModalRoute.of(context);
    final session = widget.api.sessionEnded.value;
    void expired() {
      // Let child screens finish their own 401 handling before closing any
      // remaining private menu, editor or order routes.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator.mounted) {
          navigator.popUntil((route) => route == home || route.isFirst);
        }
      });
    }

    widget.api.sessionEnded.addListener(expired);
    try {
      await action();
    } finally {
      widget.api.sessionEnded.removeListener(expired);
    }
    if (mounted && session == widget.api.sessionEnded.value) await load();
  }

  Future<void> open(Widget screen) => navigate(() async {
    await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => screen));
  });

  List<Widget> get actions => [
    IconButton(
      onPressed: widget.busy ? null : () => navigate(widget.onSettings),
      tooltip: 'Settings',
      icon: const Icon(Icons.settings_outlined),
    ),
    IconButton(
      onPressed: widget.busy ? null : widget.onSignOut,
      tooltip: 'Sign out',
      icon: const Icon(Icons.logout_outlined),
    ),
  ];

  Widget header(Map<String, dynamic> restaurant) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (restaurants.length > 1) ...[
        DropdownButtonFormField<String>(
          key: ValueKey(selectedId),
          initialValue: selectedId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Restaurant'),
          items: restaurants
              .map(
                (row) => DropdownMenuItem<String>(
                  value: row['id'] as String,
                  child: Text(row['name'] as String),
                ),
              )
              .toList(),
          onChanged: (value) => setState(() => selectedId = value),
        ),
        const SizedBox(height: 16),
      ],
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                restaurant['name'] as String,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(restaurant['address'] as String),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusPill(
                    restaurant['status'] == 'APPROVED'
                        ? 'Approved'
                        : restaurant['status'] == 'SUSPENDED'
                        ? 'Suspended'
                        : 'Awaiting approval',
                    positive: restaurant['status'] == 'APPROVED',
                  ),
                  StatusPill(
                    restaurant['active'] == true
                        ? 'Active listing'
                        : 'Listing paused',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: () => open(
                      MenuScreen(
                        api: widget.api,
                        restaurantId: restaurant['id'] as String,
                        restaurantName: restaurant['name'] as String,
                        manage: true,
                      ),
                    ),
                    icon: const Icon(Icons.restaurant_menu),
                    label: const Text('Manage menu'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => open(
                      RestaurantEditor(api: widget.api, restaurant: restaurant),
                    ),
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('Restaurant profile'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final restaurant = restaurants
        .where((row) => row['id'] == selectedId)
        .firstOrNull;
    if (!loading && error == null && restaurant?['status'] == 'APPROVED') {
      return KitchenScreen(
        key: ValueKey(selectedId),
        api: widget.api,
        path: '/orders/kitchen/$selectedId',
        title: 'Restaurant dashboard',
        header: header(restaurant!),
        actions: actions,
        onOpenOrder: (orderId) => open(
          KitchenScreen(
            api: widget.api,
            path: '/orders/kitchen/$selectedId',
            orderId: orderId,
          ),
        ),
      );
    }
    return AppScaffold(
      appBar: AppBar(
        title: const Text(
          'Restaurant dashboard',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          ...actions,
          IconButton(
            onPressed: loading ? null : load,
            tooltip: 'Refresh restaurant',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: AppBrand.pageInsets(context),
          children: [
            if (loading) const LinearProgressIndicator(),
            if (error != null)
              EmptyPanel(
                icon: Icons.wifi_off_outlined,
                title: 'Could not load your restaurant',
                message: error!,
                action: OutlinedButton(
                  onPressed: load,
                  child: const Text('Retry'),
                ),
              )
            else if (!loading && restaurant == null)
              EmptyPanel(
                icon: Icons.storefront_outlined,
                title: 'No restaurant assigned',
                message:
                    'Register your restaurant or ask an administrator to link your existing business to this account.',
                action: OutlinedButton(
                  onPressed: () => open(RestaurantEditor(api: widget.api)),
                  child: const Text('Register a restaurant'),
                ),
              )
            else if (!loading) ...[
              header(restaurant!),
              const SizedBox(height: 16),
              const EmptyPanel(
                icon: Icons.fact_check_outlined,
                title: 'Approval required for orders',
                message:
                    'Your restaurant must be approved before kitchen orders are available. You can manage your menu and restaurant profile here.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
