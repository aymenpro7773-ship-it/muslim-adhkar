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

import '../data/adhkar/adhkar_bundle.dart';
import '../services/adhan_service.dart';
import '../services/azkari_hub_service.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';

class DailyStoryItem {
  final String title;
  final String body;
  final String lesson;
  final String badge;

  const DailyStoryItem({
    required this.title,
    required this.body,
    required this.lesson,
    required this.badge,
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
  static const String _prefsKey = 'azkari_user_prefs_v3';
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
  String _notificationShape = 'بطاقة عصرية';
  String _notificationColorName = 'زمردي';
  double _notificationSizeScale = 1.0;

  StreamSubscription<AdhanAlertPayload?>? _adhanAlertSub;
  StreamSubscription<List<DailyActivityRecord>>? _historySub;
  AdhanAlertPayload? _activeAdhanAlert;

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
    _adhanAlertSub?.cancel();
    _historySub?.cancel();
    super.dispose();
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
          _notificationShape =
              (decoded['notificationShape'] as String?) ?? _notificationShape;
          _notificationColorName =
              (decoded['notificationColorName'] as String?) ??
                  _notificationColorName;
          _notificationSizeScale =
              ((decoded['notificationSizeScale'] as num?) ??
                      _notificationSizeScale)
                  .toDouble();
        }
      } catch (_) {}
    }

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
    String? notificationShape,
    String? notificationColorName,
    double? notificationSizeScale,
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
      if (notificationShape != null) _notificationShape = notificationShape;
      if (notificationColorName != null) {
        _notificationColorName = notificationColorName;
      }
      if (notificationSizeScale != null) {
        _notificationSizeScale = notificationSizeScale;
      }
    });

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
        'notificationShape': _notificationShape,
        'notificationColorName': _notificationColorName,
        'notificationSizeScale': _notificationSizeScale,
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
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'لتظهر بطاقات الأذكار والورد والأذان فوق التطبيقات الأخرى، يُفضّل تفعيل إذن الظهور فوق التطبيقات الآن.',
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

  Color _resolveNotificationAccent(bool isDark) {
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

    final accent = _resolveNotificationAccent(useDark);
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
        onOpenQibla: () => setState(() => _currentIndex = 3),
        onOpenAlerts: () => setState(() => _currentIndex = 4),
        onDhikrCompleted: () async {
          await AzkariHubService.recordDailyActivity(adhkarDelta: 1);
          await _refreshStatsOnly();
        },
        onWirdCompleted: () async {
          await AzkariHubService.recordDailyActivity(wirdDelta: 1);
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
      const QiblaCompassTab(),
      AlertsWirdAndAppearanceTab(
        themeMode: _themeMode,
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        showOrnamentation: _showOrnamentation,
        wirdEnabled: _wirdEnabled,
        intervalMinutes: _intervalMinutes,
        notificationShape: _notificationShape,
        notificationColorName: _notificationColorName,
        notificationSizeScale: _notificationSizeScale,
        onUpdatePrefs: _savePrefs,
        onRequestOverlayPermission: _requestOverlayPermission,
        onOpenFullSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ).then((_) => _loadPrefsAndStats());
        },
      ),
    ];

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
                  onPressed: () => setState(() => _currentIndex = 3),
                ),
                IconButton(
                  tooltip: 'الورد والتنبيهات',
                  icon: const Icon(Icons.notifications_active_outlined),
                  onPressed: () => setState(() => _currentIndex = 4),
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
                  icon: Icon(Icons.explore_outlined),
                  activeIcon: Icon(Icons.explore_rounded),
                  label: 'القبلة',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.tune_outlined),
                  activeIcon: Icon(Icons.tune_rounded),
                  label: 'الورد والتنبيهات',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
  final VoidCallback onOpenQibla;
  final VoidCallback onOpenAlerts;
  final Future<void> Function() onDhikrCompleted;
  final Future<void> Function() onWirdCompleted;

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
    required this.onOpenQibla,
    required this.onOpenAlerts,
    required this.onDhikrCompleted,
    required this.onWirdCompleted,
  });

  @override
  State<TodayDashboardTab> createState() => _TodayDashboardTabState();
}

class _TodayDashboardTabState extends State<TodayDashboardTab> {
  String _locationLabel = 'توقيت اليوم';
  Map<String, TimeOfDay> _prayerMap =
      Map<String, TimeOfDay>.from(AzkariHubService.defaultPrayerTimesForToday());

