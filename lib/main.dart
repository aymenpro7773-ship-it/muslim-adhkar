import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.init();
  } catch (_) {}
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
  ThemeMode _themeMode = ThemeMode.system;
  double _fontScale = 1.0;
  bool _servicesReady = false;

  double get fontScale => _fontScale;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final int idx = prefs.getInt('themeMode') ?? 0;
      final ThemeMode loadedMode = (idx >= 0 && idx < ThemeMode.values.length)
          ? ThemeMode.values[idx]
          : ThemeMode.system;
      final double loadedScale =
          (prefs.getDouble('fontScale') ?? 1.0).clamp(0.8, 1.5);

      if (mounted) {
        setState(() {
          _themeMode = loadedMode;
          _fontScale = loadedScale;
        });
      }

      try {
        await NotificationService.init();
        await NotificationService.rescheduleAll();
      } catch (_) {}
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() {
          _servicesReady = true;
        });
      }
    }
  }

  Future<void> updateSettings(ThemeMode mode, double scale) async {
    setState(() {
      _themeMode = mode;
      _fontScale = scale.clamp(0.8, 1.5);
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('themeMode', mode.index);
      await prefs.setDouble('fontScale', _fontScale);
    } catch (_) {}
  }

  ThemeData _resolveLightTheme() {
    try {
      final dynamic themeRef = AppTheme.lightTheme;
      if (themeRef is ThemeData Function(double)) {
        return themeRef(_fontScale);
      }
      if (themeRef is ThemeData) {
        return themeRef;
      }
    } catch (_) {}
    return ThemeData.light();
  }

  ThemeData _resolveDarkTheme() {
    try {
      final dynamic themeRef = AppTheme.darkTheme;
      if (themeRef is ThemeData Function(double)) {
        return themeRef(_fontScale);
      }
      if (themeRef is ThemeData) {
        return themeRef;
      }
    } catch (_) {}
    return ThemeData.dark();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'مسلم: أذكار وتسبيح',
      theme: _resolveLightTheme(),
      darkTheme: _resolveDarkTheme(),
      themeMode: _themeMode,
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
      home: _servicesReady
          ? const HomeScreen()
          : const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            ),
    );
  }
}
