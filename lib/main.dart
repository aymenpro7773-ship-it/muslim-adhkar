import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await NotificationService.init();
    await NotificationService.rescheduleAll();
  } catch (_) {
    // لا نمنع فتح التطبيق إذا حدث خطأ في جدولة الإشعارات أثناء الإقلاع
  }

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  runApp(const MuslimAdhkarApp());
}

class MuslimAdhkarApp extends StatefulWidget {
  const MuslimAdhkarApp({super.key});

  @override
  State<MuslimAdhkarApp> createState() => MuslimAdhkarAppState();

  static MuslimAdhkarAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<MuslimAdhkarAppState>();
}

class MuslimAdhkarAppState extends State<MuslimAdhkarApp> {
  ThemeMode _themeMode = ThemeMode.system;
  double _fontScale = 1.0;

  double get fontScale => _fontScale;
  ThemeMode get themeMode => _themeMode;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final int savedThemeIndex = prefs.getInt('themeMode') ?? 0;
    final ThemeMode safeThemeMode =
        (savedThemeIndex >= 0 && savedThemeIndex < ThemeMode.values.length)
            ? ThemeMode.values[savedThemeIndex]
            : ThemeMode.system;

    setState(() {
      _themeMode = safeThemeMode;
      _fontScale = (prefs.getDouble('fontScale') ?? 1.0).clamp(0.8, 1.5);
    });
  }

  Future<void> updateSettings(ThemeMode mode, double scale) async {
    final double clampedScale = scale.clamp(0.8, 1.5);
    setState(() {
      _themeMode = mode;
      _fontScale = clampedScale;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeMode', mode.index);
    await prefs.setDouble('fontScale', clampedScale);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مسلم: أذكار وتسبيح',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'AE'),
      supportedLocales: const [Locale('ar', 'AE')],
      theme: AppTheme.lightTheme(_fontScale),
      darkTheme: AppTheme.darkTheme(_fontScale),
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
      home: const HomeScreen(),
    );
  }
}
