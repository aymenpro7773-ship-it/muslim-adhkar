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
import '../data/adhkar/adhkar_bundle.dart' as bundle_mod;
import '../data/adhkar/after_prayer_adhkar.dart' as after_prayer_mod;
import '../data/adhkar/evening_adhkar.dart' as evening_mod;
import '../data/adhkar/istikhara_adhkar.dart' as istikhara_mod;
import '../data/adhkar/kahf_friday_adhkar.dart' as friday_mod;
import '../data/adhkar/maathura_supplications.dart' as maathura_mod;
import '../data/adhkar/morning_adhkar.dart' as morning_mod;
import '../data/adhkar/ruqyah_adhkar.dart' as ruqyah_mod;
import '../data/adhkar/adhkar_my_notifications.dart' as notif_mod;
import '../data/adhkar/stories_data.dart' as stories_mod;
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

  // حالة المظهر والخطوط والتكبير المتزامنة عبر كامل التطبيق
  String _themeMode = 'system';
  String _fontFamily = 'Cairo';
  double _appFontScale = 1.0;
  double _largeTextScale = 1.05;
  double _smallTextScale = 0.95;
  bool _showOrnamentation = true;

  // إعدادات الإشعارات (بالدقائق ومضاعفات 5 دقائق + الشكل واللون والمكان والحجم)
  int _periodicIntervalMinutes = 30;
  String _notificationColorPreset = 'neon_white';
  String _notificationPosition = 'top';
  String _notificationShape = 'cylindrical_neon';
  String _notificationSize = 'medium'; // 'small' | 'medium' | 'large'
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  // محاكاة إشعار داخل التطبيق تظهر فيها كلمة الذكر الفعلية (وليس كلمة "الذكر" مع الوقت)
  Map<String, dynamic>? _simulatedNotification;
  Timer? _simTimer;

  AzkariSettingsConfig _config = const AzkariSettingsConfig();
  StreamSubscription<AzkariSettingsConfig>? _settingsSub;
  StreamSubscription<AdhanAlertPayload?>? _adhanAlertSub;
  AdhanAlertPayload? _activeAdhanAlert;
  StreamSubscription<ActiveDhikrAlert?>? _dhikrAlertSub;
  ActiveDhikrAlert? _activeDhikrAlert;

  @override
  void initState() {
    super.initState();
    _loadStatsAndConfig();
    _activeAdhanAlert = AdhanNotificationController.currentAlert;
    _adhanAlertSub = AdhanNotificationController.activeAlertStream.listen((alert) {
      if (!mounted) return;
      setState(() => _activeAdhanAlert = alert);
    });
    _activeDhikrAlert = NotificationService.currentAlert;
    _dhikrAlertSub = NotificationService.activeAlertStream.listen((alert) {
      if (!mounted) return;
      setState(() => _activeDhikrAlert = alert);
    });
    AdhanNotificationController.startBackgroundWatch(
      loadPrayerTimesFn: () => AzkariHubService.loadPrayerTimes(),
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
    _dhikrAlertSub?.cancel();
    super.dispose();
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
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) {
          _themeMode = (map['themeMode'] as String?) ?? _themeMode;
          _fontFamily = (map['fontFamily'] as String?) ?? _fontFamily;
          _appFontScale = ((map['appFontScale'] as num?) ?? _appFontScale).toDouble();
          _largeTextScale =
              ((map['largeTextScale'] as num?) ?? _largeTextScale).toDouble();
          _smallTextScale =
              ((map['smallTextScale'] as num?) ?? _smallTextScale).toDouble();
          _showOrnamentation =
              (map['showOrnamentation'] as bool?) ?? _showOrnamentation;
          _periodicIntervalMinutes =
              (map['periodicIntervalMinutes'] as int?) ?? _periodicIntervalMinutes;
          _notificationColorPreset =
              (map['notificationColorPreset'] as String?) ??
                  _notificationColorPreset;
          _notificationPosition =
              (map['notificationPosition'] as String?) ?? _notificationPosition;
          _notificationShape =
              (map['notificationShape'] as String?) ?? _notificationShape;
          _notificationSize =
              (map['notificationSize'] as String?) ?? _notificationSize;
          _soundEnabled = (map['soundEnabled'] as bool?) ?? _soundEnabled;
          _vibrationEnabled =
              (map['vibrationEnabled'] as bool?) ?? _vibrationEnabled;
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
    final payload = {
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
      _simulatedNotification = {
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
    final bool useDark = _themeMode == 'dark' ||
        (_themeMode == 'system' && platformDark);

    final base = useDark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);
    final primary = useDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final dynamic appColorsDyn = AppColors;
    final Color bg = useDark
        ? ((() {
            try {
              return appColorsDyn.darkBackground as Color;
            } catch (_) {
              try {
                return appColorsDyn.darkBg as Color;
              } catch (_) {
                return const Color(0xFF0B1310);
              }
            }
          })())
        : ((() {
            try {
              return appColorsDyn.lightBackground as Color;
            } catch (_) {
              try {
                return appColorsDyn.lightBg as Color;
              } catch (_) {
                return const Color(0xFFF6FAF8);
              }
            }
          })());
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
    final reward = AdhanAudioRegistry.prayerVirtueAndReward[prayerName] ??
        'حَيَّ عَلَى الصَّلَاةِ • حَيَّ عَلَى الْفَلَاحِ.';
    final sunnah = AdhanAudioRegistry.postPrayerSunnahDhikr[prayerName] ??
        'أَسْتَغْفِرُ اللَّهَ • سُبْحَانَ اللَّهِ • الْحَمْدُ لِلَّهِ • اللَّهُ أَكْبَرُ.';
    final audioAllowed = await AdhanNotificationController.isAdhanAudioEnabled();

    if (mounted) {
      setState(() {
        _activeAdhanAlert = AdhanAlertPayload(
          id: 'sim_adhan_${DateTime.now().millisecondsSinceEpoch}',
          prayerName: prayerName,
          scheduledTimeLabel: timeText,
          rewardText: reward,
          sunnahDhikrText: sunnah,
          playAudio: audioAllowed,
        );
      });
    }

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
                                      fontSize: 19 * _appFontScale * _largeTextScale,
                                      fontWeight: FontWeight.bold,
                                      color: simTextColor,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: simTextColor, size: 18),
                              onPressed: () =>
                                  setState(() => _simulatedNotification = null),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (_activeDhikrAlert != null)
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: false,
                    child: StyledDhikrOverlayBanner(
                      alert: _activeDhikrAlert!,
                      config: _config,
                      onDismiss: () => NotificationService.dismissCurrentAlert(),
                      onLater: _activeDhikrAlert!.allowLater
                          ? () => NotificationService.snoozeWirdReminder(minutes: 15)
                          : null,
                      onTapDecrementWird: _activeDhikrAlert!.remainingWird != null
                          ? () async {
                              final next =
                                  await NotificationService.decrementWirdOnTap(
                                openAlertCard: true,
                              );
                              if (mounted) {
                                setState(() {
                                  _activeDhikrAlert = ActiveDhikrAlert(
                                    id: _activeDhikrAlert!.id,
                                    routeTarget: _activeDhikrAlert!.routeTarget,
                                    categoryTitle:
                                        _activeDhikrAlert!.categoryTitle,
                                    title: _activeDhikrAlert!.title,
                                    body: _activeDhikrAlert!.body,
                                    remainingWird: next.remainingCount,
                                    targetWird: next.targetCount,
                                    allowLater: _activeDhikrAlert!.allowLater,
                                    dismissOnTap:
                                        _activeDhikrAlert!.dismissOnTap,
                                  );
                                });
                              }
                            }
                          : null,
                      onOpenTarget: () {
                        final target = _activeDhikrAlert!.routeTarget;
                        NotificationService.dismissCurrentAlert();
                        if (target.contains('morning')) {
                          _openAdhkarSection(0);
                        } else if (target.contains('evening')) {
                          _openAdhkarSection(1);
                        } else if (target.contains('wird')) {
                          setState(() => _currentIndex = 3);
                        } else {
                          setState(() => _currentIndex = 1);
                        }
                      },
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

  stories_mod.StoryItem _getDailyStory(DateTime now) {
    final list = stories_mod.storiesDataList;
    if (list.isEmpty) {
      return const stories_mod.StoryItem(
        id: 'fallback',
        title: 'ذكر الله طمأنينة',
        body: 'ألا بذكر الله تطمئن القلوب.',
        lesson: 'اجعل لسانك رطباً بذكر الله.',
      );
    }
    final epochDays = DateUtils.dateOnly(now).millisecondsSinceEpoch ~/
        const Duration(days: 1).inMilliseconds;
    return list[epochDays % list.length];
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
              dailyStory.badge.isNotEmpty
                  ? dailyStory.badge
                  : 'مكتبة (${stories_mod.storiesDataList.length})',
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
                  dailyStory.title,
                  style: _styledText(
                    17 * largeScale,
                    weight: FontWeight.bold,
                    color: gold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dailyStory.body,
                  style: _styledText(
                    14 * largeScale,
                    color: textColor,
                    height: 1.65,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'حكمة وفائدة: ${dailyStory.lesson}',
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

class AdhkarLibraryTab extends StatefulWidget {
  final AzkariSettingsConfig config;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final String fontFamily;
  final int initialCategoryIndex;
  final VoidCallback onDhikrCompleted;
  final Future<void> Function({
    required String title,
    required String body,
    required int remainingCount,
  }) onTriggerFloatingNotification;

  const AdhkarLibraryTab({
    super.key,
    required this.config,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.fontFamily,
    this.initialCategoryIndex = 0,
    required this.onDhikrCompleted,
    required this.onTriggerFloatingNotification,
  });

  @override
  State<AdhkarLibraryTab> createState() => _AdhkarLibraryTabState();
}

class _AdhkarLibraryTabState extends State<AdhkarLibraryTab> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  static const List> _sectionMeta = [
    {
      'name': 'أذكار الصباح',
      'description': 'أذكار يقال بها المسلم بعد الفجر وحتى الزوال لتحصين النفس والبدء بيوم مبارك.',
      'reciter': 'الشيخ مشاري العفاسي',
      'audio': 'audio/morning_adhkar.mp3',
    },
    {
      'name': 'أذكار المساء',
      'description': 'أذكار تقال بعد العصر وحتى النوم لحفظ النفس وطمأنينة القلب وسكينة الليل.',
      'reciter': 'الشيخ مشاري العفاسي',
      'audio': 'audio/evening_adhkar.mp3',
    },
    {
      'name': 'أذكار الجمعة',
      'description': 'سورة الكهف وفضل يوم الجمعة والإكثار من الصلاة على النبي ﷺ.',
      'reciter': 'الشيخ محمد ديوف',
      'audio': 'audio/kahf_dibrov.mp3',
    },
    {
      'name': 'الرقية الشرعية',
      'description': 'آيات وأدعية شرعية مأثورة للتحصين والاستشفاء وطلب العافية بإذن الله.',
      'reciter': 'الشيخ طارق محمد',
      'audio': 'audio/ruqyah.mp3',
    },
    {
      'name': 'أذكار بعد الصلاة',
      'description': 'الأذكار المشروعة عقب الصلوات المكتوبة من استغفار وتسبيح وتهليل.',
      'reciter': 'الشيخ مشاري العفاسي',
      'audio': 'https://server8.mp3quran.net/afs/112.mp3',
    },
    {
      'name': 'الأدعية المأثورة',
      'description': 'جوامع الأدعية المأثورة من القرآن والسنة لخيري الدنيا والآخرة.',
      'reciter': 'الشيخ مشاري العفاسي',
      'audio': 'https://server8.mp3quran.net/afs/002.mp3',
    },
    {
      'name': 'دعاء السفر',
      'description': 'ما يقال عند الركوب والتوجه للسفر وطلب العون والحفظ والعودة بالسلامة.',
      'reciter': 'الشيخ مشاري العفاسي',
      'audio': 'https://server8.mp3quran.net/afs/043.mp3',
    },
    {
      'name': 'دعاء الاستخارة',
      'description': 'دعاء طلب الخيرة من الله في الأمور كلها بعد ركعتي الاستخارة.',
      'reciter': 'الشيخ مشاري العفاسي',
      'audio': 'audio/morning_adhkar.mp3',
    },
    {
      'name': 'أذكاري',
      'description': 'أذكار وأدعية مختارة للتسبيح والاستغفار والسكينة اليومية.',
      'reciter': 'الشيخ مشاري العفاسي',
      'audio': 'https://server8.mp3quran.net/afs/112.mp3',
    },
  ];

  List> _items = [
    {
      'id': 's_m1',
      'category': 'أذكار الصباح',
      'text': 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
      'count': 1,
      'reward': 'من قالها حين يصبح وحين يمسي كان حقاً على الله أن يرضيه',
      'isCustom': false,
    },
    {
      'id': 's_m2',
      'category': 'أذكار الصباح',
      'text': 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      'count': 100,
      'reward': 'حُطَّتْ خَطَايَاهُ وَلَوْ كَانَتْ مِثْلَ زَبَدِ الْبَحْرِ',
      'isCustom': false,
    },
    {
      'id': 's_e1',
      'category': 'أذكار المساء',
      'text': 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
      'count': 1,
      'reward': 'من أذكار المساء المأثورة',
      'isCustom': false,
    },
    {
      'id': 's_ma1',
      'category': 'الأدعية المأثورة',
      'text': 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
      'count': 3,
      'reward': 'من أجمع الأدعية القرآنية المأثورة',
      'isCustom': false,
    },
    {
      'id': 's_tr1',
      'category': 'دعاء السفر',
      'text': 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ',
      'count': 1,
      'reward': 'من سنة النبي ﷺ عند الركوب للسفر',
      'isCustom': false,
    },
    {
      'id': 's_ik1',
      'category': 'دعاء الاستخارة',
      'text': 'اللَّهُمَّ إِنِّي أَسْتَخِيرُكَ بِعِلْمِكَ، وَأَسْتَقْدِرُكَ بِقُدْرَتِكَ، وَأَسْأَلُكَ مِنْ فَضْلِكَ الْعَظِيمِ',
      'count': 1,
      'reward': 'يقال بعد صلاة ركعتي الاستخارة في الأمور المهمة',
      'isCustom': false,
    },
    {
      'id': 's_fr1',
      'category': 'أذكار الجمعة',
      'text': 'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ وَعَلَى آلِهِ وَصَحْبِهِ أَجْمَعِينَ',
      'count': 10,
      'reward': 'يستحب الإكثار من الصلاة على النبي ﷺ يوم الجمعة وليلتها',
      'isCustom': false,
    },
    {
      'id': 's_rq1',
      'category': 'الرقية الشرعية',
      'text': 'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ',
      'count': 3,
      'reward': 'تحصين واستعاذة شرعية مأثورة',
      'isCustom': false,
    },
    {
      'id': 's_af1',
      'category': 'أذكار بعد الصلاة',
      'text': 'أَسْتَغْفِرُ اللَّهَ (ثلاثاً) اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
      'count': 1,
      'reward': 'يقال عقب كل صلاة مكتوبة',
      'isCustom': false,
    },
    {
      'id': 's_sl1',
      'category': 'أذكار النوم',
      'text': 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
      'count': 1,
      'reward': 'يقال عند النوم',
      'isCustom': false,
    },
    {
      'id': 's_wk1',
      'category': 'أذكار الاستيقاظ',
      'text': 'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ',
      'count': 1,
      'reward': 'يقال عند الاستيقاظ من النوم',
      'isCustom': false,
    },
    {
      'id': 's_hm1',
      'category': 'أذكار المنزل والخروج',
      'text': 'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ، وَلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
      'count': 1,
      'reward': 'يقال عند الخروج من المنزل فيكفى ويوقى ويهدى',
      'isCustom': false,
    },
  ];

  late String _selectedCategory;
  String _searchQuery = '';
  String? _playingItemId;
  bool _isPlayingAllSection = false;
  int _playAllQueueIndex = 0;
  List> _activeQueue = [];
  final Map<String, int> _progress = {};

  @override
  void initState() {
    super.initState();
    _hydrateAllSectionsFromFiles();
    final safeIdx =
        widget.initialCategoryIndex.clamp(0, _sectionMeta.length - 1);
    _selectedCategory = _sectionMeta[safeIdx]['name']!;
    _audioPlayer.onPlayerComplete.listen((_) async {
      if (!mounted) return;
      if (_isPlayingAllSection && _activeQueue.isNotEmpty) {
        final nextIdx = _playAllQueueIndex + 1;
        if (nextIdx < _activeQueue.length) {
          _playAllQueueIndex = nextIdx;
          await _playSingleFromQueue(_activeQueue[nextIdx]);
        } else {
          setState(() {
            _isPlayingAllSection = false;
            _playingItemId = null;
          });
        }
      } else {
        setState(() => _playingItemId = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant AdhkarLibraryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategoryIndex != widget.initialCategoryIndex) {
      final safeIdx =
          widget.initialCategoryIndex.clamp(0, _sectionMeta.length - 1);
      setState(() => _selectedCategory = _sectionMeta[safeIdx]['name']!);
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Map<String, String> get _currentSectionMeta {
    return _sectionMeta.firstWhere(
      (m) => m['name'] == _selectedCategory,
      orElse: () => _sectionMeta.first,
    );
  }

  List> _extractNormalizedList(
      dynamic rawSource, String category) {
    final List> result = [];
    if (rawSource == null) return result;

    Iterable<dynamic> iterable = const [];
    if (rawSource is Iterable) {
      iterable = rawSource;
    } else if (rawSource is Map) {
      for (final entry in rawSource.entries) {
        final k = entry.key.toString();
        final v = entry.value;
        if (k == category && v is Iterable) {
          iterable = v;
          break;
        }
        if (v is Iterable) {
          iterable = [...iterable, ...v];
        }
      }
    }

    int idx = 0;
    for (final entry in iterable) {
      idx++;
      if (entry == null) continue;
      if (entry is Map) {
        final text = (entry['text'] ??
                entry['dhikr'] ??
                entry['content'] ??
                entry['arabic'] ??
                entry['title'] ??
                '')
            .toString()
            .trim();
        if (text.isEmpty) continue;
        final countRaw = entry['count'] ??
            entry['repeat'] ??
            entry['targetCount'] ??
            entry['times'] ??
            1;
        final count = countRaw is int
            ? (countRaw < 1 ? 1 : countRaw)
            : (int.tryParse(countRaw.toString()) ?? 1);
        final reward = (entry['reward'] ??
                entry['fadl'] ??
                entry['benefit'] ??
                entry['source'] ??
                entry['note'] ??
                '')
            .toString()
            .trim();
        result.add({
          'id': (entry['id'] ?? '${category}_$idx').toString(),
          'category': category,
          'text': text,
          'count': count < 1 ? 1 : count,
          'reward': reward,
          'audioUrl': (entry['audioUrl'] ?? '').toString().trim(),
          'isCustom': false,
        });
      } else if (entry is String && entry.trim().isNotEmpty) {
        result.add({
          'id': '${category}_str_$idx',
          'category': category,
          'text': entry.trim(),
          'count': 1,
          'reward': '',
          'isCustom': false,
        });
      } else {
        try {
          final dynamic d = entry;
          final text = (d.text ?? d.dhikr ?? d.content ?? d.title ?? '')
              .toString()
              .trim();
          if (text.isEmpty) continue;
          int count = 1;
          try {
            final c = d.count ?? d.repeat ?? d.targetCount ?? d.times;
            if (c is int) {
              count = c < 1 ? 1 : c;
            } else if (c != null) {
              count = int.tryParse(c.toString()) ?? 1;
            }
          } catch (_) {}
          String reward = '';
          try {
            reward = (d.reward ?? d.fadl ?? d.benefit ?? d.source ?? '')
                .toString()
                .trim();
          } catch (_) {}
          String audioUrl = '';
          try {
            audioUrl = (d.audioUrl ?? '').toString().trim();
          } catch (_) {}
          result.add({
            'id': '${category}_obj_$idx',
            'category': category,
            'text': text,
            'count': count < 1 ? 1 : count,
            'reward': reward,
            'audioUrl': audioUrl,
            'isCustom': false,
          });
        } catch (_) {}
      }
    }
    return result;
  }

  List> _loadCategoryFromFile(String category) {
    switch (category) {
      case 'أذكار الصباح':
        return _extractNormalizedList(morning_mod.morningAdhkarList, category);
      case 'أذكار المساء':
        return _extractNormalizedList(evening_mod.eveningAdhkarList, category);
      case 'أذكار الجمعة':
        return _extractNormalizedList(
          friday_mod.kahfFridayAdhkarList,
          category,
        );
      case 'الرقية الشرعية':
        return _extractNormalizedList(ruqyah_mod.ruqyahAdhkarList, category);
      case 'أذكار بعد الصلاة':
        return _extractNormalizedList(
          after_prayer_mod.afterPrayerAdhkarList,
          category,
        );
      case 'الأدعية المأثورة':
        return _extractNormalizedList(
          maathura_mod.maathuraSupplicationsList,
          category,
        );
      case 'دعاء السفر':
        return _extractNormalizedList(travel_mod.travelAdhkarList, category);
      case 'دعاء الاستخارة':
        try {
          final dynamic ikMod = istikhara_mod;
          return _extractNormalizedList(ikMod.istikharaAdhkarList, category);
        } catch (_) {
          return const [];
        }
      case 'أذكاري':
        return _extractNormalizedList(
          notif_mod.myNotificationAdhkarList,
          category,
        );
      default:
        return const [];
    }
  }

  void _hydrateAllSectionsFromFiles() {
    final List> merged = [];
    final loadedCategories = <String>{};

    for (final meta in _sectionMeta) {
      final catName = meta['name']!;
      final fromFile = _loadCategoryFromFile(catName);
      if (fromFile.isNotEmpty) {
        merged.addAll(fromFile);
        loadedCategories.add(catName);
      }
    }

    for (final fallbackItem in _items) {
      final cat = fallbackItem['category'].toString();
      if (!loadedCategories.contains(cat)) {
        merged.add(fallbackItem);
      }
    }

    if (merged.isNotEmpty) {
      _items = merged;
    }
  }

  Future<void> _playSingleFromQueue(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    String source = (item['audioUrl'] ?? '').toString().trim();
    if (source.isEmpty) {
      source = _currentSectionMeta['audio'] ?? 'audio/morning_adhkar.mp3';
    }
    if (source.startsWith('assets/')) {
      source = source.substring('assets/'.length);
    }
    try {
      await _audioPlayer.stop();
      if (!mounted) return;
      setState(() => _playingItemId = id);
      if (source.startsWith('http://') || source.startsWith('https://')) {
        await _audioPlayer.play(UrlSource(source));
      } else {
        await _audioPlayer.play(AssetSource(source));
      }
    } catch (e) {
      final fallbackAsset = _currentSectionMeta['audio'];
      if (fallbackAsset != null &&
          fallbackAsset.isNotEmpty &&
          fallbackAsset != source &&
          !fallbackAsset.startsWith('http')) {
        try {
          await _audioPlayer.play(AssetSource(fallbackAsset));
          return;
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _playingItemId = null;
        _isPlayingAllSection = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تشغيل الصوت: $e')),
      );
    }
  }

  Future<void> _togglePlayAllSection(List> list) async {
    if (_isPlayingAllSection) {
      await _audioPlayer.stop();
      if (!mounted) return;
      setState(() {
        _isPlayingAllSection = false;
        _playingItemId = null;
        _activeQueue = [];
      });
      return;
    }
    if (list.isEmpty) return;
    setState(() {
      _isPlayingAllSection = true;
      _activeQueue = List>.from(list);
      _playAllQueueIndex = 0;
    });
    await _playSingleFromQueue(_activeQueue.first);
  }

  Future<void> _toggleAudioItem(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    if (_playingItemId == id && !_isPlayingAllSection) {
      await _audioPlayer.stop();
      setState(() => _playingItemId = null);
      return;
    }
    setState(() => _isPlayingAllSection = false);
    await _playSingleFromQueue(item);
  }

  Future<void> _incrementDhikr(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    final totalCount = (item['count'] as int?) ?? 1;
    final current = _progress[id] ?? 0;
    if (current < totalCount) {
      final next = current + 1;
      setState(() => _progress[id] = next);
      if (next == totalCount) {
        widget.onDhikrCompleted();
      }
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate(duration: next == totalCount ? 75 : 22);
        }
      } catch (_) {}
    }
  }

  Future<void> _openAddCustomDialog() async {
    final textCtrl = TextEditingController();
    final rewardCtrl = TextEditingController();
    final countCtrl = TextEditingController(text: '3');
    String category = _selectedCategory;

    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'إضافة ذكر مخصص',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'القسم'),
                  items: _sectionMeta
                      .map((m) => DropdownMenuItem(
                            value: m['name'],
                            child: Text(m['name']!),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) category = val;
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'نص الذكر أو الدعاء'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: countCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'عدد التكرار'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rewardCtrl,
                  decoration: const InputDecoration(labelText: 'الفضل أو الملاحظة'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                final text = textCtrl.text.trim();
                if (text.isEmpty) return;
                final count = int.tryParse(countCtrl.text.trim()) ?? 1;
                final newItem = <String, dynamic>{
                  'id': 'custom_${DateTime.now().millisecondsSinceEpoch}',
                  'category': category,
                  'text': text,
                  'count': count < 1 ? 1 : count,
                  'reward': rewardCtrl.text.trim(),
                  'isCustom': true,
                };
                if (!mounted) return;
                setState(() {
                  _items = [newItem, ..._items];
                  _selectedCategory = category;
                });
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final meta = _currentSectionMeta;
    final filtered = _items.where((item) {
      final cat = item['category'].toString();
      final text = item['text'].toString();
      final reward = item['reward'].toString();
      final matchesCat = cat == _selectedCategory;
      final matchesQuery = _searchQuery.trim().isEmpty ||
          text.contains(_searchQuery.trim()) ||
          reward.contains(_searchQuery.trim());
      return matchesCat && matchesQuery;
    }).toList();

    return Column(
      children: [
        Container(
          color: cardColor,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                style: GoogleFonts.cairo(color: textColor),
                decoration: InputDecoration(
                  hintText: 'ابحث في الأذكار أو الأدعية أو الفضل...',
                  hintStyle: GoogleFonts.cairo(color: subtextColor, fontSize: 13),
                  prefixIcon: Icon(Icons.search, color: primary),
                  suffixIcon: IconButton(
                    tooltip: 'إضافة ذكر مخصص',
                    icon: Icon(Icons.add_circle, color: primary),
                    onPressed: _openAddCustomDialog,
                  ),
                  filled: true,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _sectionMeta.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final cat = _sectionMeta[idx]['name']!;
                    final selected = cat == _selectedCategory;
                    return ChoiceChip(
                      label: Text(
                        cat,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : primary,
                        ),
                      ),
                      selected: selected,
                      selectedColor: primary,
                      backgroundColor: primary.withOpacity(0.12),
                      onSelected: (_) async {
                        await _audioPlayer.stop();
                        setState(() {
                          _selectedCategory = cat;
                          _isPlayingAllSection = false;
                          _playingItemId = null;
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primary.withOpacity(0.22)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.mic_external_on_rounded, color: gold, size: 20),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'القارئ: ${meta['reciter']}',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5 * widget.smallTextScale,
                              color: gold,
                            ),
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                _isPlayingAllSection ? Colors.redAccent : primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          onPressed: () => _togglePlayAllSection(filtered),
                          icon: Icon(
                            _isPlayingAllSection
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                            size: 20,
                          ),
                          label: Text(
                            _isPlayingAllSection ? 'إيقاف الكل' : 'تشغيل الكل',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      meta['description'] ?? '',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5 * widget.smallTextScale,
                        color: textColor,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(
                    'لا توجد أذكار مطابقة في هذا القسم',
                    style: GoogleFonts.cairo(color: subtextColor),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final item = filtered[idx];
                    final id = item['id'].toString();
                    final text = item['text'].toString();
                    final reward = item['reward'].toString();
                    final totalCount = (item['count'] as int?) ?? 1;
                    final isCustom = (item['isCustom'] as bool?) ?? false;
                    final done = _progress[id] ?? 0;
                    final remaining = (totalCount - done).clamp(0, totalCount);
                    final isPlaying = _playingItemId == id;

                    return Card(
                      color: cardColor,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _incrementDhikr(item),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: primary.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'العدد: $done / $totalCount',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: isPlaying ? 'إيقاف الصوت' : 'تشغيل الصوت',
                                    icon: Icon(
                                      isPlaying
                                          ? Icons.stop_circle
                                          : Icons.volume_up_outlined,
                                      color: primary,
                                    ),
                                    onPressed: () => _toggleAudioItem(item),
                                  ),
                                  IconButton(
                                    tooltip: 'إرسال كإشعار منبثق',
                                    icon: Icon(
                                      Icons.layers_outlined,
                                      color: gold,
                                    ),
                                    onPressed: () =>
                                        widget.onTriggerFloatingNotification(
                                      title: item['category'].toString(),
                                      body: text,
                                      remainingCount: remaining,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'مشاركة',
                                    icon: Icon(
                                      Icons.share_outlined,
                                      color: subtextColor,
                                    ),
                                    onPressed: () => Share.share(text),
                                  ),
                                  if (isCustom)
                                    IconButton(
                                      tooltip: 'حذف',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () {
                                        setState(() {
                                          _items = _items
                                              .where((e) => e['id'].toString() != id)
                                              .toList();
                                        });
                                      },
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                text,
                                style: AppTheme.dhikrTextStyle(
                                  context,
                                  0.9 * widget.appFontScale * widget.largeTextScale,
                                ),
                              ),
                              if (reward.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  reward,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12.5 *
                                        widget.appFontScale *
                                        widget.smallTextScale,
                                    color: subtextColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class TasbihTab extends StatefulWidget {
  final AzkariSettingsConfig config;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final String fontFamily;
  final void Function(int newTotal)? onCountChanged;

  const TasbihTab({
    super.key,
    required this.config,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.fontFamily,
    this.onCountChanged,
  });

  @override
  State<TasbihTab> createState() => _TasbihTabState();
}

class _TasbihTabState extends State<TasbihTab> {
  int _count = 0;
  int _target = 33;
  String _currentPhrase = 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';
  List> _wirdPresets = [];

  @override
  void initState() {
    super.initState();
    _loadWirdPresets();
    _restoreCount();
  }

  void _loadWirdPresets() {
    final List> list = [];
    for (final item in wird_mod.initialWirdItems) {
      list.add({
        'text': item.text,
        'title': item.title,
        'count': item.targetCount,
      });
    }
    _wirdPresets = list;
    if (_wirdPresets.isNotEmpty) {
      _currentPhrase = _wirdPresets.first['text'].toString();
      _target = _wirdPresets.first['count'] as int;
    }
  }

  Future<void> _restoreCount() async {
    final savedCount = await AzkariHubService.getTasbihCount();
    final savedPhrase = await AzkariHubService.getTasbihPhrase();
    if (!mounted) return;
    setState(() {
      _count = savedCount;
      if (_wirdPresets.any((e) => e['text'].toString() == savedPhrase)) {
        _currentPhrase = savedPhrase;
      }
    });
  }

  Future<void> _tapTasbih() async {
    final next = await AzkariHubService.incrementTasbih(phrase: _currentPhrase);
    if (!mounted) return;
    setState(() => _count = next);
    widget.onCountChanged?.call(next);

    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        Vibration.vibrate(duration: next % 33 == 0 ? 75 : 18);
      }
    } catch (_) {}
  }

  Future<void> _resetTasbih() async {
    await AzkariHubService.resetTasbih();
    if (!mounted) return;
    setState(() => _count = 0);
    widget.onCountChanged?.call(0);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;

    final int safeTarget = _target <= 0 ? 33 : _target;
    final int cycleCount = _count % safeTarget;
    final double progress = cycleCount / safeTarget;
    const int beadCount = 12;
    final int activeBeads = ((progress) * beadCount).round();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          DropdownButtonFormField<String>(
            value: _currentPhrase,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'اختر الذكر أو الورد من القائمة المنسدلة',
              filled: true,
              fillColor: cardColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: primary.withOpacity(0.35)),
              ),
            ),
            items: _wirdPresets.map((preset) {
              final text = preset['text'].toString();
              final cnt = preset['count'] as int;
              return DropdownMenuItem<String>(
                value: text,
                child: Text(
                  '$text  ($cnt)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(fontSize: 13, color: textColor),
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val == null) return;
              final found = _wirdPresets.firstWhere(
                (e) => e['text'].toString() == val,
                orElse: () => {'count': 33},
              );
              setState(() {
                _currentPhrase = val;
                _target = (found['count'] as int?) ?? 33;
                _count = 0;
              });
            },
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [33, 100, 1000].map((targetOption) {
              final selected = _target == targetOption;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: ChoiceChip(
                  selected: selected,
                  selectedColor: gold,
                  backgroundColor: cardColor,
                  label: Text(
                    'هدف $targetOption',
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.white : textColor,
                    ),
                  ),
                  onSelected: (_) => setState(() => _target = targetOption),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: primary.withOpacity(0.25)),
            ),
            child: Text(
              _currentPhrase,
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 23 * widget.appFontScale * widget.largeTextScale,
                fontWeight: FontWeight.bold,
                color: primary,
                height: 1.6,
              ),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: _tapTasbih,
            child: SizedBox(
              width: 248,
              height: 248,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 224,
                    height: 224,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 9,
                      backgroundColor: primary.withOpacity(0.14),
                      valueColor: AlwaysStoppedAnimation(
                        _count > 0 && _count % 33 == 0 ? gold : primary,
                      ),
                    ),
                  ),
                  ...List.generate(beadCount, (i) {
                    final angle = (2 * math.pi * i / beadCount) - (math.pi / 2);
                    const radius = 112.0;
                    final dx = radius * math.cos(angle);
                    final dy = radius * math.sin(angle);
                    final isLit = i < activeBeads;
                    return Transform.translate(
                      offset: Offset(dx, dy),
                      child: Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isLit ? gold : cardColor,
                          border: Border.all(
                            color: isLit ? gold : primary.withOpacity(0.5),
                            width: 2,
                          ),
                        ),
                      ),
                    );
                  }),
                  Container(
                    width: 168,
                    height: 168,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cardColor,
                      boxShadow: [
                        BoxShadow(
                          color: primary.withOpacity(0.12),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _count.toString().padLeft(2, '0'),
                          style: GoogleFonts.cairo(
                            fontSize: 42 * widget.appFontScale,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        Text(
                          'الدورة: $cycleCount من $_target',
                          style: GoogleFonts.cairo(
                            fontSize: 12.5 * widget.smallTextScale,
                            color: textColor.withOpacity(0.75),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEA580C),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: _resetTasbih,
            icon: const Icon(Icons.refresh),
            label: Text(
              'إعادة تعيين',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class AlertsAndWirdTab extends StatefulWidget {
  final AzkariSettingsConfig config;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final String fontFamily;
  final int periodicIntervalMinutes;
  final String notificationColorPreset;
  final String notificationPosition;
  final String notificationShape;
  final String notificationSize;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final Future<void> Function({
    int? intervalMinutes,
    String? colorPreset,
    String? position,
    String? shape,
    String? size,
    bool? sound,
    bool? vibration,
  }) onUpdateAlertSettings;
  final VoidCallback onSimulateNotification;
  final VoidCallback onTriggerAdhanSimulation;
  final Future<void> Function() onRequestOverlayPermission;
  final Future<void> Function({
    required String title,
    required String body,
    required int remainingCount,
  }) onTriggerFloatingNotification;
  final VoidCallback onOpenAdhkar;

  const AlertsAndWirdTab({
    super.key,
    required this.config,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.fontFamily,
    required this.periodicIntervalMinutes,
    required this.notificationColorPreset,
    required this.notificationPosition,
    required this.notificationShape,
    required this.notificationSize,
    required this.soundEnabled,
    required this.vibrationEnabled,
    required this.onUpdateAlertSettings,
    required this.onSimulateNotification,
    required this.onTriggerAdhanSimulation,
    required this.onRequestOverlayPermission,
    required this.onTriggerFloatingNotification,
    required this.onOpenAdhkar,
  });

  @override
  State<AlertsAndWirdTab> createState() => _AlertsAndWirdTabState();
}

class _AlertsAndWirdTabState extends State<AlertsAndWirdTab> {
  final List<wird_mod.WirdItem> _wirdList =
      List<wird_mod.WirdItem>.from(wird_mod.initialWirdItems);
  WirdCountdownState? _wirdState;
  bool _showMorningFloatingCircle = false;
  bool _showEveningFloatingCircle = false;

  static const List<int> _fiveMinuteMultiples = [
    0,
    5,
    10,
    15,
    20,
    25,
    30,
    45,
    60,
    90,
    120,
  ];

  @override
  void initState() {
    super.initState();
    _initWird();
  }

  Future<void> _initWird() async {
    final st = await NotificationService.ensureWirdCountdownInitialized();
    if (!mounted) return;
    setState(() => _wirdState = st);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final wirdState = _wirdState;
    final safeInterval =
        _fiveMinuteMultiples.contains(widget.periodicIntervalMinutes)
            ? widget.periodicIntervalMinutes
            : 30;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              color: cardColor,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.layers_rounded, color: primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'إذن الظهور فوق التطبيقات (Overlay)',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 15 * widget.largeTextScale,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'فعّل الإذن ليتمكن التطبيق من عرض بطاقات الأذكار والورد المنبثقة فوق الشاشة.',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5 * widget.smallTextScale,
                        color: subtextColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: widget.onRequestOverlayPermission,
                      icon: const Icon(Icons.open_in_new_rounded),
                      label: const Text('تفعيل إذن الظهور فوق التطبيقات'),
                    ),
                  ],
                ),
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
                        Icon(Icons.tune_rounded, color: gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'تخصيص الإشعارات ومحاكاة الظهور',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 15 * widget.largeTextScale,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      value: safeInterval,
                      decoration: const InputDecoration(
                        labelText: 'التكرار الدوري (كل 5 دقائق ومضاعفاتها)',
                        border: OutlineInputBorder(),
                      ),
                      items: _fiveMinuteMultiples
                          .map(
                            (m) => DropdownMenuItem<int>(
                              value: m,
                              child: Text(m == 0 ? 'متوقف' : 'كل $m دقيقة'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          widget.onUpdateAlertSettings(intervalMinutes: v);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: widget.notificationColorPreset,
                            decoration: const InputDecoration(
                              labelText: 'لون الإشعار',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'neon_white',
                                child: Text('أبيض بحواف نيون'),
                              ),
                              DropdownMenuItem(
                                value: 'emerald',
                                child: Text('زمردي'),
                              ),
                              DropdownMenuItem(
                                value: 'gold',
                                child: Text('ذهبي'),
                              ),
                              DropdownMenuItem(
                                value: 'night',
                                child: Text('ليلي'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                widget.onUpdateAlertSettings(colorPreset: v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: widget.notificationPosition,
                            decoration: const InputDecoration(
                              labelText: 'مكان الإشعار',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'top', child: Text('أعلى')),
                              DropdownMenuItem(
                                value: 'center',
                                child: Text('منتصف'),
                              ),
                              DropdownMenuItem(
                                value: 'bottom',
                                child: Text('أسفل'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                widget.onUpdateAlertSettings(position: v);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: widget.notificationShape,
                      decoration: const InputDecoration(
                        labelText: 'شكل الإشعار',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'cylindrical_neon',
                          child: Text('أسطواني بحواف نيون'),
                        ),
                        DropdownMenuItem(
                          value: 'rounded_card',
                          child: Text('بطاقة مستديرة'),
                        ),
                        DropdownMenuItem(
                          value: 'circle_badge',
                          child: Text('دائري مختصر'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          widget.onUpdateAlertSettings(shape: v);
                        }
                      },
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('الصوت'),
                            value: widget.soundEnabled,
                            onChanged: (v) =>
                                widget.onUpdateAlertSettings(sound: v),
                          ),
                        ),
                        Expanded(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('الاهتزاز'),
                            value: widget.vibrationEnabled,
                            onChanged: (v) =>
                                widget.onUpdateAlertSettings(vibration: v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: widget.onSimulateNotification,
                      icon: const Icon(Icons.visibility_rounded),
                      label: Text(
                        'محاكاة ظهور الإشعار الآن',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'حجم الإشعار',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 13 * widget.largeTextScale,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'small', label: Text('صغير')),
                        ButtonSegment(value: 'medium', label: Text('متوسط')),
                        ButtonSegment(value: 'large', label: Text('كبير')),
                      ],
                      selected: {widget.notificationSize},
                      onSelectionChanged: (Set<String> s) {
                        if (s.isEmpty) return;
                        widget.onUpdateAlertSettings(size: s.first);
                      },
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primary,
                        side: BorderSide(color: primary),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: widget.onTriggerAdhanSimulation,
                      icon: const Icon(Icons.mosque_rounded),
                      label: Text(
                        'محاكاة الأذان الآن (تجربة التنبيه)',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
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
                    Text(
                      'الورد اليومي المستقل والعد التنازلي',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5 * widget.largeTextScale,
                        color: textColor,
                      ),
                    ),
                    if (wirdState != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${wirdState.title} • المتبقي: ${wirdState.remainingCount} من ${wirdState.targetCount}',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        wirdState.text,
                        style: GoogleFonts.amiri(fontSize: 19, color: textColor),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () async {
                              final next =
                                  await NotificationService.decrementWirdOnTap(
                                openAlertCard: true,
                              );
                              if (mounted) setState(() => _wirdState = next);
                            },
                            icon: const Icon(Icons.touch_app, size: 18),
                            label: const Text('تسبيحة تناقص (-1)'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await NotificationService.snoozeWirdReminder(
                                minutes: 15,
                              );
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم تأجيل الورد (لاحقاً) 15 دقيقة'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.snooze, size: 18),
                            label: const Text('لاحقاً'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            Card(
              color: cardColor,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      selected: _showMorningFloatingCircle,
                      label: const Text('دائرة أذكار الصباح'),
                      onSelected: (v) =>
                          setState(() => _showMorningFloatingCircle = v),
                    ),
                    FilterChip(
                      selected: _showEveningFloatingCircle,
                      label: const Text('دائرة أذكار المساء'),
                      onSelected: (v) =>
                          setState(() => _showEveningFloatingCircle = v),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_showMorningFloatingCircle)
          Positioned(
            left: 16,
            bottom: 96,
            child: _FloatingDhikrCircleBadge(
              label: 'أذكار\nالصباح',
              color: primary,
              onTap: () {
                setState(() => _showMorningFloatingCircle = false);
                widget.onOpenAdhkar();
              },
              onClose: () => setState(() => _showMorningFloatingCircle = false),
            ),
          ),
        if (_showEveningFloatingCircle)
          Positioned(
            right: 16,
            bottom: 96,
            child: _FloatingDhikrCircleBadge(
              label: 'أذكار\nالمساء',
              color: gold,
              onTap: () {
                setState(() => _showEveningFloatingCircle = false);
                widget.onOpenAdhkar();
              },
              onClose: () => setState(() => _showEveningFloatingCircle = false),
            ),
          ),
      ],
    );
  }
}

class _FloatingDhikrCircleBadge extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback onClose;

  const _FloatingDhikrCircleBadge({
    required this.label,
    required this.color,
    required this.onTap,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.45),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                height: 1.25,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: onClose,
          child: Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF334155),
            ),
            child: const Icon(Icons.close, size: 14, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

class MoreSettingsHubTab extends StatelessWidget {
  final AzkariSettingsConfig config;
  final String themeMode;
  final String fontFamily;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final bool showOrnamentation;
  final Future<void> Function({
    String? themeMode,
    String? fontFamily,
    double? appFontScale,
    double? largeTextScale,
    double? smallTextScale,
    bool? showOrnamentation,
  }) onChangeAppearance;
  final Future<void> Function() onRequestOverlayPermission;
  final VoidCallback onOpenFullSettings;
  final VoidCallback onOpenQibla;

  const MoreSettingsHubTab({
    super.key,
    required this.config,
    required this.themeMode,
    required this.fontFamily,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.showOrnamentation,
    required this.onChangeAppearance,
    required this.onRequestOverlayPermission,
    required this.onOpenFullSettings,
    required this.onOpenQibla,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'المظهر والخطوط والتكبير (تطبيق فوري)',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 15.5 * largeTextScale,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('أبيض (عادي)'),
                      selected: themeMode == 'light',
                      onSelected: (_) =>
                          onChangeAppearance(themeMode: 'light'),
                    ),
                    ChoiceChip(
                      label: const Text('داكن'),
                      selected: themeMode == 'dark',
                      onSelected: (_) =>
                          onChangeAppearance(themeMode: 'dark'),
                    ),
                    ChoiceChip(
                      label: const Text('تلقائي'),
                      selected: themeMode == 'system',
                      onSelected: (_) =>
                          onChangeAppearance(themeMode: 'system'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: fontFamily,
                  decoration: const InputDecoration(
                    labelText: 'نوع الخط',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Cairo', child: Text('كايرو (Cairo)')),
                    DropdownMenuItem(value: 'Amiri', child: Text('أميري (Amiri)')),
                    DropdownMenuItem(value: 'Tajawal', child: Text('تجوال (Tajawal)')),
                  ],
                  onChanged: (v) {
                    if (v != null) onChangeAppearance(fontFamily: v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'حجم الخط العام والتكبير',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                    Text(
                      '${(appFontScale * 100).round()}%',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: appFontScale.clamp(0.8, 1.5),
                  min: 0.8,
                  max: 1.5,
                  onChanged: (v) => onChangeAppearance(appFontScale: v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.layers_rounded, color: primary),
            title: Text(
              'صلاحية الظهور فوق التطبيقات',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            subtitle: Text(
              'فتح إعداد الظهور فوق التطبيقات لتفعيل الإشعارات العائمة',
              style: GoogleFonts.cairo(
                fontSize: 12 * smallTextScale,
                color: subtextColor,
              ),
            ),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: onRequestOverlayPermission,
          ),
        ),
        const SizedBox(height: 10),

        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.palette_outlined, color: primary),
            title: Text(
              'الإعدادات التفصيلية الكاملة',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            subtitle: Text(
              'إعدادات الأذان والأوقات والتخصيص المتقدم',
              style: GoogleFonts.cairo(
                fontSize: 12 * smallTextScale,
                color: subtextColor,
              ),
            ),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: onOpenFullSettings,
          ),
        ),
        const SizedBox(height: 10),

        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.explore_rounded, color: primary),
            title: Text(
              'بوصلة القبلة وتحديد الموقع',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: onOpenQibla,
          ),
        ),
        const SizedBox(height: 10),

        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.share_rounded, color: primary),
            title: Text(
              'مشاركة التطبيق للأجر',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            trailing: const Icon(Icons.share_outlined),
            onTap: () => Share.share(
              'تطبيق أذكاري — للأذكار اليومية، المسبحة، الورد، والقبلة.',
            ),
          ),
        ),
      ],
    );
  }
}

class QiblaCompassTab extends StatefulWidget {
  const QiblaCompassTab({super.key});

  @override
  State<QiblaCompassTab> createState() => _QiblaCompassTabState();
}

class _QiblaCompassTabState extends State<QiblaCompassTab> {
  double? _qiblaBearing;
  String _locationStatus = 'جارٍ تحديد الموقع تلقائياً...';
  bool _loadingLocation = true;

  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  @override
  void initState() {
    super.initState();
    _initAutoQibla();
  }

  Future<void> _initAutoQibla() async {
    setState(() {
      _loadingLocation = true;
      _locationStatus = 'جارٍ التحقق من خدمة الموقع...';
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _loadingLocation = false;
          _locationStatus =
              'يرجى تفعيل خدمة الموقع (GPS) لتحديد القبلة تلقائياً';
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _loadingLocation = false;
          _locationStatus = 'لم يتم منح صلاحية الموقع لتحديد اتجاه القبلة';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final bearing = _calculateQiblaBearing(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _qiblaBearing = bearing;
        _loadingLocation = false;
        _locationStatus =
            'الموقع: (${pos.latitude.toStringAsFixed(3)}°، ${pos.longitude.toStringAsFixed(3)}°)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingLocation = false;
        _locationStatus = 'تعذر تحديد الموقع تلقائياً: $e';
      });
    }
  }

  double _calculateQiblaBearing(double lat, double lng) {
    final lat1 = _degToRad(lat);
    final lng1 = _degToRad(lng);
    final lat2 = _degToRad(_kaabaLat);
    final lng2 = _degToRad(_kaabaLng);

    final dLng = lng2 - lng1;
    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    final brng = _radToDeg(math.atan2(y, x));
    return (brng + 360) % 360;
  }

  double _degToRad(double deg) => deg * math.pi / 180.0;
  double _radToDeg(double rad) => rad * 180.0 / math.pi;

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: primary.withOpacity(0.25)),
            ),
            child: Row(
              children: [
                Icon(Icons.my_location_rounded, color: primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _locationStatus,
                    style: GoogleFonts.cairo(fontSize: 13, color: textColor),
                  ),
                ),
                IconButton(
                  tooltip: 'تحديث الموقع',
                  icon: Icon(Icons.refresh, color: primary),
                  onPressed: _initAutoQibla,
                ),
              ],
            ),
          ),
          const Spacer(),
          if (_loadingLocation)
            const CircularProgressIndicator()
          else
            StreamBuilder<CompassEvent>(
              stream: FlutterCompass.events,
              builder: (_, snapshot) {
                final heading = snapshot.data?.heading;
                if (heading == null || _qiblaBearing == null) {
                  return Text(
                    'مستشعر البوصلة غير متوفر أو بانتظار إشارة المستشعر',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(color: textColor),
                  );
                }

                final qiblaAngle = ((_qiblaBearing! - heading) % 360) *
                    (math.pi / 180.0);

                return Column(
                  children: [
                    Transform.rotate(
                      angle: qiblaAngle,
                      child: Container(
                        width: 236,
                        height: 236,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cardColor,
                          border: Border.all(color: gold, width: 3.5),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withOpacity(0.18),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.mosque_rounded, size: 32, color: gold),
                            const SizedBox(height: 4),
                            Icon(
                              Icons.navigation_rounded,
                              size: 74,
                              color: primary,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'القبلة',
                              style: GoogleFonts.cairo(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'زاوية القبلة: ${_qiblaBearing!.toStringAsFixed(1)}° | اتجاه الجهاز: ${heading.toStringAsFixed(1)}°',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ],
                );
              },
            ),
          const Spacer(),
        ],
      ),
    );
  }
}
