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
  ActiveDhikrAlert? _activeAlert;
  StreamSubscription<AzkariSettingsConfig>? _settingsSub;
  StreamSubscription<ActiveDhikrAlert?>? _alertSub;

  @override
  void initState() {
    super.initState();
    _loadInitialConfig();
    _settingsSub = NotificationService.settingsStream.listen((cfg) {
      if (!mounted) return;
      setState(() => _config = cfg);
    });
    _alertSub = NotificationService.activeAlertStream.listen((alert) {
      if (!mounted) return;
      setState(() => _activeAlert = alert);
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
    _alertSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'أذكاري',
      theme: AppTheme.lightTheme(_config.appFontScale),
      darkTheme: AppTheme.darkTheme(_config.appFontScale),
      themeMode: _resolveThemeMode(_config),
      routes: {
        '/': (context) => const HomeScreen(),
        '/home': (context) => const HomeScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
      initialRoute: '/',
      builder: (context, child) {
        final alert = _activeAlert;
        return Stack(
          children: [
            if (child != null) child,
            if (alert != null)
              StyledDhikrOverlayBanner(
                alert: alert,
                config: _config,
                onDismiss: NotificationService.dismissCurrentAlert,
                onTapDecrementWird: alert.remainingWird != null
                    ? () async {
                        await NotificationService.decrementWirdOnTap(
                          openAlertCard: false,
                          updateActiveAlert: true,
                        );
                      }
                    : null,
              ),
          ],
        );
      },
    );
  }
}

class StyledDhikrOverlayBanner extends StatelessWidget {
  final ActiveDhikrAlert alert;
  final AzkariSettingsConfig config;
  final VoidCallback onDismiss;
  final Future<void> Function()? onTapDecrementWird;

  const StyledDhikrOverlayBanner({
    super.key,
    required this.alert,
    required this.config,
    required this.onDismiss,
    this.onTapDecrementWird,
  });

  Alignment _resolveAlignment() {
    if (config.useCustomAlignment) {
      return Alignment(
        config.customAlignmentX.clamp(-1.0, 1.0),
        config.customAlignmentY.clamp(-1.0, 1.0),
      );
    }

    double y = -0.82;
    if (config.anchorPosition == OverlayAnchorPosition.center) {
      y = 0.0;
    } else if (config.anchorPosition == OverlayAnchorPosition.bottom) {
      y = 0.82;
    }

    double x = 0.0;
    if (config.sideAlignment == OverlaySideAlignment.right) {
      x = 0.75;
    } else if (config.sideAlignment == OverlaySideAlignment.left) {
      x = -0.75;
    }

    return Alignment(x, y);
  }

  IconData _resolveIcon() {
    switch (config.iconShapeName) {
      case 'نجمة':
        return Icons.star_rounded;
      case 'مسبحة':
        return Icons.fingerprint_rounded;
      case 'جرس':
        return Icons.notifications_active_rounded;
      case 'مسجد':
        return Icons.mosque_rounded;
      case 'هلال':
      default:
        return Icons.nights_stay_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = NotificationPalette.fromConfig(config);
    final scale = config.effectiveScale;

    double maxWidth = 380;
    double padding = 12;
    if (config.cardSize == OverlayCardSize.compact) {
      maxWidth = 300;
      padding = 9;
    } else if (config.cardSize == OverlayCardSize.large) {
      maxWidth = 440;
      padding = 15;
    }

    final bool hasHeaderTitle = alert.title.trim().isNotEmpty;

    return SafeArea(
      child: Align(
        alignment: _resolveAlignment(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Material(
              elevation: 8,
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                constraints: BoxConstraints(maxWidth: maxWidth * scale),
                padding: EdgeInsets.all(padding * scale),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [palette.surfaceStart, palette.surfaceEnd],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: palette.borderColor,
                    width: config.showOrnaments ? 1.8 : 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.primaryColor.withOpacity(0.16),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28 * scale,
                          height: 28 * scale,
                          decoration: BoxDecoration(
                            color: palette.badgeBg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _resolveIcon(),
                            color: palette.primaryColor,
                            size: 16 * scale,
                          ),
                        ),
                        if (hasHeaderTitle) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              alert.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: config.fontFamily,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5 * scale * config.appFontScale,
                                color: palette.primaryColor,
                              ),
                            ),
                          ),
                        ] else
                          const Spacer(),
                        if (alert.remainingWird != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: palette.badgeBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${alert.remainingWird}',
                              style: TextStyle(
                                fontFamily: config.fontFamily,
                                fontWeight: FontWeight.bold,
                                fontSize: 12 * scale,
                                color: palette.badgeText,
                              ),
                            ),
                          ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: onDismiss,
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              Icons.close_rounded,
                              size: 17 * scale,
                              color: palette.mutedTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: onTapDecrementWird != null
                          ? () => onTapDecrementWird!()
                          : (alert.dismissOnTap ? onDismiss : null),
                      child: Text(
                        alert.body,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: config.fontFamily,
                          fontSize: 15 * scale * config.appFontScale,
                          height: 1.5,
                          fontWeight: FontWeight.w600,
                          color: palette.textColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
