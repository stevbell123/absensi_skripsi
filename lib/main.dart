import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Inisialisasi Hive untuk cache embedding wajah (offline-capable)
  await Hive.initFlutter();

  // Locale untuk format tanggal Indonesia (dipakai di absensi & rapor mulai Fase 3).
  await initializeDateFormatting('id_ID', null);

  runApp(const ProviderScope(child: SiapApp()));
}

class SiapApp extends ConsumerWidget {
  const SiapApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Edunara - Presensi Wajah & Akademik Sekolah',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      // Desain SIAP (Figma "Skripsi UI") hanya punya versi terang; mode gelap HP
      // membuat teks putih di atas latar lavender sulit dibaca.
      themeMode: ThemeMode.light,
      routerConfig: router,
    );
  }
}
