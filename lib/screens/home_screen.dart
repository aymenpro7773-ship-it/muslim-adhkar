import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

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
import '../services/notification_service.dart';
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
    _settingsSub?.cancel();
    _adhanAlertSub?.cancel();
    super.dispose();
  }

  Future<List<PrayerSlot>> _loadPrayerTimeOfDayMap() async {
    return const [
      PrayerSlot('الفجر', TimeOfDay(hour: 5, minute: 5)),
      PrayerSlot('الظهر', TimeOfDay(hour: 12, minute: 2)),
      PrayerSlot('العصر', TimeOfDay(hour: 15, minute: 15)),
      PrayerSlot('المغرب', TimeOfDay(hour: 17, minute: 36)),
      PrayerSlot('العشاء', TimeOfDay(hour: 18, minute: 55)),
    ];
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

  @override
  Widget build(BuildContext context) {
    final effectiveTheme = _buildEffectiveTheme(context);
    final bool isDark = effectiveTheme.brightness == Brightness.dark;
    final Color primary = effectiveTheme.colorScheme.primary;
    final Color cardColor = effectiveTheme.cardColor;
    final Color bgColor = effectiveTheme.scaffoldBackgroundColor;

    final List<Widget> tabs = [
      TodayDashboardTab(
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
      AdhkarSectionTab(
        initialSectionIndex: _adhkarSectionIndex,
        onDhikrCompleted: _recordDhikrCompletion,
      ),
      TasbihCounterTab(
        initialCount: _totalTasbihCount,
        onCountChanged: (newTotal) {
          if (mounted) setState(() => _totalTasbihCount = newTotal);
        },
      ),
      AlertsControlTab(
        config: _config,
        onRequestOverlayPermission: _requestOverlayPermission,
        onOpenFullSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ).then((_) => _loadStatsAndConfig());
        },
      ),
      MoreSettingsHubTab(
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

class AdhkarSectionTab extends StatefulWidget {
  final int initialSectionIndex;
  final Future<void> Function() onDhikrCompleted;

  const AdhkarSectionTab({
    super.key,
    required this.initialSectionIndex,
    required this.onDhikrCompleted,
  });

  @override
  State<AdhkarSectionTab> createState() => _AdhkarSectionTabState();
}

class _AdhkarSectionTabState extends State<AdhkarSectionTab> {
  int _selectedSection = 0;
  bool _loading = true;
  List<DhikrRecord> _allRecords = const [];

  @override
  void initState() {
    super.initState();
    _selectedSection =
        widget.initialSectionIndex.clamp(0, AdhkarBundleRepository.categories.length - 1);
    _loadBundle();
  }

  @override
  void didUpdateWidget(covariant AdhkarSectionTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSectionIndex != widget.initialSectionIndex) {
      setState(() {
        _selectedSection = widget.initialSectionIndex
            .clamp(0, AdhkarBundleRepository.categories.length - 1);
      });
    }
  }

  Future<void> _loadBundle() async {
    setState(() => _loading = true);
    try {
      final records = await AdhkarBundleRepository.loadAll();
      if (!mounted) return;
      setState(() {
        _allRecords = records;
        _loading = false;
      });
    } catch (_) {
      final fallback = AdhkarBundleRepository.buildDefaultBundle();
      if (!mounted) return;
      setState(() {
        _allRecords = fallback;
        _loading = false;
      });
    }
  }

  Future<void> _restoreDefaultBundle() async {
    setState(() => _loading = true);
    final restored = await AdhkarBundleRepository.restoreDefaults();
    if (!mounted) return;
    setState(() {
      _allRecords = restored;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final categories = AdhkarBundleRepository.categories;
    final activeCategory = categories[_selectedSection];
    final items = _allRecords
        .where((r) => r.category == activeCategory)
        .toList(growable: false);

    return Column(
      children: [
        SizedBox(
          height: 54,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final selected = i == _selectedSection;
              return ChoiceChip(
                label: Text(categories[i]),
                selected: selected,
                selectedColor: primary.withOpacity(0.2),
                onSelected: (_) => setState(() => _selectedSection = i),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$activeCategory (${items.length})',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  color: primary,
                ),
              ),
              TextButton.icon(
                onPressed: _restoreDefaultBundle,
                icon: const Icon(Icons.restore_rounded, size: 18),
                label: const Text('استعادة الأذكار الافتراضية'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : items.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد أذكار في هذا القسم حالياً',
                        style: GoogleFonts.cairo(color: subtextColor),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final entry = items[i];
                        return Card(
                          color: cardColor,
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  entry.text,
                                  style: GoogleFonts.amiri(
                                    fontSize: 19,
                                    height: 1.75,
                                    color: textColor,
                                  ),
                                ),
                                if (entry.reward.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    entry.reward,
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: subtextColor,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'التكرار: ${entry.count}',
                                      style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.bold,
                                        color: primary,
                                      ),
                                    ),
                                    TextButton.icon(
                                      onPressed: widget.onDhikrCompleted,
                                      icon: const Icon(
                                          Icons.check_circle_outline),
                                      label: const Text('تم الذكر'),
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

class TasbihCounterTab extends StatefulWidget {
  final int initialCount;
  final ValueChanged<int> onCountChanged;

  const TasbihCounterTab({
    super.key,
    required this.initialCount,
    required this.onCountChanged,
  });

  @override
  State<TasbihCounterTab> createState() => _TasbihCounterTabState();
}

class _TasbihCounterTabState extends State<TasbihCounterTab> {
  static const String _tasbihPrefsKey = 'azkari_tasbih_counter_v1';
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _count = widget.initialCount;
    _loadSavedCount();
  }

  @override
  void didUpdateWidget(covariant TasbihCounterTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCount > _count) {
      _count = widget.initialCount;
    }
  }

  Future<void> _loadSavedCount() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_tasbihPrefsKey) ?? 0;
    final fromHub = await AzkariHubService.getTasbihCount();
    final best = saved > fromHub ? saved : fromHub;
    if (!mounted) return;
    if (best > _count) {
      setState(() => _count = best);
      widget.onCountChanged(_count);
    }
  }

  Future<void> _increment() async {
    final next = _count + 1;
    setState(() => _count = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_tasbihPrefsKey, next);
    await AzkariHubService.recordDailyActivity(tasbihDelta: 1);
    widget.onCountChanged(next);
  }

  Future<void> _reset() async {
    setState(() => _count = 0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_tasbihPrefsKey, 0);
    widget.onCountChanged(0);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'سبحان الله وبحمده',
                  style: GoogleFonts.amiri(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '$_count',
                  style: GoogleFonts.cairo(
                    fontSize: 44,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _increment,
                  icon: const Icon(Icons.fingerprint, size: 26),
                  label: const Text('تسبيح'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _reset,
                  child: const Text('تصفير العداد'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AlertsControlTab extends StatelessWidget {
  final AzkariSettingsConfig config;
  final Future<void> Function() onRequestOverlayPermission;
  final VoidCallback onOpenFullSettings;

  const AlertsControlTab({
    super.key,
    required this.config,
    required this.onRequestOverlayPermission,
    required this.onOpenFullSettings,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.mosque_rounded, color: primary),
            title: Text(
              'تجربة تنبيه الأذان الآن',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            subtitle: const Text('عرض بطاقة الأذان والفضل والذكر فوراً'),
            onTap: () => AdhanNotificationController.triggerAdhanAlert(
              prayerName: 'المغرب',
              scheduledTimeLabel: '05:36 م',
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
            onTap: onRequestOverlayPermission,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.settings_rounded, color: primary),
            title: Text(
              'فتح إعدادات الأذان والتنبيهات التفصيلية',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            onTap: onOpenFullSettings,
          ),
        ),
      ],
    );
  }
}

class TodayDashboardTab extends StatefulWidget {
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
  List<PrayerSlot> _prayerSlots = const [
    PrayerSlot('الفجر', TimeOfDay(hour: 5, minute: 5)),
    PrayerSlot('الشروق', TimeOfDay(hour: 6, minute: 22)),
    PrayerSlot('الظهر', TimeOfDay(hour: 12, minute: 2)),
    PrayerSlot('العصر', TimeOfDay(hour: 15, minute: 15)),
    PrayerSlot('المغرب', TimeOfDay(hour: 17, minute: 36)),
    PrayerSlot('العشاء', TimeOfDay(hour: 18, minute: 55)),
  ];

  static const List<DailyStoryItem> _fallbackStories = [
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
        _prayerSlots = computed;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _locationLabel = 'توقيت تقريبي حسب المنطقة الزمنية');
    }
  }

  TimeOfDay _toTimeOfDay(double h) {
    final normalized = ((h % 24.0) + 24.0) % 24.0;
    int hour24 = normalized.floor();
    int minute = ((normalized - hour24) * 60.0).round();
    if (minute == 60) {
      minute = 0;
      hour24 = (hour24 + 1) % 24;
    }
    return TimeOfDay(hour: hour24, minute: minute);
  }

  String _formatPrayerSlot(TimeOfDay tod) {
    final period = tod.hour >= 12 ? 'م' : 'ص';
    int hour12 = tod.hour % 12;
    if (hour12 == 0) hour12 = 12;
    return '${hour12.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')} $period';
  }

  List<PrayerSlot> _computeApproximatePrayers(double lat, double lng) {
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

    return [
      PrayerSlot('الفجر', _toTimeOfDay(fajr)),
      PrayerSlot('الشروق', _toTimeOfDay(sunrise)),
      PrayerSlot('الظهر', _toTimeOfDay(solarNoon)),
      PrayerSlot('العصر', _toTimeOfDay(asr)),
      PrayerSlot('المغرب', _toTimeOfDay(sunset)),
      PrayerSlot('العشاء', _toTimeOfDay(isha)),
    ];
  }

  String _getHijriLabel(DateTime date) {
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
      return '${h.$3} $mName ${h.$1} هـ';
    } catch (_) {
      return 'التاريخ الهجري';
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

  DailyStoryItem _getDailyStory(DateTime now) {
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
    final hijriLabel = _getHijriLabel(now);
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
      ('أذكار بعد الصلاة', Icons.mosque_outlined, 2),
      ('الرقية الشرعية', Icons.shield_outlined, 3),
      ('الكهف والجمعة', Icons.menu_book_outlined, 4),
      ('أدعية مأثورة', Icons.auto_awesome_outlined, 5),
      ('الاستخارة', Icons.star_outline_rounded, 6),
      ('دعاء السفر', Icons.flight_takeoff_rounded, 7),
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
                            '$hijriLabel • $_locationLabel',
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
                  children: _prayerSlots.map((slot) {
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
                            slot.prayerName,
                            style: _styledText(
                              13 * smallScale,
                              weight: FontWeight.bold,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatPrayerSlot(slot.time),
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
              dailyStory.badge,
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

class MoreSettingsHubTab extends StatelessWidget {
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
                    DropdownMenuItem(
                        value: 'Tajawal', child: Text('تجوال (Tajawal)')),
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
