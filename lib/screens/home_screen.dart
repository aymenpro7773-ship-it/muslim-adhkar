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

import '../services/adhan_service.dart';
import '../services/azkari_hub_service.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';

class _HomeDhikrItem {
  final String id;
  final String category;
  final String text;
  final int count;
  final String reward;
  final String audioUrl;

  const _HomeDhikrItem({
    required this.id,
    required this.category,
    required this.text,
    required this.count,
    required this.reward,
    required this.audioUrl,
  });

  factory _HomeDhikrItem.fromJson(Map<String, dynamic> map, int index) {
    return _HomeDhikrItem(
      id: (map['id'] ?? 'dhikr_$index').toString(),
      category: (map['category'] ?? 'أذكار متنوعة').toString(),
      text: (map['text'] ?? '').toString(),
      count: (map['count'] as num?)?.toInt() ?? 1,
      reward: (map['reward'] ?? '').toString(),
      audioUrl: (map['audio_url'] ?? map['audioUrl'] ?? '').toString(),
    );
  }
}

class DailyStoryItem {
  final String title;
  final String body;
  final String fullText;
  final String lesson;
  final String badge;

  const DailyStoryItem({
    required this.title,
    required this.body,
    required this.fullText,
    required this.lesson,
    required this.badge,
  });
}

class IslamicHistoryEvent {
  final String hijriDate;
  final String title;
  final String summary;

