import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

import '../services/adhan_service.dart';
import '../services/azkari_hub_service.dart';
import '../data/adhkar/after_prayer_adhkar.dart' as after_prayer_mod;
import '../data/adhkar/evening_adhkar.dart' as evening_mod;
import '../data/adhkar/istikhara_adhkar.dart' as istikhara_mod;
import '../data/adhkar/kahf_friday_adhkar.dart' as friday_mod;
import '../data/adhkar/maathura_supplications.dart' as maathura_mod;
import '../data/adhkar/morning_adhkar.dart' as morning_mod;
import '../data/adhkar/ruqyah_adhkar.dart' as ruqyah_mod;
import '../data/adhkar/adhkar_my_notifications.dart' as notif_mod;
import '../data/adhkar/travel_adhkar.dart' as travel_mod;
import '../data/adhkar/wird_items.dart' as wird_mod;
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const MethodChannel _overlayChannel =
      MethodChannel('muslim_adhkar/overlay_channel');
  static const String _prefsKey = 'azkari_user_prefs_v2';
  static const String _firstLaunchOverlayPromptKey =
      'azkari_overlay_prompt_shown_v1';

  int _currentIndex = 0;
  int _adhkarSectionIndex = 0;
  int _totalTasbihCount = 0;
  int _completedDhikrCount = 0;

  String _themeMode = 'system';
  String _fontFamily = 'Cairo';
  double _appFontScale = 1.0;
  double _largeTextScale = 1.05;
  double _smallTextScale = 0.95;
  bool _showOrnamentation = true;

  int _periodicIntervalMinutes = 30;
  String _notificationColorPreset = 'neon_white';
  String _notificationPosition = 'top';
  String _notificationShape = 'cylindrical_neon';
  String _notificationSize = 'medium';
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  Map<String, dynamic>? _simulatedNotification;
  Timer? _simTimer;

  AzkariSettingsConfig _config = const AzkariSettingsConfig();
  StreamSubscription<AzkariSettingsConfig>? _settingsSub;
  StreamSubscription<AdhanAlertPayload?>? _adhanAlertSub;
  AdhanAlertPayload? _activeAdhanAlert;

  @override
  void initState() {
    super.initState();
    _loadStatsAndConfig();
    _activeAdhanAlert = AdhanNotificationController.currentAlert;
    _adhanAlertSub =
        AdhanNotificationController.activeAlertStream.listen((alert) {
      if (!mounted) return;
      setState(() => _activeAdhanAlert = alert);
    });
    AdhanNotificationController.startBackgroundWatch(
      loadPrayerTimesFn: _loadPrayerTimeOfDayMap,
    );
    _settingsSub = NotificationService.settingsStream.listen((cfg) {
      if (!mounted) return;
      setState(() => _config = cfg);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptOverlayOnInstallIfNeeded();
    });
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    _settingsSub?.cancel();
    _adhanAlertSub?.cancel();
    super.dispose();
  }

  Future> _loadPrayerTimeOfDayMap() async {
    return <String, TimeOfDay>{
      'الفجر': const TimeOfDay(hour: 5, minute: 5),
      'الظهر': const TimeOfDay(hour: 12, minute: 2),
      'العصر': const TimeOfDay(hour: 15, minute: 15),
      'المغرب': const TimeOfDay(hour: 17, minute: 36),
      'العشاء': const TimeOfDay(hour: 18, minute: 55),
    };
  }

  Future<void> _promptOverlayOnInstallIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final alreadyPrompted = prefs.getBool(_firstLaunchOverlayPromptKey) ?? false;
    if (alreadyPrompted || !mounted) return;
    await prefs.setBool(_firstLaunchOverlayPromptKey, true);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'صلاحية الظهور فوق التطبيقات',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'لتظهر بطاقات الأذكار والورد المنبثقة فوق التطبيقات الأخرى، يُفضّل تفعيل إذن الظهور فوق التطبيقات الآن.',
            style: GoogleFonts.cairo(fontSize: 13.5, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('لاحقاً'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _requestOverlayPermission();
              },
              icon: const Icon(Icons.layers_rounded),
              label: const Text('فتح إعداد الظهور'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadStatsAndConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _themeMode = (decoded['themeMode'] as String?) ?? _themeMode;
          _fontFamily = (decoded['fontFamily'] as String?) ?? _fontFamily;
          _appFontScale =
              ((decoded['appFontScale'] as num?) ?? _appFontScale).toDouble();
          _largeTextScale =
              ((decoded['largeTextScale'] as num?) ?? _largeTextScale)
                  .toDouble();
          _smallTextScale =
              ((decoded['smallTextScale'] as num?) ?? _smallTextScale)
                  .toDouble();
          _showOrnamentation =
              (decoded['showOrnamentation'] as bool?) ?? _showOrnamentation;
          _periodicIntervalMinutes =
              (decoded['periodicIntervalMinutes'] as int?) ??
                  _periodicIntervalMinutes;
          _notificationColorPreset =
              (decoded['notificationColorPreset'] as String?) ??
                  _notificationColorPreset;
          _notificationPosition =
              (decoded['notificationPosition'] as String?) ??
                  _notificationPosition;
          _notificationShape =
              (decoded['notificationShape'] as String?) ?? _notificationShape;
          _notificationSize =
              (decoded['notificationSize'] as String?) ?? _notificationSize;
          _soundEnabled = (decoded['soundEnabled'] as bool?) ?? _soundEnabled;
          _vibrationEnabled =
              (decoded['vibrationEnabled'] as bool?) ?? _vibrationEnabled;
        }
      } catch (_) {}
    }

    final cfg = await NotificationService.getSettingsConfig();
    final stats = await AzkariHubService.getTotalStats();
    final tasbih = await AzkariHubService.getTasbihCount();
    if (!mounted) return;
    setState(() {
      _config = cfg;
      _totalTasbihCount = (stats['tasbihCount'] ?? 0) > 0
          ? (stats['tasbihCount'] ?? 0)
          : tasbih;
      _completedDhikrCount = stats['adhkarCompleted'] ?? 0;
    });
  }

  Future<void> _persistPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = <String, dynamic>{
      'themeMode': _themeMode,
      'fontFamily': _fontFamily,
      'appFontScale': _appFontScale,
      'largeTextScale': _largeTextScale,
      'smallTextScale': _smallTextScale,
      'showOrnamentation': _showOrnamentation,
      'periodicIntervalMinutes': _periodicIntervalMinutes,
      'notificationColorPreset': _notificationColorPreset,
      'notificationPosition': _notificationPosition,
      'notificationShape': _notificationShape,
      'notificationSize': _notificationSize,
      'soundEnabled': _soundEnabled,
      'vibrationEnabled': _vibrationEnabled,
    };
    await prefs.setString(_prefsKey, jsonEncode(payload));
  }

  Future<void> _recordDhikrCompletion() async {
    await AzkariHubService.recordDailyActivity(adhkarDelta: 1);
    final stats = await AzkariHubService.getTotalStats();
    if (!mounted) return;
    setState(() {
      _completedDhikrCount =
          stats['adhkarCompleted'] ?? (_completedDhikrCount + 1);
    });
  }

  Future<void> _requestOverlayPermission() async {
    try {
      await _overlayChannel.invokeMethod('requestOverlayPermission');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'يرجى تفعيل صلاحية الظهور فوق التطبيقات من إعدادات الهاتف للتطبيق',
          ),
        ),
      );
    }
  }

  void _showSimulatedDhikrBanner({
    required String title,
    required String dhikrPhrase,
    int remainingCount = 1,
  }) {
    _simTimer?.cancel();
    setState(() {
      _simulatedNotification = <String, dynamic>{
        'title': title,
        'phrase': dhikrPhrase,
        'remaining': remainingCount,
        'shape': _notificationShape,
        'colorPreset': _notificationColorPreset,
        'position': _notificationPosition,
      };
    });
    _simTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) {
        setState(() => _simulatedNotification = null);
      }
    });
  }

  Future<void> _triggerFloatingAdhkarPopup({
    required String title,
    required String body,
    required int remainingCount,
  }) async {
    _showSimulatedDhikrBanner(
      title: title,
      dhikrPhrase: body,
      remainingCount: remainingCount,
    );

    await NotificationService.pushNativeFloatingOverlay(
      ActiveDhikrAlert(
        id: 'popup_${DateTime.now().millisecondsSinceEpoch}',
        routeTarget: '/home',
        categoryTitle: title,
        title: title,
        body: body,
        remainingWird: remainingCount,
        allowLater: true,
      ),
      _config,
    );

    try {
      await _overlayChannel.invokeMethod('showFloatingDhikr', {
        'title': title,
        'body': body,
        'remainingCount': remainingCount,
        'shape': _notificationShape,
        'colorPreset': _notificationColorPreset,
        'position': _notificationPosition,
        'soundEnabled': _soundEnabled,
        'vibrationEnabled': _vibrationEnabled,
      });
    } catch (_) {}
  }

  void _openAdhkarSection(int sectionIndex) {
    setState(() {
      _adhkarSectionIndex = sectionIndex;
      _currentIndex = 1;
    });
  }

  void _openQiblaSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.82,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const Expanded(child: QiblaCompassTab()),
            ],
          ),
        ),
      ),
    );
  }

  ThemeData _buildEffectiveTheme(BuildContext context) {
    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final bool useDark =
        _themeMode == 'dark' || (_themeMode == 'system' && platformDark);

    final base = useDark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);
    final primary = useDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color bg =
        useDark ? const Color(0xFF0B1310) : const Color(0xFFF6FAF8);
    final card = useDark ? AppColors.darkCard : AppColors.lightCard;
    final text = useDark ? AppColors.darkText : AppColors.lightText;

    TextStyle resolveStyle(TextStyle? s) {
      final baseSize = (s?.fontSize ?? 14) * _appFontScale;
      switch (_fontFamily) {
        case 'Amiri':
          return GoogleFonts.amiri(
            textStyle: s,
            fontSize: baseSize,
            color: s?.color ?? text,
          );
        case 'Tajawal':
          return GoogleFonts.tajawal(
            textStyle: s,
            fontSize: baseSize,
            color: s?.color ?? text,
          );
        default:
          return GoogleFonts.cairo(
            textStyle: s,
            fontSize: baseSize,
            color: s?.color ?? text,
          );
      }
    }

    final textTheme = base.textTheme.copyWith(
      bodyLarge: resolveStyle(base.textTheme.bodyLarge),
      bodyMedium: resolveStyle(base.textTheme.bodyMedium),
      bodySmall: resolveStyle(base.textTheme.bodySmall),
      titleLarge: resolveStyle(base.textTheme.titleLarge),
      titleMedium: resolveStyle(base.textTheme.titleMedium),
      titleSmall: resolveStyle(base.textTheme.titleSmall),
      labelLarge: resolveStyle(base.textTheme.labelLarge),
    );

    return base.copyWith(
      scaffoldBackgroundColor: bg,
      cardColor: card,
      colorScheme: base.colorScheme.copyWith(
        primary: primary,
        secondary: useDark ? AppColors.darkGold : AppColors.warmGold,
        surface: card,
      ),
      textTheme: textTheme,
    );
  }

  Color _notifBgColor(String preset, bool isDark) {
    switch (preset) {
      case 'emerald':
        return const Color(0xFF065F46);
      case 'gold':
        return const Color(0xFF78350F);
      case 'night':
        return const Color(0xFF0F172A);
      case 'neon_white':
      default:
        return isDark ? const Color(0xFF1E293B) : Colors.white;
    }
  }

  double _notifSizeScale() {
    switch (_notificationSize) {
      case 'small':
        return 0.85;
      case 'large':
        return 1.15;
      case 'medium':
      default:
        return 1.0;
    }
  }

  Future<void> _triggerAdhanSimulation({
    String prayerName = 'المغرب',
    String timeText = '05:36 م',
  }) async {
    await AdhanNotificationController.triggerAdhanAlert(
      prayerName: prayerName,
      scheduledTimeLabel: timeText,
    );
  }

  Color _notifNeonBorder(String preset) {
    switch (preset) {
      case 'emerald':
        return const Color(0xFF34D399);
      case 'gold':
        return const Color(0xFFFBBF24);
      case 'night':
        return const Color(0xFF38BDF8);
      case 'neon_white':
      default:
        return const Color(0xFF00E5FF);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTheme = _buildEffectiveTheme(context);
    final bool isDark = effectiveTheme.brightness == Brightness.dark;
    final Color primary = effectiveTheme.colorScheme.primary;
    final Color cardColor = effectiveTheme.cardColor;
    final Color bgColor = effectiveTheme.scaffoldBackgroundColor;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;

    final List<Widget> tabs = [
      TodayDashboardTab(
        config: _config,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        fontFamily: _fontFamily,
        showOrnamentation: _showOrnamentation,
        totalTasbihCount: _totalTasbihCount,
        completedDhikrCount: _completedDhikrCount,
        onOpenAdhkarSection: _openAdhkarSection,
        onOpenTasbih: () => setState(() => _currentIndex = 2),
        onOpenAlerts: () => setState(() => _currentIndex = 3),
        onOpenQibla: _openQiblaSheet,
      ),
      AdhkarLibraryTab(
        config: _config,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        fontFamily: _fontFamily,
        initialCategoryIndex: _adhkarSectionIndex,
        onDhikrCompleted: _recordDhikrCompletion,
        onTriggerFloatingNotification: _triggerFloatingAdhkarPopup,
      ),
      TasbihTab(
        config: _config,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        fontFamily: _fontFamily,
        onCountChanged: (newTotal) {
          if (mounted) setState(() => _totalTasbihCount = newTotal);
        },
      ),
      AlertsAndWirdTab(
        config: _config,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        fontFamily: _fontFamily,
        periodicIntervalMinutes: _periodicIntervalMinutes,
        notificationColorPreset: _notificationColorPreset,
        notificationPosition: _notificationPosition,
        notificationShape: _notificationShape,
        notificationSize: _notificationSize,
        soundEnabled: _soundEnabled,
        vibrationEnabled: _vibrationEnabled,
        onUpdateAlertSettings: ({
          int? intervalMinutes,
          String? colorPreset,
          String? position,
          String? shape,
          String? size,
          bool? sound,
          bool? vibration,
        }) async {
          setState(() {
            if (intervalMinutes != null) {
              _periodicIntervalMinutes = intervalMinutes;
            }
            if (colorPreset != null) _notificationColorPreset = colorPreset;
            if (position != null) _notificationPosition = position;
            if (shape != null) _notificationShape = shape;
            if (size != null) _notificationSize = size;
            if (sound != null) _soundEnabled = sound;
            if (vibration != null) _vibrationEnabled = vibration;
          });
          await _persistPrefs();
        },
        onSimulateNotification: () {
          const samplePhrase =
              'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
          _showSimulatedDhikrBanner(
            title: 'ذكر محاكاة',
            dhikrPhrase: samplePhrase,
            remainingCount: 3,
          );
        },
        onTriggerAdhanSimulation: () => _triggerAdhanSimulation(
          prayerName: 'المغرب',
          timeText: '05:36 م',
        ),
        onRequestOverlayPermission: _requestOverlayPermission,
        onTriggerFloatingNotification: _triggerFloatingAdhkarPopup,
        onOpenAdhkar: () => setState(() => _currentIndex = 1),
      ),
      MoreSettingsHubTab(
        config: _config,
        themeMode: _themeMode,
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        showOrnamentation: _showOrnamentation,
        onChangeAppearance: ({
          String? themeMode,
          String? fontFamily,
          double? appFontScale,
          double? largeTextScale,
          double? smallTextScale,
          bool? showOrnamentation,
        }) async {
          setState(() {
            if (themeMode != null) _themeMode = themeMode;
            if (fontFamily != null) _fontFamily = fontFamily;
            if (appFontScale != null) _appFontScale = appFontScale;
            if (largeTextScale != null) _largeTextScale = largeTextScale;
            if (smallTextScale != null) _smallTextScale = smallTextScale;
            if (showOrnamentation != null) {
              _showOrnamentation = showOrnamentation;
            }
          });
          await _persistPrefs();
        },
        onRequestOverlayPermission: _requestOverlayPermission,
        onOpenFullSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ).then((_) => _loadStatsAndConfig());
        },
        onOpenQibla: _openQiblaSheet,
      ),
    ];

    final sim = _simulatedNotification;
    final simPos = (sim?['position'] as String?) ?? _notificationPosition;
    final simShape = (sim?['shape'] as String?) ?? _notificationShape;
    final simPreset =
        (sim?['colorPreset'] as String?) ?? _notificationColorPreset;
    final simBg = _notifBgColor(simPreset, isDark);
    final simNeon = _notifNeonBorder(simPreset);
    final simTextColor =
        (simPreset == 'neon_white' && !isDark) ? textColor : Colors.white;

    return Theme(
      data: effectiveTheme,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: isDark ? AppColors.darkCard : primary,
            foregroundColor: Colors.white,
            title: Text(
              'أذكاري — الأذكار والورد والقبلة',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.w700,
                fontSize: 18 * _appFontScale * _largeTextScale,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'صلاحية الظهور فوق التطبيقات',
                icon: const Icon(Icons.layers_rounded),
                onPressed: _requestOverlayPermission,
              ),
              IconButton(
                tooltip: 'اتجاه القبلة',
                icon: const Icon(Icons.explore_outlined),
                onPressed: _openQiblaSheet,
              ),
            ],
          ),
          body: Stack(
            children: [
              IndexedStack(
                index: _currentIndex,
                children: tabs,
              ),
              if (sim != null)
                Positioned(
                  top: simPos == 'bottom' ? null : (simPos == 'center' ? null : 14),
                  bottom: simPos == 'bottom' ? 16 : null,
                  left: 14,
                  right: 14,
                  child: Center(
                    child: Transform.scale(
                      scale: _notifSizeScale(),
                      child: Container(
                        width: simShape == 'circle_badge' ? 176 : double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: simShape == 'circle_badge' ? 18 : 14,
                        ),
                        decoration: BoxDecoration(
                          color: simBg,
                          borderRadius: BorderRadius.circular(
                            simShape == 'circle_badge'
                                ? 999
                                : (simShape == 'cylindrical_neon' ? 32 : 18),
                          ),
                          border: Border.all(color: simNeon, width: 2.2),
                          boxShadow: [
                            BoxShadow(
                              color: simNeon.withOpacity(0.38),
                              blurRadius: 16,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    sim['title'].toString(),
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12 * _appFontScale,
                                      fontWeight: FontWeight.bold,
                                      color: simNeon,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    sim['phrase'].toString(),
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.amiri(
                                      fontSize:
                                          19 * _appFontScale * _largeTextScale,
                                      fontWeight: FontWeight.bold,
                                      color: simTextColor,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close,
                                  color: simTextColor, size: 18),
                              onPressed: () =>
                                  setState(() => _simulatedNotification = null),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (_activeAdhanAlert != null)
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: AdhanBannerCard(
                    alert: _activeAdhanAlert!,
                    config: _config,
                    onDismissOnly: () async {
                      await AdhanNotificationController.dismissActiveAlert(
                        stopAudio: true,
                      );
                    },
                    onDisablePrayer: () async {
                      await AdhanNotificationController
                          .disableThisPrayerFromAlert(
                        _activeAdhanAlert!.prayerName,
                      );
                    },
                    onOpenTasbihOrDhikr: () async {
                      await AdhanNotificationController.dismissActiveAlert(
                        stopAudio: true,
                      );
                      if (mounted) {
                        setState(() {
                          _adhkarSectionIndex = 2;
                          _currentIndex = 1;
                        });
                      }
                    },
                  ),
                ),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            type: BottomNavigationBarType.fixed,
            backgroundColor: cardColor,
            selectedItemColor: isDark ? AppColors.darkPrimary : primary,
            unselectedItemColor:
                isDark ? AppColors.darkSubtext : AppColors.lightSubtext,
            selectedLabelStyle: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              fontSize: 11.5 * _appFontScale * _smallTextScale,
            ),
            unselectedLabelStyle: GoogleFonts.cairo(
              fontSize: 11 * _appFontScale * _smallTextScale,
            ),
            onTap: (idx) => setState(() => _currentIndex = idx),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_outlined),
                activeIcon: Icon(Icons.home_rounded),
                label: 'اليوم',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.menu_book_outlined),
                activeIcon: Icon(Icons.menu_book_rounded),
                label: 'الأذكار',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.fingerprint),
                activeIcon: Icon(Icons.fingerprint),
                label: 'المسبحة',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.notifications_outlined),
                activeIcon: Icon(Icons.notifications_rounded),
                label: 'التنبيهات',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.grid_view_outlined),
                activeIcon: Icon(Icons.grid_view_rounded),
                label: 'المزيد',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TodayDashboardTab extends StatefulWidget {
  final AzkariSettingsConfig config;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final String fontFamily;
  final bool showOrnamentation;
  final int totalTasbihCount;
  final int completedDhikrCount;
  final void Function(int sectionIndex) onOpenAdhkarSection;
  final VoidCallback onOpenTasbih;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenQibla;

  const TodayDashboardTab({
    super.key,
    required this.config,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.fontFamily,
    required this.showOrnamentation,
    required this.totalTasbihCount,
    required this.completedDhikrCount,
    required this.onOpenAdhkarSection,
    required this.onOpenTasbih,
    required this.onOpenAlerts,
    required this.onOpenQibla,
  });

  @override
  State<TodayDashboardTab> createState() => _TodayDashboardTabState();
}

class _TodayDashboardTabState extends State<TodayDashboardTab> {
  String _locationLabel = 'جارٍ تحديد الموقع...';
  Map<String, String> _prayerTimes = {
    'الفجر': '05:05 ص',
    'الشروق': '06:22 ص',
    'الظهر': '12:02 م',
    'العصر': '03:15 م',
    'المغرب': '05:36 م',
    'العشاء': '06:55 م',
  };

  static const List> _fallbackStories = [
    {
      'title': 'الاستغفار ومفاتيح الرزق',
      'body':
          'قال تعالى: (فَقُلْتُ اسْتَغْفِرُوا رَبَّكُمْ إِنَّهُ كَانَ غَفَّارًا * يُرْسِلِ السَّمَاءَ عَلَيْكُمْ مِدْرَارًا).',
      'lesson': 'داوم على الاستغفار في كل حال تجد فرجاً وطمأنينة.',
      'badge': 'حكمة قرآنية',
    },
    {
      'title': 'الذكر حياة للقلب',
      'body':
          'مَثَلُ الَّذِي يَذْكُرُ رَبَّهُ وَالَّذِي لَا يَذْكُرُهُ مَثَلُ الْحَيِّ وَالْمَيِّتِ.',
      'lesson': 'اجعل لسانك رطباً بذكر الله في الصباح والمساء.',
      'badge': 'حديث شريف',
    },
    {
      'title': 'الصلاة على النبي ﷺ',
      'body':
          'من صلى على النبي ﷺ صلاةً واحدة صلى الله عليه بها عشراً.',
      'lesson': 'أكثر من الصلاة والسلام على رسول الله ﷺ خاصة يوم الجمعة.',
      'badge': 'فضل وسنة',
    },
  ];

  @override
  void initState() {
    super.initState();
    _detectLocationAndPrayers();
  }

  Future<void> _detectLocationAndPrayers() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() => _locationLabel = 'توقيت افتراضي (فعّل GPS لموقعك)');
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() => _locationLabel = 'توقيت افتراضي (صلاحية الموقع مقيدة)');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );
      final computed = _computeApproximatePrayers(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _locationLabel =
            'موقعك (${pos.latitude.toStringAsFixed(2)}°، ${pos.longitude.toStringAsFixed(2)}°)';
        _prayerTimes = computed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _locationLabel = 'توقيت تقريبي حسب المنطقة الزمنية');
    }
  }

  Map<String, String> _computeApproximatePrayers(double lat, double lng) {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final decl = 23.44 * math.sin((2 * math.pi / 365.0) * (dayOfYear - 81));
    final latRad = lat * math.pi / 180.0;
    final declRad = decl * math.pi / 180.0;

    double cosHa = (math.cos(90.833 * math.pi / 180.0) -
            math.sin(latRad) * math.sin(declRad)) /
        (math.cos(latRad) * math.cos(declRad));
    cosHa = cosHa.clamp(-1.0, 1.0);
    final halfDayHours = (math.acos(cosHa) * 180.0 / math.pi) / 15.0;

    final tzOffsetHours = now.timeZoneOffset.inMinutes / 60.0;
    final solarNoon = 12.0 + tzOffsetHours - (lng / 15.0);

    final sunrise = solarNoon - halfDayHours;
    final sunset = solarNoon + halfDayHours;
    final fajr = sunrise - 1.35;
    final asr = solarNoon + (halfDayHours * 0.58);
    final isha = sunset + 1.35;

    String fmt(double h) {
      final normalized = ((h % 24.0) + 24.0) % 24.0;
      int hour24 = normalized.floor();
      int minute = ((normalized - hour24) * 60.0).round();
      if (minute == 60) {
        minute = 0;
        hour24 = (hour24 + 1) % 24;
      }
      final period = hour24 >= 12 ? 'م' : 'ص';
      int hour12 = hour24 % 12;
      if (hour12 == 0) hour12 = 12;
      return '${hour12.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
    }

    return {
      'الفجر': fmt(fajr),
      'الشروق': fmt(sunrise),
      'الظهر': fmt(solarNoon),
      'العصر': fmt(asr),
      'المغرب': fmt(sunset),
      'العشاء': fmt(isha),
    };
  }

  Map<String, String> _getHijriAndOccasion(DateTime date) {
    String formattedHijri = '';
    try {
      final hijriDate = DateUtils.dateOnly(date);
      final jd = _gregorianToJulianDay(
        hijriDate.year,
        hijriDate.month,
        hijriDate.day,
      );
      final h = _julianDayToHijri(jd);
      const months = [
        'محرم',
        'صفر',
        'ربيع الأول',
        'ربيع الآخر',
        'جمادى الأولى',
        'جمادى الآخرة',
        'رجب',
        'شعبان',
        'رمضان',
        'شوال',
        'ذو القعدة',
        'ذو الحجة',
      ];
      final mName = (h.$2 >= 1 && h.$2 <= 12) ? months[h.$2 - 1] : '';
      formattedHijri = '${h.$3} $mName ${h.$1} هـ';

      String occasion = '';
      if (date.weekday == DateTime.friday) {
        occasion =
            'يوم الجمعة المبارك — لا تنسَ سورة الكهف والإكثار من الصلاة على النبي ﷺ';
      }
      if (h.$2 == 9) {
        occasion = occasion.isEmpty
            ? 'شهر رمضان المبارك — شهر القرآن والرحمة والمغفرة'
            : '$occasion • شهر رمضان المبارك';
      } else if (h.$2 == 1 && h.$3 == 10) {
        occasion = 'يوم عاشوراء المبارك';
      } else if (h.$2 == 10 && h.$3 == 1) {
        occasion = 'عيد الفطر المبارك';
      } else if (h.$2 == 12 && h.$3 == 9) {
        occasion = 'يوم عرفة المبارك';
      } else if (h.$2 == 12 && h.$3 == 10) {
        occasion = 'عيد الأضحى المبارك';
      } else if (h.$2 == 1 && h.$3 == 1) {
        occasion = 'رأس السنة الهجرية المباركة';
      }

      return {'hijri': formattedHijri, 'occasion': occasion};
    } catch (_) {
      return {'hijri': 'التاريخ الهجري', 'occasion': ''};
    }
  }

  int _gregorianToJulianDay(int y, int m, int d) {
    final a = ((14 - m) / 12).floor();
    final year = y + 4800 - a;
    final month = m + 12 * a - 3;
    return d +
        ((153 * month + 2) / 5).floor() +
        365 * year +
        (year / 4).floor() -
        (year / 100).floor() +
        (year / 400).floor() -
        32045;
  }

  (int, int, int) _julianDayToHijri(int jd) {
    final l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    final remL = l - 10631 * n + 354;
    final j = (((10985 - remL) / 5316).floor()) *
            (((50 * remL) / 17719).floor()) +
        ((remL / 5670).floor()) * (((43 * remL) / 15238).floor());
    final nextL = remL -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final month = ((24 * nextL) / 709).floor();
    final day = nextL - ((709 * month) / 24).floor();
    final year = 30 * n + j - 30;
    return (year, month, day);
  }

  Map<String, String> _getDailyStory(DateTime now) {
    final epochDays = DateUtils.dateOnly(now).millisecondsSinceEpoch ~/
        const Duration(days: 1).inMilliseconds;
    return _fallbackStories[epochDays % _fallbackStories.length];
  }

  TextStyle _styledText(
    double baseSize, {
    FontWeight weight = FontWeight.normal,
    Color? color,
    double? height,
  }) {
    final s = baseSize * widget.appFontScale;
    switch (widget.fontFamily) {
      case 'Amiri':
        return GoogleFonts.amiri(
          fontSize: s,
          fontWeight: weight,
          color: color,
          height: height,
        );
      case 'Tajawal':
        return GoogleFonts.tajawal(
          fontSize: s,
          fontWeight: weight,
          color: color,
          height: height,
        );
      default:
        return GoogleFonts.cairo(
          fontSize: s,
          fontWeight: weight,
          color: color,
          height: height,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final bool isMorning = now.hour >= 3 && now.hour < 15;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double largeScale = widget.largeTextScale;
    final double smallScale = widget.smallTextScale;
    final hijriInfo = _getHijriAndOccasion(now);
    final dailyStory = _getDailyStory(now);

    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    const quickSections = [
      ('أذكار الصباح', Icons.wb_sunny_outlined, 0),
      ('أذكار المساء', Icons.nights_stay_outlined, 1),
      ('الأدعية المأثورة', Icons.auto_awesome_outlined, 2),
      ('دعاء السفر', Icons.flight_takeoff_rounded, 3),
      ('دعاء الاستخارة', Icons.star_outline_rounded, 4),
      ('أذكار الجمعة', Icons.mosque_outlined, 5),
      ('الرقية الشرعية', Icons.shield_outlined, 6),
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isMorning
                  ? [primary, gold.withOpacity(0.85)]
                  : [const Color(0xFF134E4A), const Color(0xFF1E293B)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(22),
            border: widget.showOrnamentation
                ? Border.all(color: Colors.white.withOpacity(0.32), width: 1.4)
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isMorning ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMorning
                          ? 'صباح الخير والبركة'
                          : 'مساء النور والسكينة',
                      style: _styledText(
                        20 * largeScale,
                        weight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                      style: GoogleFonts.amiri(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 18 * widget.appFontScale * largeScale,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.access_time_filled_rounded, color: primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مواقيت الصلوات اليوم',
                            style: _styledText(
                              15.5 * largeScale,
                              weight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          Text(
                            '${hijriInfo['hijri'] ?? ''} • $_locationLabel',
                            style: _styledText(
                              11.5 * smallScale,
                              color: subtextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'تحديث الموقع والمواقيت',
                      icon: Icon(Icons.refresh_rounded, color: primary),
                      onPressed: _detectLocationAndPrayers,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.55,
                  children: _prayerTimes.entries.map((entry) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.05)
                            : AppColors.softEmerald,
                        borderRadius: BorderRadius.circular(14),
                        border: widget.showOrnamentation
                            ? Border.all(color: primary.withOpacity(0.2))
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            entry.key,
                            style: _styledText(
                              13 * smallScale,
                              weight: FontWeight.bold,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.value,
                            style: _styledText(
                              13 * smallScale,
                              weight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'الأذكار والأدعية المأثورة والأقسام',
          style: _styledText(
            16 * largeScale,
            weight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: quickSections.map((sec) {
            final secWidth = (MediaQuery.of(context).size.width - 44) / 2;
            return SizedBox(
              width: secWidth,
              child: Material(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => widget.onOpenAdhkarSection(sec.$3),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                      horizontal: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(sec.$2, color: primary, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            sec.$1,
                            style: _styledText(
                              13 * smallScale,
                              weight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _quickActionTile(
                title: 'المسبحة',
                icon: Icons.fingerprint,
                color: gold,
                cardColor: cardColor,
                textColor: textColor,
                scale: smallScale,
                onTap: widget.onOpenTasbih,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _quickActionTile(
                title: 'الورد والتنبيهات',
                icon: Icons.notifications_active_outlined,
                color: gold,
                cardColor: cardColor,
                textColor: textColor,
                scale: smallScale,
                onTap: widget.onOpenAlerts,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _quickActionTile(
                title: 'القبلة',
                icon: Icons.explore_outlined,
                color: primary,
                cardColor: cardColor,
                textColor: textColor,
                scale: smallScale,
                onTap: widget.onOpenQibla,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'قصة وحكمة اليوم',
              style: _styledText(
                16 * largeScale,
                weight: FontWeight.bold,
                color: textColor,
              ),
            ),
            Text(
              dailyStory['badge'] ?? 'حكمة اليوم',
              style: _styledText(
                13 * smallScale,
                weight: FontWeight.bold,
                color: primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  dailyStory['title'] ?? '',
                  style: _styledText(
                    17 * largeScale,
                    weight: FontWeight.bold,
                    color: gold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dailyStory['body'] ?? '',
                  style: _styledText(
                    14 * largeScale,
                    color: textColor,
                    height: 1.65,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'حكمة وفائدة: ${dailyStory['lesson'] ?? ''}',
                  style: _styledText(
                    13 * smallScale,
                    weight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _quickActionTile({
    required String title,
    required IconData icon,
    required Color color,
    required Color cardColor,
    required Color textColor,
    required double scale,
    required VoidCallback onTap,
  }) {
    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: _styledText(
                  12.5 * scale,
                  weight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