  static const List<DailyStoryItem> _stories = [
    DailyStoryItem(
      title: 'الاستغفار ومفاتيح الرزق',
      body:
          'قال تعالى: (فَقُلْتُ اسْتَغْفِرُوا رَبَّكُمْ إِنَّهُ كَانَ غَفَّارًا * يُرْسِلِ السَّمَاءَ عَلَيْكُمْ مِدْرَارًا).',
      lesson: 'داوم على الاستغفار في كل حال تجد فرجاً وطمأنينة.',
      badge: 'حكمة قرآنية',
    ),
    DailyStoryItem(
      title: 'الذكر حياة للقلب',
      body:
          'مَثَلُ الَّذِي يَذْكُرُ رَبَّهُ وَالَّذِي لَا يَذْكُرُهُ مَثَلُ الْحَيِّ وَالْمَيِّتِ.',
      lesson: 'اجعل لسانك رطباً بذكر الله في الصباح والمساء.',
      badge: 'حديث شريف',
    ),
    DailyStoryItem(
      title: 'الصلاة على النبي ﷺ',
      body:
          'من صلى على النبي ﷺ صلاةً واحدة صلى الله عليه بها عشراً.',
      lesson: 'أكثر من الصلاة والسلام على رسول الله ﷺ خاصة يوم الجمعة.',
      badge: 'فضل وسنة',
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

    final epochDay = DateUtils.dateOnly(now).millisecondsSinceEpoch ~/
        const Duration(days: 1).inMilliseconds;
    final story = _stories[epochDay % _stories.length];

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
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: Colors.white.withOpacity(0.18),
                child: Icon(
                  isMorning ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                  color: Colors.white,
                  size: 28,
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
                        fontSize: 20 * widget.appFontScale * widget.largeTextScale,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                      style: GoogleFonts.amiri(
                        fontSize: 18 * widget.appFontScale * widget.largeTextScale,
                        color: Colors.white.withOpacity(0.95),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'إحصائياتك اليومية والتراكمية',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize: 15.5 * widget.appFontScale * widget.largeTextScale,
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
                        fontSize: 12 * widget.appFontScale * widget.smallTextScale,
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
                          fontSize: 14.5 * widget.appFontScale * widget.largeTextScale,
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
          'أقسام الأذكار والأدعية',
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
          children: List.generate(AdhkarBundleRepository.categories.length, (i) {
            final cat = AdhkarBundleRepository.categories[i];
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
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: widget.onWirdCompleted,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('إتمام ورد اليوم'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: widget.onOpenAlerts,
                icon: const Icon(Icons.tune_rounded),
                label: const Text('الورد والتنبيهات'),
              ),
            ),
          ],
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
                        fontSize: 16.5 * widget.appFontScale * widget.largeTextScale,
                        fontWeight: FontWeight.bold,
                        color: gold,
                      ),
                    ),
                    Text(
                      story.badge,
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize: 12 * widget.appFontScale,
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
  List<DhikrRecord> _records = const [];
  String? _playingId;
  String _selectedReciter = 'الشيخ مشاري العفاسي';

  static const Map<String, String> _reciterUrls = {
    'الشيخ مشاري العفاسي': 'https://server8.mp3quran.net/afs/112.mp3',
    'الشيخ محمد ديوف': 'https://server8.mp3quran.net/018.mp3',
    'الشيخ ماهر المعيقلي': 'https://server12.mp3quran.net/maher/112.mp3',
  };

  @override
  void initState() {
    super.initState();
    _selectedCatIdx = widget.initialCategoryIndex
        .clamp(0, AdhkarBundleRepository.categories.length - 1);
    _loadData();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingId = null);
    });
  }