  const IslamicHistoryEvent({
    required this.hijriDate,
    required this.title,
    required this.summary,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const MethodChannel _overlayChannel =
      MethodChannel('muslim_adhkar/overlay_channel');
  static const String _prefsKey = 'azkari_user_prefs_v6';
  static const String _firstLaunchOverlayPromptKey =
      'azkari_overlay_prompt_shown_v1';

  int _currentIndex = 0;
  int _adhkarSectionIndex = 0;

  Map<String, int> _stats = const {
    'adhkarCompleted': 0,
    'tasbihCount': 0,
    'wirdCompleted': 0,
    'storiesRead': 0,
    'activeDays': 1,
  };

  String _themeMode = 'system';
  String _fontFamily = 'Cairo';
  double _appFontScale = 1.0;
  double _largeTextScale = 1.05;
  double _smallTextScale = 0.95;
  bool _showOrnamentation = true;

  bool _wirdEnabled = true;
  int _intervalMinutes = 15;
  int _notificationShapeIndex = 0;
  String _notificationPlacement = 'وسط الشاشة';
  String _notificationColorName = 'زمردي';
  double _notificationSizeScale = 1.0;
  bool _notificationDecoration = true;
  bool _simulatingCustomNotification = false;
  String _simulatedDhikrText =
      'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
  Timer? _wirdPeriodicTimer;

  StreamSubscription<AdhanAlertPayload?>? _adhanAlertSub;
  StreamSubscription<List<DailyActivityRecord>>? _historySub;
  AdhanAlertPayload? _activeAdhanAlert;

  static const List<String> _notificationShapes = [
    '1. أسطواني نيون',
    '2. بطاقة مزخرفة',
    '3. شريط مدمج',
    '4. إشعار جانبي',
    '5. نافذة ذكر كاملة',
  ];

  @override
  void initState() {
    super.initState();
    _loadPrefsAndStats();
    _activeAdhanAlert = AdhanNotificationController.currentAlert;
    _adhanAlertSub =
        AdhanNotificationController.activeAlertStream.listen((alert) {
      if (!mounted) return;
      setState(() => _activeAdhanAlert = alert);
    });
    _historySub = AzkariHubService.historyStream.listen((_) {
      _refreshStatsOnly();
    });
    AdhanNotificationController.startBackgroundWatch(
      loadPrayerTimesFn: _loadPrayerSlotsFromService,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _promptOverlayOnInstallIfNeeded();
    });
  }

  @override
  void dispose() {
    _wirdPeriodicTimer?.cancel();
    _adhanAlertSub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }

  void _restartWirdTimer() {
    _wirdPeriodicTimer?.cancel();
    if (!_wirdEnabled) return;
    final mins = _intervalMinutes.clamp(5, 240);
    _wirdPeriodicTimer = Timer.periodic(Duration(minutes: mins), (_) {
      if (!mounted) return;
      _triggerCustomNotificationSimulation(
        customText:
            'تذكير الورد (كل $mins دقيقة): أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ',
      );
    });
  }

  Future<void> _hideLegacyBlackOverlay() async {
    try {
      await _overlayChannel.invokeMethod('hideOverlay');
    } catch (_) {}
    try {
      await _overlayChannel.invokeMethod('stopOverlayService');
    } catch (_) {}
  }

  void _triggerCustomNotificationSimulation({String? customText}) async {
    await _hideLegacyBlackOverlay();
    if (!mounted) return;
    setState(() {
      if (customText != null && customText.trim().isNotEmpty) {
        _simulatedDhikrText = customText.trim();
      }
      _simulatingCustomNotification = true;
    });
  }

  Future<List<PrayerSlot>> _loadPrayerSlotsFromService() async {
    final map = await AzkariHubService.loadPrayerTimes();
    return map.entries
        .map((e) => PrayerSlot(e.key, e.value))
        .toList(growable: false);
  }

  Future<void> _refreshStatsOnly() async {
    final s = await AzkariHubService.getTotalStats();
    final t = await AzkariHubService.getTasbihCount();
    if (!mounted) return;
    final histTasbih = s['tasbihCount'] ?? 0;
    setState(() {
      _stats = {
        ...s,
        'tasbihCount': histTasbih > t ? histTasbih : t,
      };
    });
  }

  Future<void> _loadPrefsAndStats() async {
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
          _wirdEnabled = (decoded['wirdEnabled'] as bool?) ?? _wirdEnabled;
          _intervalMinutes =
              (decoded['intervalMinutes'] as int?) ?? _intervalMinutes;
          _notificationShapeIndex =
              ((decoded['notificationShapeIndex'] as int?) ??
                      _notificationShapeIndex)
                  .clamp(0, _notificationShapes.length - 1);
          _notificationPlacement =
              (decoded['notificationPlacement'] as String?) ??
                  _notificationPlacement;
          _notificationColorName =
              (decoded['notificationColorName'] as String?) ??
                  _notificationColorName;
          _notificationSizeScale =
              ((decoded['notificationSizeScale'] as num?) ??
                      _notificationSizeScale)
                  .toDouble();
          _notificationDecoration =
              (decoded['notificationDecoration'] as bool?) ??
                  _notificationDecoration;
        }
      } catch (_) {}
    }

    _restartWirdTimer();
    await _refreshStatsOnly();
  }

  Future<void> _savePrefs({
    String? themeMode,
    String? fontFamily,
    double? appFontScale,
    double? largeTextScale,
    double? smallTextScale,
    bool? showOrnamentation,
    bool? wirdEnabled,
    int? intervalMinutes,
    int? notificationShapeIndex,
    String? notificationPlacement,
    String? notificationColorName,
    double? notificationSizeScale,
    bool? notificationDecoration,
  }) async {
    setState(() {
      if (themeMode != null) _themeMode = themeMode;
      if (fontFamily != null) _fontFamily = fontFamily;
      if (appFontScale != null) _appFontScale = appFontScale;
      if (largeTextScale != null) _largeTextScale = largeTextScale;
      if (smallTextScale != null) _smallTextScale = smallTextScale;
      if (showOrnamentation != null) _showOrnamentation = showOrnamentation;
      if (wirdEnabled != null) _wirdEnabled = wirdEnabled;
      if (intervalMinutes != null) _intervalMinutes = intervalMinutes;
      if (notificationShapeIndex != null) {
        _notificationShapeIndex =
            notificationShapeIndex.clamp(0, _notificationShapes.length - 1);
      }
      if (notificationPlacement != null) {
        _notificationPlacement = notificationPlacement;
      }
      if (notificationColorName != null) {
        _notificationColorName = notificationColorName;
      }
      if (notificationSizeScale != null) {
        _notificationSizeScale = notificationSizeScale;
      }
      if (notificationDecoration != null) {
        _notificationDecoration = notificationDecoration;
      }
    });

    _restartWirdTimer();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        'themeMode': _themeMode,
        'fontFamily': _fontFamily,
        'appFontScale': _appFontScale,
        'largeTextScale': _largeTextScale,
        'smallTextScale': _smallTextScale,
        'showOrnamentation': _showOrnamentation,
        'wirdEnabled': _wirdEnabled,
        'intervalMinutes': _intervalMinutes,
        'notificationShapeIndex': _notificationShapeIndex,
        'notificationPlacement': _notificationPlacement,
        'notificationColorName': _notificationColorName,
        'notificationSizeScale': _notificationSizeScale,
        'notificationDecoration': _notificationDecoration,
      }),
    );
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
            style: TextStyle(fontFamily: _fontFamily, fontWeight: FontWeight.bold),
          ),
          content: Text(
            'لتظهر بطاقات الأذكار والورد بالشكل واللون الذي تختاره فوق التطبيقات الأخرى، يُفضّل تفعيل إذن الظهور فوق التطبيقات.',
            style: TextStyle(fontFamily: _fontFamily, fontSize: 13.5, height: 1.6),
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
          height: MediaQuery.of(context).size.height * 0.84,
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
              const Expanded(child: QiblaCompassView()),
            ],
          ),
        ),
      ),
    );
  }

  Color _resolveAccent(bool isDark) {
    switch (_notificationColorName) {
      case 'ذهبي':
        return isDark ? AppColors.darkGold : AppColors.warmGold;
      case 'فيروزي':
        return const Color(0xFF0D9488);
      case 'كحلي':
        return const Color(0xFF1D4ED8);
      case 'زمردي':
      default:
        return isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    }
  }

  ThemeData _buildGlobalTheme(BuildContext context) {
    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final bool useDark =
        _themeMode == 'dark' || (_themeMode == 'system' && platformDark);
    final effectiveScale = _appFontScale.clamp(0.8, 1.5);
    final baseTheme = useDark
        ? AppTheme.darkTheme(effectiveScale, fontFamily: _fontFamily)
        : AppTheme.lightTheme(effectiveScale, fontFamily: _fontFamily);

    final accent = _resolveAccent(useDark);
    return baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: accent,
      ),
    );
  }

  void _openAdhkarSection(int sectionIndex) {
    setState(() {
      _adhkarSectionIndex = sectionIndex;
      _currentIndex = 1;
    });
  }

  Widget _buildCustomNotificationOverlay(BuildContext context, Color accent) {
    final scale = _notificationSizeScale.clamp(0.8, 1.4);
    final shapeIdx =
        _notificationShapeIndex.clamp(0, _notificationShapes.length - 1);

    BorderRadius radius;
    EdgeInsets padding;
    switch (shapeIdx) {
      case 0:
        radius = BorderRadius.circular(40);
        padding = EdgeInsets.symmetric(
          horizontal: 18 * scale,
          vertical: 14 * scale,
        );
        break;
      case 1:
        radius = BorderRadius.circular(22);
        padding = EdgeInsets.all(16 * scale);
        break;
      case 2:
        radius = BorderRadius.circular(14);
        padding = EdgeInsets.symmetric(
          horizontal: 14 * scale,
          vertical: 10 * scale,
        );
        break;
      case 3:
        radius = const BorderRadius.horizontal(
          right: Radius.circular(24),
          left: Radius.circular(10),
        );
        padding = EdgeInsets.all(14 * scale);
        break;
      case 4:
      default:
        radius = BorderRadius.circular(26);
        padding = EdgeInsets.all(20 * scale);
        break;
    }

    return Material(
      elevation: 12,
      color: Colors.transparent,
      borderRadius: radius,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          border: Border.all(
            color: accent,
            width: _notificationDecoration ? 2.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.28),
              blurRadius: _notificationDecoration ? 18 : 8,
              spreadRadius: _notificationDecoration ? 1.5 : 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (_notificationDecoration)
                  Icon(Icons.auto_awesome_rounded,
                      color: accent, size: 20 * scale),
                if (_notificationDecoration) const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'إشعار أذكاري • ${_notificationShapes[shapeIdx]}',
                    style: TextStyle(
                      fontFamily: _fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 13 * scale * _appFontScale,
                      color: accent,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, color: Colors.black54),
                  onPressed: () =>
                      setState(() => _simulatingCustomNotification = false),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _simulatedDhikrText,
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: (shapeIdx == 4 ? 22 : 19) * scale * _appFontScale,
                height: 1.65,
                color: const Color(0xFF102A22),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () =>
                      setState(() => _simulatingCustomNotification = false),
                  child: const Text('لاحقاً'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: accent),
                  onPressed: () async {
                    setState(() => _simulatingCustomNotification = false);
                    await AzkariHubService.recordDailyActivity(wirdDelta: 1);
                    await _refreshStatsOnly();
                  },
                  child: const Text('تم الذكر'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _buildGlobalTheme(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final cardColor = theme.cardColor;
    final bgColor = theme.scaffoldBackgroundColor;

    final List<Widget> tabs = [
      TodayDashboardTab(
        stats: _stats,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        fontFamily: _fontFamily,
        showOrnamentation: _showOrnamentation,
        wirdEnabled: _wirdEnabled,
        intervalMinutes: _intervalMinutes,
        onOpenAdhkarSection: _openAdhkarSection,
        onOpenTasbih: () => setState(() => _currentIndex = 2),
        onOpenAlerts: () => setState(() => _currentIndex = 3),
        onOpenQibla: _openQiblaSheet,
        onWirdCompleted: () async {
          await AzkariHubService.recordDailyActivity(wirdDelta: 1);
          await _refreshStatsOnly();
        },
        onStoryRead: () async {
          await AzkariHubService.recordDailyActivity(storiesDelta: 1);
          await _refreshStatsOnly();
        },
      ),
      AdhkarCatalogTab(
        initialCategoryIndex: _adhkarSectionIndex,
        appFontScale: _appFontScale,
        fontFamily: _fontFamily,
        onDhikrCompleted: () async {
          await AzkariHubService.recordDailyActivity(adhkarDelta: 1);
          await _refreshStatsOnly();
        },
      ),
      TasbihGroupsTab(
        appFontScale: _appFontScale,
        fontFamily: _fontFamily,
        onTasbihChanged: (_) => _refreshStatsOnly(),
      ),
      AlertsAndWirdTab(
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        wirdEnabled: _wirdEnabled,
        intervalMinutes: _intervalMinutes,
        notificationShapeIndex: _notificationShapeIndex,
        notificationShapes: _notificationShapes,
        notificationPlacement: _notificationPlacement,
        notificationColorName: _notificationColorName,
        notificationSizeScale: _notificationSizeScale,
        notificationDecoration: _notificationDecoration,
        onUpdatePrefs: _savePrefs,
        onSimulateNotification: () => _triggerCustomNotificationSimulation(),
        onRequestOverlayPermission: _requestOverlayPermission,
        onWirdCompleted: () async {
          await AzkariHubService.recordDailyActivity(wirdDelta: 1);
          await _refreshStatsOnly();
        },
      ),
      MoreHubTab(
        themeMode: _themeMode,
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        showOrnamentation: _showOrnamentation,
        onUpdatePrefs: _savePrefs,
        onOpenQibla: _openQiblaSheet,
        onRequestOverlayPermission: _requestOverlayPermission,
        onOpenFullSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ).then((_) => _loadPrefsAndStats());
        },
      ),
    ];

    Alignment overlayAlignment = Alignment.center;
    if (_notificationPlacement == 'أعلى الشاشة') {
      overlayAlignment = Alignment.topCenter;
    } else if (_notificationPlacement == 'أسفل الشاشة') {
      overlayAlignment = Alignment.bottomCenter;
    }

    return Theme(
      data: theme,
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 14 * _appFontScale,
        ),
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
                style: TextStyle(
                  fontFamily: _fontFamily,
                  fontWeight: FontWeight.w700,
                  fontSize: 18 * _appFontScale * _largeTextScale,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'القبلة',
                  icon: const Icon(Icons.explore_outlined),
                  onPressed: _openQiblaSheet,
                ),
                IconButton(
                  tooltip: 'الإعدادات',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ).then((_) => _loadPrefsAndStats());
                  },
                ),
              ],
            ),
            body: Stack(
              children: [
                IndexedStack(
                  index: _currentIndex,
                  children: tabs,
                ),
                if (_activeAdhanAlert != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: AdhanBannerCard(
                      alert: _activeAdhanAlert!,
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
                if (_simulatingCustomNotification)
                  Align(
                    alignment: overlayAlignment,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _buildCustomNotificationOverlay(context, primary),
                    ),
                  ),
              ],
            ),
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: _currentIndex,
              type: BottomNavigationBarType.fixed,
              backgroundColor: cardColor,
              selectedItemColor: primary,
              unselectedItemColor:
                  isDark ? AppColors.darkSubtext : AppColors.lightSubtext,
              selectedLabelStyle: TextStyle(
                fontFamily: _fontFamily,
                fontWeight: FontWeight.bold,
                fontSize: 11.5 * _appFontScale * _smallTextScale,
              ),
              unselectedLabelStyle: TextStyle(
                fontFamily: _fontFamily,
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
      ),
    );
  }
}

