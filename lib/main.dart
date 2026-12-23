import 'package:flutter/material.dart';

import 'core/supabase_config.dart';
import 'screens/splash_screen.dart';
import 'services/analysis_service.dart';
import 'services/app_settings_service.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/product_catalog_service.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Muat preferensi tema, pengaturan sistem, notifikasi terjadwal & katalog produk
  await ThemeController.initialize();
  await AppSettingsService.initialize();
  await NotificationService.initialize();

  // Inisialisasi Supabase (jika kredensial sudah diisi di SupabaseConfig)
  await SupabaseConfig.initialize();

  // Setelah Supabase, karena riwayat lokal disimpan per akun
  await AnalysisService.loadLocalHistory();

  // Muat katalog produk tambahan (assets/products_catalog.json + tabel products Supabase)
  await ProductCatalogService.loadCatalog();

  // Inisialisasi AuthService dan dengarkan perubahan sesi login Supabase
  AuthService.initialize();

  runApp(const CareinApp());
}

class CareinApp extends StatelessWidget {
  const CareinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppSettingsState>(
      valueListenable: ThemeController.notifier,
      builder: (context, settings, _) {
        return MaterialApp(
          title: 'Carein',
          debugShowCheckedModeBanner: false,
          themeMode: settings.themeMode,
          theme: AppTheme.buildLight(settings.palette),
          darkTheme: AppTheme.buildDark(settings.palette),
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(settings.textScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const SplashScreen(),
        );
      },
    );
  }
}