  @override
  void didUpdateWidget(covariant AdhkarCatalogTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategoryIndex != widget.initialCategoryIndex) {
      setState(() {
        _selectedCatIdx = widget.initialCategoryIndex
            .clamp(0, AdhkarBundleRepository.categories.length - 1);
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
    final all = await AdhkarBundleRepository.loadAll();
    if (!mounted) return;
    setState(() {
      _records = all;
      _loading = false;
    });
  }

  Future<void> _togglePlay(DhikrRecord entry) async {
    if (_playingId == entry.id) {
      await _audioPlayer.stop();
      if (mounted) setState(() => _playingId = null);
      return;
    }

    try {
      await _audioPlayer.stop();
      if (entry.isLocalAsset) {
        await _audioPlayer.play(AssetSource(entry.normalizedAssetPath));
      } else if (entry.audioUrl.isNotEmpty) {
        await _audioPlayer.play(UrlSource(entry.audioUrl));
      } else {
        final fallbackUrl = _reciterUrls[_selectedReciter] ??
            'https://server8.mp3quran.net/afs/112.mp3';
        await _audioPlayer.play(UrlSource(fallbackUrl));
      }
      if (mounted) setState(() => _playingId = entry.id);
    } catch (_) {
      final reciterUrl = _reciterUrls[_selectedReciter] ??
          'https://server8.mp3quran.net/afs/112.mp3';
      try {
        await _audioPlayer.play(UrlSource(reciterUrl));
        if (mounted) setState(() => _playingId = entry.id);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تشغيل الصوت حالياً')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final cats = AdhkarBundleRepository.categories;
    final activeCat = cats[_selectedCatIdx];
    final items =
        _records.where((r) => r.category == activeCat).toList(growable: false);

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            scrollDirection: Axis.horizontal,
            itemCount: cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(
                cats[i],
                style: TextStyle(fontFamily: widget.fontFamily),
              ),
              selected: i == _selectedCatIdx,
              onSelected: (_) => setState(() => _selectedCatIdx = i),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              Icon(Icons.record_voice_over_rounded, color: primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedReciter,
                  items: _reciterUrls.keys
                      .map((name) => DropdownMenuItem(
                            value: name,
                            child: Text(
                              'القارئ / الشيخ: $name',
                              style: TextStyle(fontFamily: widget.fontFamily),
                            ),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedReciter = val);
                  },
                ),
              ),
            ],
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
                    final isPlaying = _playingId == item.id;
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
                                    TextButton.icon(
                                      onPressed: () => _togglePlay(item),
                                      icon: Icon(
                                        isPlaying
                                            ? Icons.stop_circle_rounded
                                            : Icons.play_circle_fill_rounded,
                                        color: primary,
                                      ),
                                      label: Text(
                                        isPlaying
                                            ? 'إيقاف'
                                            : 'تشغيل ($_selectedReciter)',
                                        style: TextStyle(
                                          fontFamily: widget.fontFamily,
                                          fontSize: 12 * widget.appFontScale,
                                        ),
                                      ),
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

  String _selectedPhrase = _groups.first;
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
                  'اختر مجموعة الذكر / التسبيح',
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
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: GestureDetector(
            onTap: _tapBead,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    cardColor,
                    primary.withOpacity(isDark ? 0.25 : 0.12),
                  ],
                ),
                border: Border.all(color: gold, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: primary.withOpacity(0.22),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.fingerprint, size: 34, color: gold),
                  const SizedBox(height: 6),
                  Text(
                    '$_count',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontSize: 44 * widget.appFontScale,
                      fontWeight: FontWeight.bold,
                      color: primary,
                    ),
                  ),
                  Text(
                    'اضغط للتسبيح',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontSize: 12.5 * widget.appFontScale,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton.icon(
            onPressed: _resetBeads,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('تصفير العداد'),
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
                        width: 240,
                        height: 240,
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
                                size: 78, color: primary),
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

class AlertsWirdAndAppearanceTab extends StatefulWidget {
  final String themeMode;
  final String fontFamily;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final bool showOrnamentation;
  final bool wirdEnabled;
  final int intervalMinutes;
  final String notificationShape;
  final String notificationColorName;
  final double notificationSizeScale;
  final Future<void> Function({
    String? themeMode,
    String? fontFamily,
    double? appFontScale,
    double? largeTextScale,
    double? smallTextScale,
    bool? showOrnamentation,
    bool? wirdEnabled,
    int? intervalMinutes,
    String? notificationShape,
    String? notificationColorName,
    double? notificationSizeScale,
  }) onUpdatePrefs;
  final Future<void> Function() onRequestOverlayPermission;
  final VoidCallback onOpenFullSettings;

  const AlertsWirdAndAppearanceTab({
    super.key,
    required this.themeMode,
    required this.fontFamily,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.showOrnamentation,
    required this.wirdEnabled,
    required this.intervalMinutes,
    required this.notificationShape,
    required this.notificationColorName,
    required this.notificationSizeScale,
    required this.onUpdatePrefs,
    required this.onRequestOverlayPermission,
    required this.onOpenFullSettings,
  });

  @override
  State<AlertsWirdAndAppearanceTab> createState() =>
      _AlertsWirdAndAppearanceTabState();
}

class _AlertsWirdAndAppearanceTabState
    extends State<AlertsWirdAndAppearanceTab> {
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

  bool _adhanMaster = true;
  bool _adhanAudio = true;
  Set<String> _disabledPrayers = <String>{};

  @override
  void initState() {
    super.initState();
    _loadAdhanState();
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
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'تفعيل الورد وتنبيهات الأذكار',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  value: widget.wirdEnabled,
                  onChanged: (v) => widget.onUpdatePrefs(wirdEnabled: v),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  value: selectedInterval,
                  decoration: const InputDecoration(
                    labelText: 'فترة تكرار الإشعار والورد (5 دقائق ومضاعفاتها)',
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
                  'شكل الإشعار ولونه وحجمه',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: textColor,
                  ),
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
                        value: 'بطاقة عصرية', child: Text('بطاقة عصرية')),
                    DropdownMenuItem(
                        value: 'شريط علوي', child: Text('شريط علوي')),
                    DropdownMenuItem(
                        value: 'نافذة منبثقة', child: Text('نافذة منبثقة')),
                  ],
                  onChanged: (v) {
                    if (v != null) widget.onUpdatePrefs(notificationShape: v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: widget.notificationColorName,
                  decoration: const InputDecoration(
                    labelText: 'لون الإشعار والسمة',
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
                const SizedBox(height: 10),
                Text(
                  'حجم الإشعار: ${(widget.notificationSizeScale * 100).round()}%',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                Slider(
                  value: widget.notificationSizeScale.clamp(0.8, 1.4),
                  min: 0.8,
                  max: 1.4,
                  onChanged: (v) =>
                      widget.onUpdatePrefs(notificationSizeScale: v),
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
                  'التحكم بالأذان وتجربة التشغيل',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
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
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            AdhanNotificationController.triggerAdhanAlert(
                          prayerName: 'المغرب',
                          scheduledTimeLabel: '05:36 م',
                        ),
                        icon: const Icon(Icons.mosque_rounded),
                        label: const Text('تجربة تشغيل الأذان'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            AdhanNotificationController.dismissActiveAlert(
                          stopAudio: true,
                        ),
                        icon: const Icon(Icons.volume_off_rounded),
                        label: const Text('إيقاف الأذان'),
                      ),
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
                  'الخط والسمة والحجم (فوري على كل الشاشات)',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('نهاري'),
                      selected: widget.themeMode == 'light',
                      onSelected: (_) =>
                          widget.onUpdatePrefs(themeMode: 'light'),
                    ),
                    ChoiceChip(
                      label: const Text('ليلي'),
                      selected: widget.themeMode == 'dark',
                      onSelected: (_) =>
                          widget.onUpdatePrefs(themeMode: 'dark'),
                    ),
                    ChoiceChip(
                      label: const Text('تلقائي'),
                      selected: widget.themeMode == 'system',
                      onSelected: (_) =>
                          widget.onUpdatePrefs(themeMode: 'system'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: widget.fontFamily,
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
                    if (v != null) widget.onUpdatePrefs(fontFamily: v);
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'مقياس الخط العام: ${(widget.appFontScale * 100).round()}%',
                  style: TextStyle(color: textColor),
                ),
                Slider(
                  value: widget.appFontScale.clamp(0.8, 1.5),
                  min: 0.8,
                  max: 1.5,
                  onChanged: (v) => widget.onUpdatePrefs(appFontScale: v),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.layers_rounded, color: primary),
                  title: const Text('صلاحية الظهور فوق التطبيقات'),
                  onTap: widget.onRequestOverlayPermission,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.settings_rounded, color: primary),
                  title: const Text('الإعدادات التفصيلية الكاملة'),
                  onTap: widget.onOpenFullSettings,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.share_rounded, color: primary),
                  title: const Text('مشاركة التطبيق'),
                  onTap: () => Share.share(
                    'تطبيق أذكاري — للأذكار اليومية، المسبحة، الورد، والقبلة.',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