// ==================== 1. تبويب اليوم ====================

class TodayDashboardTab extends StatefulWidget {
  final Map<String, int> stats;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final String fontFamily;
  final bool showOrnamentation;
  final bool wirdEnabled;
  final int intervalMinutes;
  final void Function(int sectionIndex) onOpenAdhkarSection;
  final VoidCallback onOpenTasbih;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenQibla;
  final Future<void> Function() onWirdCompleted;
  final Future<void> Function() onStoryRead;

  const TodayDashboardTab({
    super.key,
    required this.stats,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.fontFamily,
    required this.showOrnamentation,
    required this.wirdEnabled,
    required this.intervalMinutes,
    required this.onOpenAdhkarSection,
    required this.onOpenTasbih,
    required this.onOpenAlerts,
    required this.onOpenQibla,
    required this.onWirdCompleted,
    required this.onStoryRead,
  });

  @override
  State<TodayDashboardTab> createState() => _TodayDashboardTabState();
}

class _TodayDashboardTabState extends State<TodayDashboardTab> {
  String _locationLabel = 'توقيت اليوم';
  Map<String, TimeOfDay> _prayerMap =
      Map<String, TimeOfDay>.from(AzkariHubService.defaultPrayerTimesForToday());

  static const List<String> _defaultCategories = [
    'أذكار الصباح',
    'أذكار المساء',
    'أذكار بعد الصلاة',
    'الرقية الشرعية',
    'أذكار الجمعة والكهف',
    'أدعية قرآنية ونبوية',
    'أذكار النوم والاستيقاظ',
    'أذكار دخول وخروج',
    'أذكار متنوعة',
  ];

  static const List<IslamicHistoryEvent> _historyEvents = [
    IslamicHistoryEvent(
      hijriDate: '1 محرم',
      title: 'بداية العام الهجري والهجرة النبوية المباركة',
      summary:
          'تأسيس المجتمع الإسلامي الأول في المدينة المنورة وإرساء قواعد الأخوة والتآخي.',
    ),
    IslamicHistoryEvent(
      hijriDate: '10 محرم',
      title: 'يوم عاشوراء ونجاة موسى عليه السلام',
      summary:
          'صيام يوم عاشوراء يكفّر السنة التي قبله كما ورد في السنة النبوية الشريفة.',
    ),
    IslamicHistoryEvent(
      hijriDate: '17 رمضان',
      title: 'غزوة بدر الكبرى — يوم الفرقان',
      summary:
          'نصر الله المؤمنين في بدر وأعزّ كلمة الحق والإيمان.',
    ),
    IslamicHistoryEvent(
      hijriDate: '21 رمضان',
      title: 'فتح مكة المكرمة ودخول الناس في دين الله أفواجاً',
      summary:
          'دخول النبي ﷺ مكة فاتحاً متواضعاً وعفوه العام عن أهلها.',
    ),
    IslamicHistoryEvent(
      hijriDate: '9 ذو الحجة',
      title: 'يوم عرفة — خير الأيام عند الله',
      summary:
          'وقوف الحجاج بصعيد عرفات وصيام غير الحاج يكفّر سنتين.',
    ),
    IslamicHistoryEvent(
      hijriDate: '10 ذو الحجة',
      title: 'عيد الأضحى المبارك ويوم النحر',
      summary:
          'إحياء سنة إبراهيم عليه السلام والتقرب إلى الله بالذكر والصدقة.',
    ),
  ];

