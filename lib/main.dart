import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:invenman/app/providers/data_changes.dart';
import 'package:invenman/app/providers/privacy_provider.dart';
import 'package:invenman/app/providers/shop_profile_provider.dart';
import 'package:invenman/app/providers/stock_settings_provider.dart';
import 'package:invenman/app/providers/theme_provider.dart';
import 'package:invenman/screens/homescreen.dart';
import 'package:invenman/services/backup/auto_backup_service.dart';
import 'package:invenman/services/database/db_service.dart';
import 'package:invenman/services/invoice/invoice_service.dart';
import 'package:invenman/theme/app_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DBHelper.initialize();
  unawaited(ShopProfileProvider.instance.ensureLoaded());

  // Retry invoice emails that could not be sent earlier (offline, etc.).
  unawaited(
    InvoiceService.deliverPending().catchError((_) => const DeliveryReport()),
  );

  // Runs after the first frame so the backup never delays startup.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(AutoBackupService.instance.runIfDue());
  });

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => PrivacyProvider()),
        ChangeNotifierProvider(create: (_) => StockSettingsProvider()),
        ChangeNotifierProvider.value(value: DataChanges.instance),
        ChangeNotifierProvider.value(value: ShopProfileProvider.instance),
      ],
      child: const InventoryApp(),
    ),
  );
}

class InventoryApp extends StatelessWidget {
  const InventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'InvenMan',
      themeMode: themeProvider.themeMode,
      theme: buildAppTheme(Brightness.light, accent: themeProvider.accent),
      darkTheme: buildAppTheme(Brightness.dark, accent: themeProvider.accent),
      home: const HomeScreen(),
    );
  }
}
