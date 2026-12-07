import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

void main() async {
WidgetsFlutterBinding.ensureInitialized();

await NotificationService.init(
onNavigate: (routeName) {
final nav = appNavigatorKey.currentState;
if (nav == null) return;

  if (routeName == '/settings') {
    nav.pushNamed('/settings');
  } else {
    nav.pushNamedAndRemoveUntil('/', (route) => false);
  }
},

);

runApp(const MuslimAdhkarApp());
}

class MuslimAdhkarApp extends StatefulWidget {
const MuslimAdhkarApp({super.key});

@override
State<MuslimAdhkarApp> createState() => _MuslimAdhkarAppState();
}

class _MuslimAdhkarAppState extends State<MuslimAdhkarApp> {
AzkariSettingsConfig _config = const AzkariSettingsConfig();

StreamSubscription<AzkariSettingsConfig>? _settingsSub;

@override
void initState() {
super.initState();

_loadInitialConfig();

_settingsSub = NotificationService.settingsStream.listen((cfg) {
  if (!mounted) return;
  setState(() => _config = cfg);
});

}

Future<void> _loadInitialConfig() async {
final cfg = await NotificationService.getSettingsConfig();

if (!mounted) return;

setState(() => _config = cfg);

}

ThemeMode _resolveThemeMode(AzkariSettingsConfig cfg) {
try {
final dynamic dynCfg = cfg;
final dynamic modeVal = dynCfg.themeMode ?? dynCfg.isDarkMode;

  if (modeVal is ThemeMode) return modeVal;

  if (modeVal is bool) {
    return modeVal ? ThemeMode.dark : ThemeMode.light;
  }

  if (modeVal is String) {
    final lower = modeVal.toLowerCase();

    if (lower.contains('dark') ||
        lower.contains('داكن') ||
        lower.contains('ليل')) {
      return ThemeMode.dark;
    }

    if (lower.contains('light') ||
        lower.contains('نهار') ||
        lower.contains('أبيض')) {
      return ThemeMode.light;
    }
  }
} catch (_) {}

return ThemeMode.system;

}

@override
void dispose() {
_settingsSub?.cancel();
super.dispose();
}

@override
Widget build(BuildContext context) {
return MaterialApp(
navigatorKey: appNavigatorKey,
debugShowCheckedModeBanner: false,
title: 'أذكاري',
theme: AppTheme.lightTheme(_config.appFontScale),
darkTheme: AppTheme.darkTheme(config.appFontScale),
themeMode: resolveThemeMode(config),
routes: {
'/': () => const HomeScreen(),
'/home': () => const HomeScreen(),
'/settings': () => const SettingsScreen(),
},
initialRoute: '/',
);
}
}