  static const List<DailyStoryItem> _stories = [
    DailyStoryItem(
      title: 'الاستغفار ومفاتيح الرزق',
      body:
          'قال تعالى: (فَقُلْتُ اسْتَغْفِرُوا رَبَّكُمْ إِنَّهُ كَانَ غَفَّارًا * يُرْسِلِ السَّمَاءَ عَلَيْكُمْ مِدْرَارًا).',
      fullText:
          'جاء رجل إلى الحسن البصري يشكو الجدب وقلة المطر، فقال له: استغفر الله. وجاء آخر يشكو الفقر فقال: استغفر الله. وجاء ثالث يشكو تأخر الولد فقال: استغفر الله. ثم تلا قوله تعالى عن نوح عليه السلام: فقلت استغفروا ربكم إنه كان غفارا يرسل السماء عليكم مدرارا ويمددكم بأموال وبنين.',
      lesson: 'داوم على الاستغفار في كل حال تجد فرجاً وطمأنينة وسعة في الرزق.',
      badge: 'حكمة وقصة اليوم',
    ),
    DailyStoryItem(
      title: 'الذكر حياة للقلب',
      body:
          'مَثَلُ الَّذِي يَذْكُرُ رَبَّهُ وَالَّذِي لَا يَذْكُرُهُ مَثَلُ الْحَيِّ وَالْمَيِّتِ.',
      fullText:
          'كان الصحابة رضي الله عنهم يجدون في ذكر الله أنساً وحفظاً وطمأنينة في السفر والحضر، فإذا اشتد بهم أمر فزعوا إلى الذكر والاستغفار والصلاة، فكان الذكر نوراً في قلوبهم وحرزاً لهم.',
      lesson: 'اجعل لسانك رطباً بذكر الله في الصباح والمساء.',
      badge: 'حديث وقصة اليوم',
    ),
    DailyStoryItem(
      title: 'الصلاة على النبي ﷺ',
      body:
          'من صلى على النبي ﷺ صلاةً واحدة صلى الله عليه بها عشراً.',
      fullText:
          'قال أبيّ بن كعب للنبي ﷺ: إني أكثر الصلاة عليك فكم أجعل لك من صلاتي؟ قال: ما شئت، قال: الربع؟ قال: ما شئت وإن زدت فهو خير لك... حتى قال: أجعل لك صلاتي كلها، قال: إذن تُكفى همّك ويُغفر ذنبك.',
      lesson: 'أكثر من الصلاة والسلام على رسول الله ﷺ تكفى همك ويُغفر ذنبك.',
      badge: 'فضل وقصة اليوم',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadPrayersAndLocation();
  }

  Future<void> _loadPrayersAndLocation() async {
    final saved = await AzkariHubService.loadPrayerTimes();
    if (mounted) {
      setState(() => _prayerMap = saved);
    }

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
      );
      AzkariHubService.setUserLocation(
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      final computed = _computePrayers(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _locationLabel =
            'موقعك (${pos.latitude.toStringAsFixed(2)}°، ${pos.longitude.toStringAsFixed(2)}°)';
        _prayerMap = computed;
      });
    } catch (_) {}
  }

  TimeOfDay _toTimeOfDay(double h) {
    final norm = ((h % 24.0) + 24.0) % 24.0;
    int hr = norm.floor();
    int min = ((norm - hr) * 60.0).round();
    if (min == 60) {
      min = 0;
      hr = (hr + 1) % 24;
    }
    return TimeOfDay(hour: hr, minute: min);
  }

  Map<String, TimeOfDay> _computePrayers(double lat, double lng) {
    final now = DateTime.now();
    final doy = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final decl = 23.44 * math.sin((2 * math.pi / 365.0) * (doy - 81));
    final latRad = lat * math.pi / 180.0;
    final declRad = decl * math.pi / 180.0;
    double cosHa = (math.cos(90.833 * math.pi / 180.0) -
            math.sin(latRad) * math.sin(declRad)) /
        (math.cos(latRad) * math.cos(declRad));
    cosHa = cosHa.clamp(-1.0, 1.0);
    final halfDay = (math.acos(cosHa) * 180.0 / math.pi) / 15.0;
    final tz = now.timeZoneOffset.inMinutes / 60.0;
    final noon = 12.0 + tz - (lng / 15.0);
    final sunrise = noon - halfDay;
    final sunset = noon + halfDay;

    return {
      'الفجر': _toTimeOfDay(sunrise - 1.35),
      'الظهر': _toTimeOfDay(noon),
      'العصر': _toTimeOfDay(noon + (halfDay * 0.58)),
      'المغرب': _toTimeOfDay(sunset),
      'العشاء': _toTimeOfDay(sunset + 1.35),
    };
  }

  String _formatTod(TimeOfDay t) {
    final p = t.hour >= 12 ? 'م' : 'ص';
    int h12 = t.hour % 12;
    if (h12 == 0) h12 = 12;
    return '${h12.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} $p';
  }

  (int, int, int, String) _hijriParts(DateTime date) {
    final d = DateUtils.dateOnly(date);
    final jd = _gregorianToJulianDay(d.year, d.month, d.day);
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
    return (h.$1, h.$2, h.$3, mName);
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

  void _openFullStoryDialog(DailyStoryItem story, Color accent) async {
    await widget.onStoryRead();
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            story.title,
            style: TextStyle(
              fontFamily: widget.fontFamily,
              fontWeight: FontWeight.bold,
              color: accent,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  story.fullText,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontSize: 14.5 * widget.appFontScale,
                    height: 1.75,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'الفائدة: ${story.lesson}',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isMorning = now.hour >= 3 && now.hour < 15;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final hParts = _hijriParts(now);
    final hijriLabel = '${hParts.$3} ${hParts.$4} ${hParts.$1} هـ';

    final epochDay = DateUtils.dateOnly(now).millisecondsSinceEpoch ~/
        const Duration(days: 1).inMilliseconds;
    final story = _stories[epochDay % _stories.length];
    final historyEvent = _historyEvents[epochDay % _historyEvents.length];

    final tasbihTotal = widget.stats['tasbihCount'] ?? 0;
    final adhkarTotal = widget.stats['adhkarCompleted'] ?? 0;
    final wirdTotal = widget.stats['wirdCompleted'] ?? 0;
    final activeDays = widget.stats['activeDays'] ?? 1;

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: Colors.white.withOpacity(0.18),
                    child: Icon(
                      isMorning
                          ? Icons.wb_sunny_rounded
                          : Icons.nights_stay_rounded,
                      color: Colors.white,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isMorning ? 'صباح الخير والبركة' : 'مساء النور والسكينة',
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontSize: 19.5 *
                                widget.appFontScale *
                                widget.largeTextScale,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'التاريخ الهجري: $hijriLabel',
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontSize: 13.5 *
                                widget.appFontScale *
                                widget.largeTextScale,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withOpacity(0.96),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                style: GoogleFonts.amiri(
                  fontSize: 17.5 * widget.appFontScale * widget.largeTextScale,
                  color: Colors.white.withOpacity(0.95),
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
                    Icon(Icons.history_edu_rounded, color: gold),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'في مثل هذا اليوم في تاريخ المسلمين (${historyEvent.hijriDate})',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5 *
                              widget.appFontScale *
                              widget.largeTextScale,
                          color: textColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  historyEvent.title,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * widget.appFontScale,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  historyEvent.summary,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontSize: 13 * widget.appFontScale,
                    height: 1.6,
                    color: subtextColor,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'إحصائيات التسبيح والأذكار والأوراد',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize:
                            15 * widget.appFontScale * widget.largeTextScale,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    Text(
                      widget.wirdEnabled
                          ? 'الورد: كل ${widget.intervalMinutes} د'
                          : 'الورد متوقف',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize:
                            12 * widget.appFontScale * widget.smallTextScale,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _statBox(
                        label: 'التسبيح',
                        value: '$tasbihTotal',
                        icon: Icons.fingerprint,
                        color: gold,
                        textColor: textColor,
                        subtextColor: subtextColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _statBox(
                        label: 'الأذكار',
                        value: '$adhkarTotal',
                        icon: Icons.check_circle_outline,
                        color: primary,
                        textColor: textColor,
                        subtextColor: subtextColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _statBox(
                        label: 'الورد',
                        value: '$wirdTotal',
                        icon: Icons.auto_awesome_outlined,
                        color: gold,
                        textColor: textColor,
                        subtextColor: subtextColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _statBox(
                        label: 'الأيام',
                        value: '$activeDays',
                        icon: Icons.calendar_today_outlined,
                        color: primary,
                        textColor: textColor,
                        subtextColor: subtextColor,
                      ),
                    ),
                  ],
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
                    Icon(Icons.access_time_filled_rounded, color: primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'مواقيت الصلوات • $_locationLabel',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontSize:
                              14 * widget.appFontScale * widget.largeTextScale,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'تحديث المواقيت',
                      icon: Icon(Icons.refresh_rounded, color: primary),
                      onPressed: _loadPrayersAndLocation,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _prayerMap.entries.map((entry) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.05)
                            : AppColors.softEmerald,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            entry.key,
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5 * widget.appFontScale,
                              color: primary,
                            ),
                          ),
                          Text(
                            _formatTod(entry.value),
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5 * widget.appFontScale,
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
          'أقسام الأذكار',
          style: TextStyle(
            fontFamily: widget.fontFamily,
            fontSize: 16 * widget.appFontScale * widget.largeTextScale,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(_defaultCategories.length, (i) {
            final cat = _defaultCategories[i];
            return ActionChip(
              label: Text(
                cat,
                style: TextStyle(
                  fontFamily: widget.fontFamily,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5 * widget.appFontScale,
                ),
              ),
              onPressed: () => widget.onOpenAdhkarSection(i),
            );
          }),
        ),
        const SizedBox(height: 12),
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      story.title,
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize:
                            16.5 * widget.appFontScale * widget.largeTextScale,
                        fontWeight: FontWeight.bold,
                        color: gold,
                      ),
                    ),
                    Text(
                      '$hijriLabel • ${story.badge}',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize: 11.5 * widget.appFontScale,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  story.body,
                  style: GoogleFonts.amiri(
                    fontSize: 19 * widget.appFontScale,
                    height: 1.7,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'فائدة: ${story.lesson}',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontSize: 13 * widget.appFontScale,
                    color: subtextColor,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _openFullStoryDialog(story, primary),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: const Text('قراءة القصة كاملة'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _statBox({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color textColor,
    required Color subtextColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontFamily: widget.fontFamily,
              fontWeight: FontWeight.bold,
              fontSize: 15 * widget.appFontScale,
              color: textColor,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: widget.fontFamily,
              fontSize: 11 * widget.appFontScale,
              color: subtextColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== 2. تبويب الأذكار ====================

class AdhkarCatalogTab extends StatefulWidget {
  final int initialCategoryIndex;
  final double appFontScale;
  final String fontFamily;
  final Future<void> Function() onDhikrCompleted;

  const AdhkarCatalogTab({
    super.key,
    required this.initialCategoryIndex,
    required this.appFontScale,
    required this.fontFamily,
    required this.onDhikrCompleted,
  });

  @override
  State<AdhkarCatalogTab> createState() => _AdhkarCatalogTabState();
}

class _AdhkarCatalogTabState extends State<AdhkarCatalogTab> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  int _selectedCatIdx = 0;
  bool _loading = true;
  List<String> _categories = const [
    'أذكار الصباح',
    'أذكار المساء',
    'الرقية الشرعية',
    'أذكار الجمعة والكهف',
    'أذكار متنوعة',
  ];
  List<_HomeDhikrItem> _records = const [];
  String? _activeAudioKey;

  static const List<(String key, String label, String sheikh, String url)>
      _topAudioTracks = [
    (
      'morning_afasy',
      'أذكار الصباح',
      'الشيخ العفاسي',
      'https://server8.mp3quran.net/afs/112.mp3',
    ),
    (
      'evening_afasy',
      'أذكار المساء',
      'الشيخ العفاسي',
      'https://server8.mp3quran.net/afs/113.mp3',
    ),
    (
      'ruqyah_tariq',
      'الرقية الشرعية',
      'الشيخ طارق محمد',
      'https://server12.mp3quran.net/maher/114.mp3',
    ),
    (
      'friday_dibrov',
      'الجمعة / الكهف',
      'محمد ديبروف',
      'https://server8.mp3quran.net/018.mp3',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _activeAudioKey = null);
    });
  }

  @override
  void didUpdateWidget(covariant AdhkarCatalogTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategoryIndex != widget.initialCategoryIndex &&
        _categories.isNotEmpty) {
      setState(() {
        _selectedCatIdx =
            widget.initialCategoryIndex.clamp(0, _categories.length - 1);
      });
    }
  }

  @override
  void dispose() {
    _audioPlayer.stop();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final raw = await rootBundle.loadString('assets/data/adhkar.json');
      final decoded = jsonDecode(raw);
      final List<_HomeDhikrItem> parsed = [];
      final Set<String> catsSet = {};

      if (decoded is List) {
        for (int i = 0; i < decoded.length; i++) {
          final item = decoded[i];
          if (item is Map<String, dynamic>) {
            final record = _HomeDhikrItem.fromJson(item, i);
            parsed.add(record);
            if (record.category.isNotEmpty) {
              catsSet.add(record.category);
            }
          }
        }
      }

      if (!mounted) return;
      final cats = catsSet.isNotEmpty ? catsSet.toList() : _categories;
      setState(() {
        _categories = cats;
        _records = parsed;
        _selectedCatIdx =
            widget.initialCategoryIndex.clamp(0, cats.length - 1);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleTrackAudio({
    required String key,
    required String url,
  }) async {
    if (_activeAudioKey == key) {
      await _audioPlayer.stop();
      if (mounted) setState(() => _activeAudioKey = null);
      return;
    }

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(url));
      if (mounted) setState(() => _activeAudioKey = key);
    } catch (_) {
      if (!mounted) return;
      setState(() => _activeAudioKey = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'لا يوجد صوت محلي لهذا القسم، تعذر الاتصال بالصوت عبر الإنترنت'),
        ),
      );
    }
  }

  bool _isAudioCategory(String category) {
    return category.contains('الصباح') ||
        category.contains('المساء') ||
        category.contains('الرقية') ||
        category.contains('الجمعة') ||
        category.contains('الكهف');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final safeIdx = _selectedCatIdx.clamp(0, _categories.length - 1);
    final activeCat = _categories[safeIdx];
    final items =
        _records.where((r) => r.category == activeCat).toList(growable: false);
    final hasOnlineAudio = _isAudioCategory(activeCat);

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: primary.withOpacity(0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'التشغيل الصوتي للقراء المحددين',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 13 * widget.appFontScale,
                      color: primary,
                    ),
                  ),
                  if (_activeAudioKey != null)
                    TextButton.icon(
                      onPressed: () async {
                        await _audioPlayer.stop();
                        if (mounted) setState(() => _activeAudioKey = null);
                      },
                      icon: const Icon(Icons.stop_circle_rounded, size: 18),
                      label: const Text('إيقاف الكل'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _topAudioTracks.map((tr) {
                  final playing = _activeAudioKey == tr.$1;
                  return ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: playing ? Colors.red.shade700 : primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () => _toggleTrackAudio(key: tr.$1, url: tr.$4),
                    icon: Icon(
                      playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                    label: Text(
                      playing ? 'إيقاف ${tr.$2}' : '${tr.$2} • ${tr.$3}',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize: 11.5 * widget.appFontScale,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 50,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(
                _categories[i],
                style: TextStyle(fontFamily: widget.fontFamily),
              ),
              selected: i == safeIdx,
              onSelected: (_) => setState(() => _selectedCatIdx = i),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final item = items[i];
                    final isPlaying = _activeAudioKey == item.id;
                    final effectiveUrl = item.audioUrl.isNotEmpty
                        ? item.audioUrl
                        : 'https://server8.mp3quran.net/afs/112.mp3';
                    return Card(
                      color: cardColor,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              item.text,
                              style: GoogleFonts.amiri(
                                fontSize: 19.5 * widget.appFontScale,
                                height: 1.75,
                                color: textColor,
                              ),
                            ),
                            if (item.reward.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                item.reward,
                                style: TextStyle(
                                  fontFamily: widget.fontFamily,
                                  fontSize: 12 * widget.appFontScale,
                                  color: subtextColor,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'التكرار: ${item.count}',
                                  style: TextStyle(
                                    fontFamily: widget.fontFamily,
                                    fontWeight: FontWeight.bold,
                                    color: primary,
                                  ),
                                ),
                                Row(
                                  children: [
                                    if (hasOnlineAudio || item.audioUrl.isNotEmpty)
                                      TextButton.icon(
                                        onPressed: () => _toggleTrackAudio(
                                          key: item.id,
                                          url: effectiveUrl,
                                        ),
                                        icon: Icon(
                                          isPlaying
                                              ? Icons.stop_circle_rounded
                                              : Icons.play_circle_fill_rounded,
                                          color: primary,
                                        ),
                                        label: Text(
                                            isPlaying ? 'إيقاف' : 'تشغيل (نت)'),
                                      ),
                                    TextButton.icon(
                                      onPressed: widget.onDhikrCompleted,
                                      icon: const Icon(Icons.check_circle_outline),
                                      label: const Text('تم'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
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

// ==================== 3. تبويب المسبحة ====================

class TasbihGroupsTab extends StatefulWidget {
  final double appFontScale;
  final String fontFamily;
  final ValueChanged<int> onTasbihChanged;

  const TasbihGroupsTab({
    super.key,
    required this.appFontScale,
    required this.fontFamily,
    required this.onTasbihChanged,
  });

  @override
  State<TasbihGroupsTab> createState() => _TasbihGroupsTabState();
}

class _TasbihGroupsTabState extends State<TasbihGroupsTab> {
  static const List<String> _groups = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    'اللَّهُ أَكْبَرُ كَبِيرًا',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
  ];

  static const List<int> _targets = [33, 100, 1000];

  String _selectedPhrase = _groups.first;
  int _selectedTarget = 33;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _loadTasbih();
  }

  Future<void> _loadTasbih() async {
    final count = await AzkariHubService.getTasbihCount();
    final phrase = await AzkariHubService.getTasbihPhrase();
    if (!mounted) return;
    setState(() {
      _count = count;
      if (_groups.contains(phrase)) {
        _selectedPhrase = phrase;
      }
    });
  }

  Future<void> _tapBead() async {
    HapticFeedback.lightImpact();
    final next = await AzkariHubService.incrementTasbih(phrase: _selectedPhrase);
    if (!mounted) return;
    setState(() => _count = next);
    widget.onTasbihChanged(next);
  }

  Future<void> _resetBeads() async {
    await AzkariHubService.resetTasbih();
    if (!mounted) return;
    setState(() => _count = 0);
    widget.onTasbihChanged(0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

    final progress = (_count % _selectedTarget) / _selectedTarget;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'اختر الذكر أو الورد والهدف',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * widget.appFontScale,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedPhrase,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: _groups
                      .map((g) => DropdownMenuItem(
                            value: g,
                            child: Text(
                              g,
                              style: GoogleFonts.amiri(
                                fontSize: 17 * widget.appFontScale,
                              ),
                            ),
                          ))
                      .toList(),
                  onChanged: (val) async {
                    if (val != null) {
                      setState(() => _selectedPhrase = val);
                      await AzkariHubService.setTasbihPhrase(val);
                    }
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: _targets
                      .map((t) => ChoiceChip(
                            label: Text('الهدف: $t'),
                            selected: _selectedTarget == t,
                            onSelected: (_) =>
                                setState(() => _selectedTarget = t),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: GestureDetector(
            onTap: _tapBead,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 230,
                  height: 230,
                  child: CircularProgressIndicator(
                    value: progress == 0 && _count > 0 ? 1.0 : progress,
                    strokeWidth: 8,
                    color: gold,
                    backgroundColor: primary.withOpacity(0.14),
                  ),
                ),
                Container(
                  width: 206,
                  height: 206,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: cardColor,
                    border:
                        Border.all(color: primary.withOpacity(0.35), width: 2),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.fingerprint, size: 32, color: gold),
                      const SizedBox(height: 4),
                      Text(
                        '$_count',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontSize: 42 * widget.appFontScale,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),
                      Text(
                        'دورة من $_selectedTarget',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontSize: 12 * widget.appFontScale,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: TextButton.icon(
            onPressed: _resetBeads,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('إعادة تعيين العداد'),
          ),
        ),
      ],
    );
  }
}

// ==================== 4. تبويب التنبيهات والورد والأذان ====================

class AlertsAndWirdTab extends StatefulWidget {
  final String fontFamily;
  final double appFontScale;
  final bool wirdEnabled;
  final int intervalMinutes;
  final int notificationShapeIndex;
  final List<String> notificationShapes;
  final String notificationPlacement;
  final String notificationColorName;
  final double notificationSizeScale;
  final bool notificationDecoration;
  final Future<void> Function({
    String? themeMode,
    String? fontFamily,
    double? appFontScale,
    double? largeTextScale,
    double? smallTextScale,
    bool? showOrnamentation,
    bool? wirdEnabled,
    int? intervalMinutes,
    int? notificationShapeIndex,
    String? notificationPlacement,
    String? notificationColorName,
    double? notificationSizeScale,
    bool? notificationDecoration,
  }) onUpdatePrefs;
  final VoidCallback onSimulateNotification;
  final Future<void> Function() onRequestOverlayPermission;
  final Future<void> Function() onWirdCompleted;

  const AlertsAndWirdTab({
    super.key,
    required this.fontFamily,
    required this.appFontScale,
    required this.wirdEnabled,
    required this.intervalMinutes,
    required this.notificationShapeIndex,
    required this.notificationShapes,
    required this.notificationPlacement,
    required this.notificationColorName,
    required this.notificationSizeScale,
    required this.notificationDecoration,
    required this.onUpdatePrefs,
    required this.onSimulateNotification,
    required this.onRequestOverlayPermission,
    required this.onWirdCompleted,
  });

  @override
  State<AlertsAndWirdTab> createState() => _AlertsAndWirdTabState();
}

class _AlertsAndWirdTabState extends State<AlertsAndWirdTab> {
  static const List<int> _multiplesOfFive = [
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

  final AudioPlayer _adhanListener = AudioPlayer();
  bool _listeningAdhan = false;
  int _remainingWird = 3;
  bool _adhanMaster = true;
  bool _adhanAudio = true;
  Set<String> _disabledPrayers = <String>{};

  @override
  void initState() {
    super.initState();
    _loadAdhanState();
    _adhanListener.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _listeningAdhan = false);
    });
  }

  @override
  void dispose() {
    _adhanListener.stop();
    _adhanListener.dispose();
    super.dispose();
  }

  Future<void> _loadAdhanState() async {
    final m = await AdhanNotificationController.isMasterEnabled();
    final a = await AdhanNotificationController.isAdhanAudioEnabled();
    final d = await AdhanNotificationController.getDisabledPrayers();
    if (!mounted) return;
    setState(() {
      _adhanMaster = m;
      _adhanAudio = a;
      _disabledPrayers = d;
    });
  }

  Future<void> _toggleAdhanListen() async {
    if (_listeningAdhan) {
      await _adhanListener.stop();
      await AdhanNotificationController.stopAdhanAudio();
      if (mounted) setState(() => _listeningAdhan = false);
      return;
    }

    try {
      await _adhanListener.stop();
      await _adhanListener.play(
        AssetSource(AdhanAudioRegistry.adhanPlayerSourcePath),
      );
      if (mounted) setState(() => _listeningAdhan = true);
    } catch (_) {
      try {
        await _adhanListener.play(
          UrlSource('https://server8.mp3quran.net/afs/001.mp3'),
        );
        if (mounted) setState(() => _listeningAdhan = true);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تشغيل صوت الأذان حالياً')),
        );
      }
    }
  }

  Future<void> _decrementWird() async {
    if (_remainingWird > 0) {
      setState(() => _remainingWird -= 1);
    }
    await widget.onWirdCompleted();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

    final selectedInterval = _multiplesOfFive.contains(widget.intervalMinutes)
        ? widget.intervalMinutes
        : 15;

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
                  'الورد اليومي وفترات الإشعار (من 5 دقائق ومضاعفاتها)',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15 * widget.appFontScale,
                    color: textColor,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تفعيل الورد اليومي والإشعارات'),
                  value: widget.wirdEnabled,
                  onChanged: (v) => widget.onUpdatePrefs(wirdEnabled: v),
                ),
                DropdownButtonFormField<int>(
                  value: selectedInterval,
                  decoration: const InputDecoration(
                    labelText: 'فترة التكرار',
                    border: OutlineInputBorder(),
                  ),
                  items: _multiplesOfFive
                      .map((m) => DropdownMenuItem<int>(
                            value: m,
                            child: Text('كل $m دقيقة'),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      widget.onUpdatePrefs(intervalMinutes: val);
                    }
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'المتبقي من الورد: $_remainingWird',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => setState(() => _remainingWird = 3),
                          child: const Text('لاحقاً'),
                        ),
                        ElevatedButton(
                          onPressed: _decrementWird,
                          child: const Text('-1 إتمام'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'شكل الإشعار ومكانه ولونه وحجمه وزخرفته',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15 * widget.appFontScale,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: widget.notificationShapeIndex
                      .clamp(0, widget.notificationShapes.length - 1),
                  decoration: const InputDecoration(
                    labelText: 'شكل الإشعار (5 أشكال)',
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(
                    widget.notificationShapes.length,
                    (i) => DropdownMenuItem<int>(
                      value: i,
                      child: Text(widget.notificationShapes[i]),
                    ),
                  ),
                  onChanged: (v) {
                    if (v != null) {
                      widget.onUpdatePrefs(notificationShapeIndex: v);
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: widget.notificationPlacement,
                  decoration: const InputDecoration(
                    labelText: 'مكان ظهور الإشعار',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'أعلى الشاشة', child: Text('أعلى الشاشة')),
                    DropdownMenuItem(
                        value: 'وسط الشاشة', child: Text('وسط الشاشة')),
                    DropdownMenuItem(
                        value: 'أسفل الشاشة', child: Text('أسفل الشاشة')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      widget.onUpdatePrefs(notificationPlacement: v);
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: widget.notificationColorName,
                  decoration: const InputDecoration(
                    labelText: 'لون الإشعار',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'زمردي', child: Text('أخضر زمردي')),
                    DropdownMenuItem(value: 'ذهبي', child: Text('ذهبي دافئ')),
                    DropdownMenuItem(value: 'فيروزي', child: Text('فيروزي')),
                    DropdownMenuItem(value: 'كحلي', child: Text('كحلي')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      widget.onUpdatePrefs(notificationColorName: v);
                    }
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('زخرفة حواف الإشعار'),
                  value: widget.notificationDecoration,
                  onChanged: (v) =>
                      widget.onUpdatePrefs(notificationDecoration: v),
                ),
                Text(
                  'حجم الإشعار: ${(widget.notificationSizeScale * 100).round()}%',
                  style: TextStyle(color: textColor),
                ),
                Slider(
                  value: widget.notificationSizeScale.clamp(0.8, 1.4),
                  min: 0.8,
                  max: 1.4,
                  onChanged: (v) =>
                      widget.onUpdatePrefs(notificationSizeScale: v),
                ),
                ElevatedButton.icon(
                  onPressed: widget.onSimulateNotification,
                  icon: const Icon(Icons.visibility_rounded),
                  label: const Text('محاكاة ظهور الإشعار الآن'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'الأذان ومكان الاستماع والمحاكاة',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15 * widget.appFontScale,
                    color: textColor,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تفعيل تنبيهات الأذان'),
                  value: _adhanMaster,
                  onChanged: (v) async {
                    await AdhanNotificationController.setMasterEnabled(v);
                    await _loadAdhanState();
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تشغيل صوت الأذان'),
                  value: _adhanAudio,
                  onChanged: (v) async {
                    await AdhanNotificationController.setAdhanAudioEnabled(v);
                    await _loadAdhanState();
                  },
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: AdhanAudioRegistry.fivePrayers.map((p) {
                    final enabled = !_disabledPrayers.contains(p);
                    return FilterChip(
                      label: Text(p),
                      selected: enabled,
                      onSelected: (sel) async {
                        await AdhanNotificationController.setPrayerEnabled(
                          p,
                          sel,
                        );
                        await _loadAdhanState();
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _listeningAdhan
                            ? Icons.graphic_eq_rounded
                            : Icons.mosque_rounded,
                        color: primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _listeningAdhan
                              ? 'جاري الاستماع إلى صوت الأذان...'
                              : 'مكان استماع ومحاكاة صوت الأذان',
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _toggleAdhanListen,
                        icon: Icon(
                          _listeningAdhan
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        label: Text(_listeningAdhan ? 'إيقاف' : 'استماع'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => AdhanNotificationController.triggerAdhanAlert(
                    prayerName: 'المغرب',
                    scheduledTimeLabel: '05:36 م',
                  ),
                  icon: const Icon(Icons.notifications_active_rounded),
                  label: const Text('محاكاة بطاقة الأذان'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.layers_rounded, color: primary),
                  title: const Text('صلاحية الظهور فوق التطبيقات'),
                  onTap: widget.onRequestOverlayPermission,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ==================== 5. تبويب المزيد ====================

class MoreHubTab extends StatelessWidget {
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
    bool? wirdEnabled,
    int? intervalMinutes,
    int? notificationShapeIndex,
    String? notificationPlacement,
    String? notificationColorName,
    double? notificationSizeScale,
    bool? notificationDecoration,
  }) onUpdatePrefs;
  final VoidCallback onOpenQibla;
  final Future<void> Function() onRequestOverlayPermission;
  final VoidCallback onOpenFullSettings;

  const MoreHubTab({
    super.key,
    required this.themeMode,
    required this.fontFamily,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.showOrnamentation,
    required this.onUpdatePrefs,
    required this.onOpenQibla,
    required this.onRequestOverlayPermission,
    required this.onOpenFullSettings,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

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
                  'المظهر والخطوط والحجم (على كل الشاشات)',
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15 * appFontScale * largeTextScale,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('أبيض'),
                      selected: themeMode == 'light',
                      onSelected: (_) => onUpdatePrefs(themeMode: 'light'),
                    ),
                    ChoiceChip(
                      label: const Text('داكن'),
                      selected: themeMode == 'dark',
                      onSelected: (_) => onUpdatePrefs(themeMode: 'dark'),
                    ),
                    ChoiceChip(
                      label: const Text('تلقائي مع النظام'),
                      selected: themeMode == 'system',
                      onSelected: (_) => onUpdatePrefs(themeMode: 'system'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: fontFamily,
                  decoration: const InputDecoration(
                    labelText: 'نوع الخط',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Cairo', child: Text('كايرو (Cairo)')),
                    DropdownMenuItem(value: 'Amiri', child: Text('أميري (Amiri)')),
                    DropdownMenuItem(
                        value: 'Tajawal', child: Text('تجوال (Tajawal)')),
                  ],
                  onChanged: (v) {
                    if (v != null) onUpdatePrefs(fontFamily: v);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'مقياس الخط الكلي: ${(appFontScale * 100).round()}%',
                  style: TextStyle(color: textColor),
                ),
                Slider(
                  value: appFontScale.clamp(0.8, 1.5),
                  min: 0.8,
                  max: 1.5,
                  onChanged: (v) => onUpdatePrefs(appFontScale: v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إظهار الزخارف'),
                  value: showOrnamentation,
                  onChanged: (v) => onUpdatePrefs(showOrnamentation: v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.explore_rounded, color: primary),
            title: const Text('بوصلة القبلة'),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: onOpenQibla,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.layers_rounded, color: primary),
            title: const Text('صلاحية الظهور فوق التطبيقات'),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: onRequestOverlayPermission,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.settings_rounded, color: primary),
            title: const Text('الإعدادات التفصيلية'),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: onOpenFullSettings,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.share_rounded, color: primary),
            title: const Text('مشاركة التطبيق'),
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

// ==================== بوصلة القبلة ====================

class QiblaCompassView extends StatefulWidget {
  const QiblaCompassView({super.key});

  @override
  State<QiblaCompassView> createState() => _QiblaCompassViewState();
}

class _QiblaCompassViewState extends State<QiblaCompassView> {
  double? _qiblaBearing;
  String _status = 'جارٍ تحديد الموقع والقبلة تلقائياً...';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initQibla();
  }

  Future<void> _initQibla() async {
    setState(() {
      _loading = true;
      _status = 'جارٍ التحقق من الموقع...';
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        setState(() {
          _loading = false;
          _status = 'يرجى تفعيل خدمة الموقع (GPS) لتحديد اتجاه القبلة';
        });
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() {
          _loading = false;
          _status = 'صلاحية الموقع غير مفعلة';
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      AzkariHubService.setUserLocation(
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      final bearing = AzkariHubService.calculateQiblaBearing(
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      if (!mounted) return;
      setState(() {
        _qiblaBearing = bearing;
        _loading = false;
        _status =
            'الموقع: (${pos.latitude.toStringAsFixed(3)}°، ${pos.longitude.toStringAsFixed(3)}°)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _status = 'تعذر تحديد الموقع: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Card(
            color: cardColor,
            child: ListTile(
              leading: Icon(Icons.my_location_rounded, color: primary),
              title: Text(
                _status,
                style: TextStyle(fontSize: 13, color: textColor),
              ),
              trailing: IconButton(
                icon: Icon(Icons.refresh, color: primary),
                onPressed: _initQibla,
              ),
            ),
          ),
          const Spacer(),
          if (_loading)
            const CircularProgressIndicator()
          else
            StreamBuilder<CompassEvent>(
              stream: FlutterCompass.events,
              builder: (_, snap) {
                final heading = snap.data?.heading;
                if (heading == null || _qiblaBearing == null) {
                  return Text(
                    'مستشعر البوصلة غير متوفر أو بانتظار إشارة المستشعر',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: textColor),
                  );
                }
                final angle =
                    ((_qiblaBearing! - heading) % 360) * (math.pi / 180.0);
                return Column(
                  children: [
                    Transform.rotate(
                      angle: angle,
                      child: Container(
                        width: 236,
                        height: 236,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cardColor,
                          border: Border.all(color: gold, width: 4),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.mosque_rounded, size: 34, color: gold),
                            Icon(Icons.navigation_rounded,
                                size: 76, color: primary),
                            Text(
                              'القبلة',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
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
                      style: TextStyle(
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
