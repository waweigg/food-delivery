import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'account_settings.dart';
import 'api_client.dart';
import 'brand.dart';
import 'storefront.dart';
import 'startup_screen.dart';
import 'app_edition.dart';
import 'identity_screen.dart';
import 'app_surface.dart';

void main() => runApp(const FoodDeliveryApp());

class FoodDeliveryApp extends StatefulWidget {
  const FoodDeliveryApp({super.key, this.api, this.storage, this.edition});
  final AppEdition? edition;
  final ApiClient? api;
  final FlutterSecureStorage? storage;

  @override
  State<FoodDeliveryApp> createState() => _FoodDeliveryAppState();
}

class _FoodDeliveryAppState extends State<FoodDeliveryApp> {
  AppEdition get edition => widget.edition ?? AppEdition.current;
  static const themeKey = 'waweigg.appearance';
  static const glowKey = 'waweigg.edgeGlow';
  late final storage =
      widget.storage ??
      (widget.api == null
          ? const FlutterSecureStorage(
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.unlocked_this_device,
              ),
            )
          : null);
  late final api = widget.api ?? ApiClient(storage: storage);
  ThemeMode mode = ThemeMode.system;
  GlowAccent glow = GlowAccent.burgundy;
  bool ready = false;
  bool entranceFinished = false;
  Future<void> preferenceWrite = Future.value();

  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    final Future<String?> readTheme =
        storage?.read(key: themeKey).catchError((Object _) => null) ??
        Future.value(null);
    final Future<String?> readGlow =
        storage?.read(key: glowKey).catchError((Object _) => null) ??
        Future.value(null);
    await api.restoreSession();
    final saved = await readTheme;
    final savedGlow = await readGlow;
    if (!mounted) return;
    setState(() {
      mode = ThemeMode.values.firstWhere(
        (value) => value.name == saved,
        orElse: () => ThemeMode.system,
      );
      ready = true;
      glow = GlowAccent.values.firstWhere(
        (value) => value.name == savedGlow,
        orElse: () => GlowAccent.burgundy,
      );
    });
  }

  void changeTheme(ThemeMode value) {
    setState(() => mode = value);
    preferenceWrite = preferenceWrite.then((_) async {
      try {
        await storage?.write(key: themeKey, value: value.name);
      } catch (_) {
        // The choice still applies for this visit.
      }
    });
  }

  void changeGlow(GlowAccent value) {
    setState(() => glow = value);
    preferenceWrite = preferenceWrite.then((_) async {
      try {
        await storage?.write(key: glowKey, value: value.name);
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) => AppearanceSettings(
    mode: mode,
    onChanged: changeTheme,
    child: GlowSettings(
      accent: glow,
      onChanged: changeGlow,
      child: MaterialApp(
        title: edition.title,
        debugShowCheckedModeBanner: false,
        theme: AppBrand.theme,
        darkTheme: AppBrand.darkTheme,
        themeMode: mode,
        home: ready && entranceFinished
            ? (edition.isCustomer
                  ? Storefront(api: api)
                  : IdentityScreen(api: api, edition: edition))
            : StartupScreen(
                onFinished: () {
                  if (mounted && !entranceFinished) {
                    setState(() => entranceFinished = true);
                  }
                },
              ),
      ),
    ),
  );
}
