import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'services/azkari_hub_service.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await NotificationService.init(
      onNavigate: (route) {
        debugPrint('المسار المطلوب فتحه: $route');
      },
    );
  } catch (e) {
    debugPrint('NotificationService.init notice: $e');
  }

  try {
    await AzkariHubService.syncPrayerReminders();
  } catch (e) {
    debugPrint('AzkariHubService.syncPrayerReminders notice: $e');
  }

  runApp(const MuslimAdhkarApp());
}

class MuslimAdhkarApp extends StatefulWidget {
  const MuslimAdhkarApp({super.key});

  static _MuslimAdhkarAppState? of(BuildContext context) {
    return context.findAncestorStateOfType<_MuslimAdhkarAppState>();
  }

  @override
  State<MuslimAdhkarApp> createState() => _MuslimAdhkarAppState();
}

class _MuslimAdhkarAppState extends State<MuslimAdhkarApp> {
  ThemeMode _themeMode = ThemeMode.dark;
  double _fontScale = 1.0;

  double get fontScale => _fontScale;

  @override
  void initState() {
    super.initState();
    _loadPersistedAppearance();
  }

  Future<void> _loadPersistedAppearance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final double savedScale =
          (prefs.getDouble('fontScale') ?? 1.0).clamp(0.8, 1.8);
      final int idx = prefs.getInt('themeMode') ?? ThemeMode.dark.index;
      final ThemeMode savedMode = (idx >= 0 && idx < ThemeMode.values.length)
          ? ThemeMode.values[idx]
          : ThemeMode.dark;
      if (mounted) {
        setState(() {
          _fontScale = savedScale;
          _themeMode = savedMode;
        });
      }
    } catch (_) {}
  }

  Future<void> updateSettings(ThemeMode mode, double scale) async {
    final double clampedScale = scale.clamp(0.8, 1.8);
    setState(() {
      _themeMode = mode;
      _fontScale = clampedScale;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('fontScale', clampedScale);
      await prefs.setInt('themeMode', mode.index);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'أذكاري',
        themeMode: _themeMode,
        theme: AppTheme.lightTheme(_fontScale),
        darkTheme: AppTheme.darkTheme(_fontScale),
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          return Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(_fontScale),
              ),
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        home: const HomeScreen(),
      ),
    );
  }
}
