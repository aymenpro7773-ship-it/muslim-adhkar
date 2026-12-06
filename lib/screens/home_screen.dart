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

class _DhikrEntry {
  final String id;
  final String category;
  final String text;
  final int count;
  final String reward;
  final String audioUrl;

  const _DhikrEntry({
    required this.id,
    required this.category,
    required this.text,
    required this.count,
    required this.reward,
    required this.audioUrl,
  });

  factory _DhikrEntry.fromJson(Map<String, dynamic> map, int index) {
    return _DhikrEntry(
      id: (map['id'] ?? 'item_$index').toString(),
      category: (map['category'] ?? 'أذكار متنوعة').toString(),
      text: (map['text'] ?? '').toString(),
      count: (map['count'] as num?)?.toInt() ?? 1,
      reward: (map['reward'] ?? '').toString(),
      audioUrl: (map['audio_url'] ?? map['audioUrl'] ?? '').toString(),
    );
  }
}

class _HijriDayEvent {
  final int month;
  final int day;
  final String title;
  final String detail;

  const _HijriDayEvent({
    required this.month,
    required this.day,
    required this.title,
    required this.detail,
  });
}

class _DailyStory {
  final String title;
  final String summary;
  final String fullText;
  final String benefit;

  const _DailyStory({
    required this.title,
    required this.summary,
    required this.fullText,
    required this.benefit,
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
  static const String _prefsKey = 'azkari_six_tabs_prefs_v1';

  int _tabIndex = 0; // 0: اليوم, 1: الأذكار, 2: المسبحة, 3: القبلة, 4: الإشعار, 5: الإعدادات
  int _selectedAdhkarCatIndex = 0;

  Map<String, int> _stats = const {
    'adhkarCompleted': 0,
    'tasbihCount': 0,
    'wirdCompleted': 0,
    'storiesRead': 0,
    'activeDays': 1,
  };

  // المظهر والخطوط
  String _themeMode = 'dark';
  String _fontFamily = 'Cairo';
  double _appFontScale = 1.0;
  double _largeTextScale = 1.05;
  double _smallTextScale = 0.95;
  bool _showOrnamentation = true;

  // الإشعار المخصص (5 أشكال + مكان + لون + حجم + زخرفة + وقت + محاكاة)
  bool _notifEnabled = true;
  int _intervalMinutes = 15;
  int _shapeIndex = 0; // 0..4
  String _placement = 'وسط الشاشة'; // أعلى الشاشة | وسط الشاشة | أسفل الشاشة
  String _colorName = 'زمردي';
  double _notifSizeScale = 1.0;
  bool _notifDecoration = true;
  bool _showCustomAlert = false;
  String _customAlertText =
      'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
  Timer? _periodicAlertTimer;

  StreamSubscription<AdhanAlertPayload?>? _adhanSub;
  StreamSubscription<List<DailyActivityRecord>>? _historySub;
  AdhanAlertPayload? _activeAdhanPayload;

  static const List<String> _fiveShapes = [
    '1. أبيض أسطواني بحواف نيون',
    '2. بطاقة مزخرفة',
    '3. شريط مدمج',
    '4. إشعار جانبي',
    '5. نافذة ذكر كاملة',
  ];

  @override
  void initState() {
    super.initState();
    _hideBlackOverlay();
    _loadPrefsAndStats();
    _activeAdhanPayload = AdhanNotificationController.currentAlert;
    _adhanSub =
        AdhanNotificationController.activeAlertStream.listen((payload) {
      if (!mounted) return;
      setState(() => _activeAdhanPayload = payload);
    });
    _historySub = AzkariHubService.historyStream.listen((_) {
      _refreshStats();
    });
    AdhanNotificationController.startBackgroundWatch(
      loadPrayerTimesFn: _loadPrayerSlots,
    );
  }

  @override
  void dispose() {
    _periodicAlertTimer?.cancel();
    _adhanSub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }

  Future<void> _hideBlackOverlay() async {
    try {
      await _overlayChannel.invokeMethod('hideOverlay');
    } catch (_) {}
    try {
      await _overlayChannel.invokeMethod('stopOverlayService');
    } catch (_) {}
  }

  Future<List<PrayerSlot>> _loadPrayerSlots() async {
    final map = await AzkariHubService.loadPrayerTimes();
    return map.entries
        .map((e) => PrayerSlot(e.key, e.value))
        .toList(growable: false);
  }

  Future<void> _refreshStats() async {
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

  void _restartPeriodicTimer() {
    _periodicAlertTimer?.cancel();
    if (!_notifEnabled) return;
    final mins = _intervalMinutes.clamp(5, 240);
    _periodicAlertTimer = Timer.periodic(Duration(minutes: mins), (_) {
      if (!mounted) return;
      _simulateCustomNotification(
        text: 'تذكير الورد (كل $mins دقيقة): أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ',
      );
    });
  }

  Future<void> _simulateCustomNotification({String? text}) async {
    await _hideBlackOverlay();
    try {
      await _overlayChannel.invokeMethod('showCustomOverlay', {
        'text': text ?? _customAlertText,
        'shapeIndex': _shapeIndex,
        'placement': _placement,
        'colorName': _colorName,
        'sizeScale': _notifSizeScale,
        'decoration': _notifDecoration,
      });
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      if (text != null && text.trim().isNotEmpty) {
        _customAlertText = text.trim();
      }
      _showCustomAlert = true;
    });
  }

  Future<void> _loadPrefsAndStats() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) {
          _themeMode = (map['themeMode'] as String?) ?? _themeMode;
          _fontFamily = (map['fontFamily'] as String?) ?? _fontFamily;
          _appFontScale =
              ((map['appFontScale'] as num?) ?? _appFontScale).toDouble();
          _largeTextScale =
              ((map['largeTextScale'] as num?) ?? _largeTextScale).toDouble();
          _smallTextScale =
              ((map['smallTextScale'] as num?) ?? _smallTextScale).toDouble();
          _showOrnamentation =
              (map['showOrnamentation'] as bool?) ?? _showOrnamentation;
          _notifEnabled = (map['notifEnabled'] as bool?) ?? _notifEnabled;
          _intervalMinutes =
              (map['intervalMinutes'] as int?) ?? _intervalMinutes;
          _shapeIndex =
              ((map['shapeIndex'] as int?) ?? _shapeIndex).clamp(0, 4);
          _placement = (map['placement'] as String?) ?? _placement;
          _colorName = (map['colorName'] as String?) ?? _colorName;
          _notifSizeScale =
              ((map['notifSizeScale'] as num?) ?? _notifSizeScale).toDouble();
          _notifDecoration =
              (map['notifDecoration'] as bool?) ?? _notifDecoration;
        }
      } catch (_) {}
    }

    _restartPeriodicTimer();
    await _refreshStats();
  }

  Future<void> _savePrefs({
    String? themeMode,
    String? fontFamily,
    double? appFontScale,
    double? largeTextScale,
    double? smallTextScale,
    bool? showOrnamentation,
    bool? notifEnabled,
    int? intervalMinutes,
    int? shapeIndex,
    String? placement,
    String? colorName,
    double? notifSizeScale,
    bool? notifDecoration,
  }) async {
    setState(() {
      if (themeMode != null) _themeMode = themeMode;
      if (fontFamily != null) _fontFamily = fontFamily;
      if (appFontScale != null) _appFontScale = appFontScale;
      if (largeTextScale != null) _largeTextScale = largeTextScale;
      if (smallTextScale != null) _smallTextScale = smallTextScale;
      if (showOrnamentation != null) _showOrnamentation = showOrnamentation;
      if (notifEnabled != null) _notifEnabled = notifEnabled;
      if (intervalMinutes != null) _intervalMinutes = intervalMinutes;
      if (shapeIndex != null) _shapeIndex = shapeIndex.clamp(0, 4);
      if (placement != null) _placement = placement;
      if (colorName != null) _colorName = colorName;
      if (notifSizeScale != null) _notifSizeScale = notifSizeScale;
      if (notifDecoration != null) _notifDecoration = notifDecoration;
    });

    _restartPeriodicTimer();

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
        'notifEnabled': _notifEnabled,
        'intervalMinutes': _intervalMinutes,
        'shapeIndex': _shapeIndex,
        'placement': _placement,
        'colorName': _colorName,
        'notifSizeScale': _notifSizeScale,
        'notifDecoration': _notifDecoration,
      }),
    );
  }

  Future<void> _requestOverlayPermission() async {
    try {
      await _overlayChannel.invokeMethod('requestOverlayPermission');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى تفعيل صلاحية الظهور فوق التطبيقات من إعدادات الهاتف'),
        ),
      );
    }
  }

  Color _resolveColor(bool isDark) {
    switch (_colorName) {
      case 'ذهبي':
        return isDark ? AppColors.darkGold : AppColors.warmGold;
      case 'فيروزي':
        return const Color(0xFF0D9488);
      case 'كحلي':
        return const Color(0xFF2563EB);
      case 'زمردي':
      default:
        return isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    }
  }

  ThemeData _buildTheme(BuildContext context) {
    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final useDark =
        _themeMode == 'dark' || (_themeMode == 'system' && platformDark);
    final scale = _appFontScale.clamp(0.8, 1.5);
    final base = useDark
        ? AppTheme.darkTheme(scale, fontFamily: _fontFamily)
        : AppTheme.lightTheme(scale, fontFamily: _fontFamily);
    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(primary: _resolveColor(useDark)),
    );
  }

  Widget _buildCustomAlertCard(Color accent) {
    final s = _notifSizeScale.clamp(0.8, 1.4);
    final idx = _shapeIndex.clamp(0, 4);

    BorderRadius radius;
    EdgeInsets pad;
    switch (idx) {
      case 0:
        radius = BorderRadius.circular(38);
        pad = EdgeInsets.symmetric(horizontal: 18 * s, vertical: 14 * s);
        break;
      case 1:
        radius = BorderRadius.circular(22);
        pad = EdgeInsets.all(16 * s);
        break;
      case 2:
        radius = BorderRadius.circular(14);
        pad = EdgeInsets.symmetric(horizontal: 14 * s, vertical: 10 * s);
        break;
      case 3:
        radius = const BorderRadius.horizontal(
          right: Radius.circular(24),
          left: Radius.circular(10),
        );
        pad = EdgeInsets.all(14 * s);
        break;
      case 4:
      default:
        radius = BorderRadius.circular(26);
        pad = EdgeInsets.all(20 * s);
        break;
    }

    return Material(
      elevation: 12,
      color: Colors.transparent,
      borderRadius: radius,
      child: Container(
        padding: pad,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          border: Border.all(
            color: accent,
            width: _notifDecoration ? 2.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.28),
              blurRadius: _notifDecoration ? 18 : 8,
              spreadRadius: _notifDecoration ? 1.5 : 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (_notifDecoration)
                  Icon(Icons.auto_awesome_rounded, color: accent, size: 20 * s),
                if (_notifDecoration) const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_fiveShapes[idx]} • $_placement',
                    style: TextStyle(
                      fontFamily: _fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 13 * s * _appFontScale,
                      color: accent,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, color: Colors.black54),
                  onPressed: () => setState(() => _showCustomAlert = false),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _customAlertText,
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: (idx == 4 ? 22 : 19) * s * _appFontScale,
                height: 1.65,
                color: const Color(0xFF102A22),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => setState(() => _showCustomAlert = false),
                  child: const Text('لاحقاً'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: accent),
                  onPressed: () async {
                    setState(() => _showCustomAlert = false);
                    await AzkariHubService.recordDailyActivity(wirdDelta: 1);
                    await _refreshStats();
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
    final theme = _buildTheme(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final cardColor = theme.cardColor;
    final bgColor = theme.scaffoldBackgroundColor;

    final tabs = <Widget>[
      // 0: اليوم
      TodayTab(
        stats: _stats,
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        showOrnamentation: _showOrnamentation,
        notifEnabled: _notifEnabled,
        intervalMinutes: _intervalMinutes,
        onOpenAdhkarSection: (idx) {
          setState(() {
            _selectedAdhkarCatIndex = idx;
            _tabIndex = 1;
          });
        },
        onOpenTasbih: () => setState(() => _tabIndex = 2),
        onOpenQibla: () => setState(() => _tabIndex = 3),
        onOpenNotif: () => setState(() => _tabIndex = 4),
        onSimulateCustomAlert: () => _simulateCustomNotification(),
        onStoryRead: () async {
          await AzkariHubService.recordDailyActivity(storiesDelta: 1);
          await _refreshStats();
        },
      ),
      // 1: الأذكار
      AdhkarTab(
        initialCategoryIndex: _selectedAdhkarCatIndex,
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        onDhikrDone: () async {
          await AzkariHubService.recordDailyActivity(adhkarDelta: 1);
          await _refreshStats();
        },
      ),
      // 2: المسبحة
      TasbihTab(
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        onTasbihUpdated: (_) => _refreshStats(),
      ),
      // 3: القبلة (تبويب مستقل)
      QiblaTab(
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
      ),
      // 4: الإشعار (تبويب مستقل)
      NotificationControlTab(
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        notifEnabled: _notifEnabled,
        intervalMinutes: _intervalMinutes,
        shapeIndex: _shapeIndex,
        shapes: _fiveShapes,
        placement: _placement,
        colorName: _colorName,
        notifSizeScale: _notifSizeScale,
        notifDecoration: _notifDecoration,
        onSavePrefs: _savePrefs,
        onSimulate: () => _simulateCustomNotification(),
        onRequestOverlay: _requestOverlayPermission,
      ),
      // 5: الإعدادات (تبويب مستقل)
      SettingsHubTab(
        themeMode: _themeMode,
        fontFamily: _fontFamily,
        appFontScale: _appFontScale,
        largeTextScale: _largeTextScale,
        smallTextScale: _smallTextScale,
        showOrnamentation: _showOrnamentation,
        onSavePrefs: _savePrefs,
        onRequestOverlay: _requestOverlayPermission,
        onOpenFullSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ).then((_) => _loadPrefsAndStats());
        },
      ),
    ];

    Alignment align = Alignment.center;
    if (_placement == 'أعلى الشاشة') align = Alignment.topCenter;
    if (_placement == 'أسفل الشاشة') align = Alignment.bottomCenter;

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
                'أذكاري',
                style: TextStyle(
                  fontFamily: _fontFamily,
                  fontWeight: FontWeight.bold,
                  fontSize: 19 * _appFontScale * _largeTextScale,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: 'القبلة',
                  icon: const Icon(Icons.explore_outlined),
                  onPressed: () => setState(() => _tabIndex = 3),
                ),
                IconButton(
                  tooltip: 'الإشعار',
                  icon: const Icon(Icons.notifications_none_rounded),
                  onPressed: () => setState(() => _tabIndex = 4),
                ),
              ],
            ),
            body: Stack(
              children: [
                IndexedStack(
                  index: _tabIndex,
                  children: tabs,
                ),
                if (_activeAdhanPayload != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: AdhanBannerCard(
                      alert: _activeAdhanPayload!,
                      onDismissOnly: () =>
                          AdhanNotificationController.dismissActiveAlert(
                        stopAudio: true,
                      ),
                      onDisablePrayer: () => AdhanNotificationController
                          .disableThisPrayerFromAlert(
                        _activeAdhanPayload!.prayerName,
                      ),
                      onOpenTasbihOrDhikr: () async {
                        await AdhanNotificationController.dismissActiveAlert(
                          stopAudio: true,
                        );
                        if (mounted) {
                          setState(() {
                            _selectedAdhkarCatIndex = 2;
                            _tabIndex = 1;
                          });
                        }
                      },
                    ),
                  ),
                if (_showCustomAlert)
                  Align(
                    alignment: align,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: _buildCustomAlertCard(primary),
                    ),
                  ),
              ],
            ),
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: _tabIndex,
              type: BottomNavigationBarType.fixed,
              backgroundColor: cardColor,
              selectedItemColor: primary,
              unselectedItemColor:
                  isDark ? AppColors.darkSubtext : AppColors.lightSubtext,
              selectedLabelStyle: TextStyle(
                fontFamily: _fontFamily,
                fontWeight: FontWeight.bold,
                fontSize: 11 * _appFontScale * _smallTextScale,
              ),
              unselectedLabelStyle: TextStyle(
                fontFamily: _fontFamily,
                fontSize: 10.5 * _appFontScale * _smallTextScale,
              ),
              onTap: (i) => setState(() => _tabIndex = i),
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
                  icon: Icon(Icons.notifications_none_rounded),
                  activeIcon: Icon(Icons.notifications_rounded),
                  label: 'الإشعار',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.settings_outlined),
                  activeIcon: Icon(Icons.settings_rounded),
                  label: 'الإعدادات',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== 1. تبويب اليوم (هجري + حدث اليوم الهجري + قصة اليوم) ====================

class TodayTab extends StatefulWidget {
  final Map<String, int> stats;
  final String fontFamily;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final bool showOrnamentation;
  final bool notifEnabled;
  final int intervalMinutes;
  final void Function(int catIndex) onOpenAdhkarSection;
  final VoidCallback onOpenTasbih;
  final VoidCallback onOpenQibla;
  final VoidCallback onOpenNotif;
  final VoidCallback onSimulateCustomAlert;
  final Future<void> Function() onStoryRead;

  const TodayTab({
    super.key,
    required this.stats,
    required this.fontFamily,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.showOrnamentation,
    required this.notifEnabled,
    required this.intervalMinutes,
    required this.onOpenAdhkarSection,
    required this.onOpenTasbih,
    required this.onOpenQibla,
    required this.onOpenNotif,
    required this.onSimulateCustomAlert,
    required this.onStoryRead,
  });

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  String _locText = 'تحديد الموقع تلقائياً';
  Map<String, TimeOfDay> _prayers =
      Map<String, TimeOfDay>.from(AzkariHubService.defaultPrayerTimesForToday());

  static const List<String> _sections = [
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

  // أحداث مرتبطة بالشهر واليوم الهجري تحديداً
  static const List<_HijriDayEvent> _hijriEvents = [
    _HijriDayEvent(
      month: 1,
      day: 1,
      title: 'غرة العام الهجري المبارك',
      detail: 'مبدأ التأريخ الهجري الذي أرّخ به الصحابة رضي الله عنهم هجرة النبي ﷺ إلى المدينة.',
    ),
    _HijriDayEvent(
      month: 1,
      day: 10,
      title: 'يوم عاشوراء',
      detail: 'يوم نجّى الله فيه موسى عليه السلام وقومه، ويُستحب صيامه وتكفيره للسنة الماضية.',
    ),
    _HijriDayEvent(
      month: 3,
      day: 12,
      title: 'شهر ربيع الأول والهجرة النبوية',
      detail: 'شهر وصول النبي ﷺ إلى المدينة المنورة وبناء مسجد قباء والمسجد النبوي.',
    ),
    _HijriDayEvent(
      month: 6,
      day: 25,
      title: '25 جمادى الآخرة في السجل الهجري',
      detail: 'تذكير بعمارة المساجد ونشر العلم والذكر في الأمصار الإسلامية عبر القرون.',
    ),
    _HijriDayEvent(
      month: 9,
      day: 17,
      title: 'غزوة بدر الكبرى — يوم الفرقان',
      detail: 'النصر الإلهي العظيم للمسلمين في السنة الثانية للهجرة.',
    ),
    _HijriDayEvent(
      month: 9,
      day: 21,
      title: 'فتح مكة المكرمة',
      detail: 'دخول النبي ﷺ مكة فاتحاً وتطهير البيت الحرام من الأصنام.',
    ),
    _HijriDayEvent(
      month: 12,
      day: 9,
      title: 'يوم عرفة',
      detail: 'ركن الحج الأعظم وصيامه لغير الحاج يكفّر سنة قبله وسنة بعده.',
    ),
    _HijriDayEvent(
      month: 12,
      day: 10,
      title: 'عيد الأضحى المبارك',
      detail: 'يوم النحر والتكبير والذكر والصلة في العاشر من ذي الحجة.',
    ),
  ];

  static const List<_DailyStory> _stories = [
    _DailyStory(
      title: 'الاستغفار وسعة الرزق',
      summary: 'قال تعالى: (فَقُلْتُ اسْتَغْفِرُوا رَبَّكُمْ إِنَّهُ كَانَ غَفَّارًا).',
      fullText:
          'جاء رجل إلى الحسن البصري يشكو القحط والجدب فقال: استغفر الله. وجاء آخر يشكو الفقر فقال: استغفر الله. ثم ذكر قوله تعالى عن نوح عليه السلام: فقلت استغفروا ربكم إنه كان غفارا يرسل السماء عليكم مدرارا.',
      benefit: 'الاستغفار سبب للفرج وتفريج الكروب وسعة الرزق.',
    ),
    _DailyStory(
      title: 'الذكر وطمأنينة القلب',
      summary: 'قال تعالى: (أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ).',
      fullText:
          'كان السلف الصالح يجدون في ذكر الله أنساً وحفظاً وطمأنينة، فإذا ضاق أمر أو عظمت حاجة لجؤوا إلى الذكر والدعاء والاستغفار فشرح الله صدورهم.',
      benefit: 'ذكر الله يحيي القلب ويذهب الوحشة والهم.',
    ),
    _DailyStory(
      title: 'فضل الصلاة على النبي ﷺ',
      summary: 'من صلى على النبي ﷺ صلاةً واحدة صلى الله عليه بها عشراً.',
      fullText:
          'سأل أبيّ بن كعب رضي الله عنه النبي ﷺ عن كثرة الصلاة عليه، فقال النبي ﷺ: إذن تُكفى همّك ويُغفر ذنبك.',
      benefit: 'الإكثار من الصلاة والسلام على النبي ﷺ كفاية للهم وغفران للذنب.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadLocationAndPrayers();
  }

  Future<void> _loadLocationAndPrayers() async {
    final saved = await AzkariHubService.loadPrayerTimes();
    if (mounted) setState(() => _prayers = saved);

    try {
      final serviceOn = await Geolocator.isLocationServiceEnabled();
      if (!serviceOn) return;
      var perm = await Geolocator.checkPermission();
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
      final calc = _calcPrayers(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _locText =
            'موقعك (${pos.latitude.toStringAsFixed(2)}°، ${pos.longitude.toStringAsFixed(2)}°)';
        _prayers = calc;
      });
    } catch (_) {}
  }

  TimeOfDay _fromHours(double h) {
    final n = ((h % 24.0) + 24.0) % 24.0;
    var hr = n.floor();
    var mn = ((n - hr) * 60.0).round();
    if (mn == 60) {
      mn = 0;
      hr = (hr + 1) % 24;
    }
    return TimeOfDay(hour: hr, minute: mn);
  }

  Map<String, TimeOfDay> _calcPrayers(double lat, double lng) {
    final now = DateTime.now();
    final doy = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final decl = 23.44 * math.sin((2 * math.pi / 365.0) * (doy - 81));
    final latR = lat * math.pi / 180.0;
    final declR = decl * math.pi / 180.0;
    final cosHa = ((math.cos(90.833 * math.pi / 180.0) -
                math.sin(latR) * math.sin(declR)) /
            (math.cos(latR) * math.cos(declR)))
        .clamp(-1.0, 1.0);
    final halfDay = (math.acos(cosHa) * 180.0 / math.pi) / 15.0;
    final tz = now.timeZoneOffset.inMinutes / 60.0;
    final noon = 12.0 + tz - (lng / 15.0);
    final sunrise = noon - halfDay;
    final sunset = noon + halfDay;

    return {
      'الفجر': _fromHours(sunrise - 1.35),
      'الظهر': _fromHours(noon),
      'العصر': _fromHours(noon + (halfDay * 0.58)),
      'المغرب': _fromHours(sunset),
      'العشاء': _fromHours(sunset + 1.35),
    };
  }

  (int year, int month, int day, String monthName) _toHijri(DateTime date) {
    final d = DateUtils.dateOnly(date);
    final a = ((14 - d.month) / 12).floor();
    final y = d.year + 4800 - a;
    final m = d.month + 12 * a - 3;
    final jd = d.day +
        ((153 * m + 2) / 5).floor() +
        365 * y +
        (y / 4).floor() -
        (y / 100).floor() +
        (y / 400).floor() -
        32045;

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
    final hMonth = ((24 * nextL) / 709).floor();
    final hDay = nextL - ((709 * hMonth) / 24).floor();
    final hYear = 30 * n + j - 30;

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
    final mName = (hMonth >= 1 && hMonth <= 12) ? months[hMonth - 1] : '';
    return (hYear, hMonth, hDay, mName);
  }

  _HijriDayEvent _resolveHijriEvent(int hMonth, int hDay) {
    for (final ev in _hijriEvents) {
      if (ev.month == hMonth && ev.day == hDay) return ev;
    }
    for (final ev in _hijriEvents) {
      if (ev.month == hMonth) {
        return _HijriDayEvent(
          month: hMonth,
          day: hDay,
          title: '$hDay ${_toHijri(DateTime.now()).$4} • ${ev.title}',
          detail: ev.detail,
        );
      }
    }
    return _HijriDayEvent(
      month: hMonth,
      day: hDay,
      title: 'ذكرى اليوم الهجري ($hDay ${_toHijri(DateTime.now()).$4})',
      detail: 'حرص المسلمون عبر العصور على إحياء أيام الشهور الهجرية بالذكر والقرآن وصلة الرحم.',
    );
  }

  String _fmtTime(TimeOfDay t) {
    final suffix = t.hour >= 12 ? 'م' : 'ص';
    var h12 = t.hour % 12;
    if (h12 == 0) h12 = 12;
    return '${h12.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} $suffix';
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
    final subColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final h = _toHijri(now);
    final hijriStr = '${h.$3} ${h.$4} ${h.$1} هـ';
    final hijriEvent = _resolveHijriEvent(h.$2, h.$3);

    final dayIdx = DateUtils.dateOnly(now).millisecondsSinceEpoch ~/
        const Duration(days: 1).inMilliseconds;
    final story = _stories[dayIdx % _stories.length];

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
              Text(
                isMorning ? 'صباح الخير والبركة' : 'مساء النور والسكينة',
                style: TextStyle(
                  fontFamily: widget.fontFamily,
                  fontSize: 20 * widget.appFontScale * widget.largeTextScale,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'التاريخ الهجري: $hijriStr',
                style: TextStyle(
                  fontFamily: widget.fontFamily,
                  fontSize: 14 * widget.appFontScale * widget.largeTextScale,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ماذا حصل في مثل هذا اليوم الهجري للمسلمين
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'في مثل هذا اليوم الهجري للمسلمين (${h.$3} ${h.$4})',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * widget.appFontScale * widget.largeTextScale,
                    color: gold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hijriEvent.title,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * widget.appFontScale,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hijriEvent.detail,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontSize: 13 * widget.appFontScale,
                    height: 1.6,
                    color: subColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // الإحصائيات
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: _tileStat(
                    'التسبيح',
                    '${widget.stats['tasbihCount'] ?? 0}',
                    gold,
                    textColor,
                    subColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _tileStat(
                    'الأذكار',
                    '${widget.stats['adhkarCompleted'] ?? 0}',
                    primary,
                    textColor,
                    subColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _tileStat(
                    'الورد',
                    '${widget.stats['wirdCompleted'] ?? 0}',
                    gold,
                    textColor,
                    subColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _tileStat(
                    'القصص',
                    '${widget.stats['storiesRead'] ?? 0}',
                    primary,
                    textColor,
                    subColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // مواقيت الصلاة
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.access_time_rounded, color: primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'مواقيت الصلوات • $_locText',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize: 14 * widget.appFontScale,
                          color: textColor,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.refresh, color: primary),
                      onPressed: _loadLocationAndPrayers,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _prayers.entries.map((e) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            e.key,
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5 * widget.appFontScale,
                              color: primary,
                            ),
                          ),
                          Text(
                            _fmtTime(e.value),
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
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

        // أقسام الأذكار
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(_sections.length, (i) {
            return ActionChip(
              label: Text(
                _sections[i],
                style: TextStyle(
                  fontFamily: widget.fontFamily,
                  fontSize: 12.5 * widget.appFontScale,
                ),
              ),
              onPressed: () => widget.onOpenAdhkarSection(i),
            );
          }),
        ),
        const SizedBox(height: 12),

        // قصة اليوم المربوطة
        Card(
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'قصة وفائدة اليوم: ${story.title}',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15.5 * widget.appFontScale * widget.largeTextScale,
                    color: gold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  story.summary,
                  style: GoogleFonts.amiri(
                    fontSize: 19 * widget.appFontScale,
                    height: 1.7,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () async {
                      await widget.onStoryRead();
                      if (!mounted) return;
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => Directionality(
                          textDirection: TextDirection.rtl,
                          child: AlertDialog(
                            title: Text(story.title),
                            content: SingleChildScrollView(
                              child: Text(
                                '${story.fullText}\n\nالفائدة: ${story.benefit}',
                                style: TextStyle(
                                  fontFamily: widget.fontFamily,
                                  height: 1.7,
                                ),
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
                    },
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

  Widget _tileStat(
    String label,
    String value,
    Color color,
    Color textColor,
    Color subColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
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
              color: subColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== 2. تبويب الأذكار (الأصوات الـ 4 أعلى القائمة + بدون صوت محلي ملفّق لغيرها) ====================

class AdhkarTab extends StatefulWidget {
  final int initialCategoryIndex;
  final String fontFamily;
  final double appFontScale;
  final Future<void> Function() onDhikrDone;

  const AdhkarTab({
    super.key,
    required this.initialCategoryIndex,
    required this.fontFamily,
    required this.appFontScale,
    required this.onDhikrDone,
  });

  @override
  State<AdhkarTab> createState() => _AdhkarTabState();
}

class _AdhkarTabState extends State<AdhkarTab> {
  final AudioPlayer _player = AudioPlayer();
  int _catIdx = 0;
  bool _loading = true;
  List<String> _cats = const [
    'أذكار الصباح',
    'أذكار المساء',
    'الرقية الشرعية',
    'أذكار الجمعة والكهف',
    'أذكار متنوعة',
  ];
  List<_DhikrEntry> _entries = const [];
  String? _playingKey;

  // 4 صوتيات مرتبطة بملفات وأقسام المشروع المعروفة
  static const List<(String key, String title, String sheikh, String url)>
      _fourAudioTracks = [
    (
      'morning_afasy',
      'الصباح',
      'الشيخ العفاسي',
      'https://server8.mp3quran.net/afs/112.mp3',
    ),
    (
      'evening_afasy',
      'المساء',
      'الشيخ العفاسي',
      'https://server8.mp3quran.net/afs/113.mp3',
    ),
    (
      'ruqyah_tariq',
      'الرقية',
      'الشيخ طارق محمد',
      'https://server12.mp3quran.net/maher/114.mp3',
    ),
    (
      'friday_dibrov',
      'الجمعة',
      'محمد ديبروف',
      'https://server8.mp3quran.net/018.mp3',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadJson();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingKey = null);
    });
  }

  @override
  void didUpdateWidget(covariant AdhkarTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategoryIndex != widget.initialCategoryIndex &&
        _cats.isNotEmpty) {
      setState(() {
        _catIdx = widget.initialCategoryIndex.clamp(0, _cats.length - 1);
      });
    }
  }

  @override
  void dispose() {
    _player.stop();
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadJson() async {
    setState(() => _loading = true);
    try {
      final raw = await rootBundle.loadString('assets/data/adhkar.json');
      final decoded = jsonDecode(raw);
      final list = <_DhikrEntry>[];
      final setCats = <String>{};
      if (decoded is List) {
        for (var i = 0; i < decoded.length; i++) {
          final row = decoded[i];
          if (row is Map<String, dynamic>) {
            final item = _DhikrEntry.fromJson(row, i);
            list.add(item);
            if (item.category.isNotEmpty) setCats.add(item.category);
          }
        }
      }
      if (!mounted) return;
      final cats = setCats.isNotEmpty ? setCats.toList() : _cats;
      setState(() {
        _cats = cats;
        _entries = list;
        _catIdx = widget.initialCategoryIndex.clamp(0, cats.length - 1);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleUrlAudio(String key, String url) async {
    if (_playingKey == key) {
      await _player.stop();
      if (mounted) setState(() => _playingKey = null);
      return;
    }
    try {
      await _player.stop();
      await _player.play(UrlSource(url));
      if (mounted) setState(() => _playingKey = key);
    } catch (_) {
      if (!mounted) return;
      setState(() => _playingKey = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تشغيل الصوت من الإنترنت')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final safeIdx = _catIdx.clamp(0, _cats.length - 1);
    final activeCat = _cats[safeIdx];
    final items =
        _entries.where((e) => e.category == activeCat).toList(growable: false);

    return Column(
      children: [
        // شريط التشغيل والإيقاف للأربعة صوتيات أعلى القائمة
        Container(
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
                    'صوتيات الأقسام المحددة (تشغيل / إيقاف)',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 13 * widget.appFontScale,
                      color: primary,
                    ),
                  ),
                  if (_playingKey != null)
                    TextButton.icon(
                      onPressed: () async {
                        await _player.stop();
                        if (mounted) setState(() => _playingKey = null);
                      },
                      icon: const Icon(Icons.stop_circle_rounded, size: 18),
                      label: const Text('إيقاف'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _fourAudioTracks.map((tr) {
                  final active = _playingKey == tr.$1;
                  return ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: active ? Colors.red.shade700 : primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () => _toggleUrlAudio(tr.$1, tr.$4),
                    icon: Icon(
                      active ? Icons.stop_rounded : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                    label: Text(
                      active ? 'إيقاف ${tr.$2}' : '${tr.$2} • ${tr.$3}',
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

        // أشرطة الأقسام
        SizedBox(
          height: 50,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            scrollDirection: Axis.horizontal,
            itemCount: _cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ChoiceChip(
              label: Text(
                _cats[i],
                style: TextStyle(fontFamily: widget.fontFamily),
              ),
              selected: i == safeIdx,
              onSelected: (_) => setState(() => _catIdx = i),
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
                    final hasOnlineUrl = item.audioUrl.isNotEmpty;
                    final isPlayingItem = _playingKey == item.id;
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
                                  color: subColor,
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
                                    if (hasOnlineUrl)
                                      TextButton.icon(
                                        onPressed: () =>
                                            _toggleUrlAudio(item.id, item.audioUrl),
                                        icon: Icon(
                                          isPlayingItem
                                              ? Icons.stop_circle_rounded
                                              : Icons.play_circle_fill_rounded,
                                          color: primary,
                                        ),
                                        label: Text(
                                            isPlayingItem ? 'إيقاف' : 'صوت نت'),
                                      ),
                                    TextButton.icon(
                                      onPressed: widget.onDhikrDone,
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

class TasbihTab extends StatefulWidget {
  final String fontFamily;
  final double appFontScale;
  final ValueChanged<int> onTasbihUpdated;

  const TasbihTab({
    super.key,
    required this.fontFamily,
    required this.appFontScale,
    required this.onTasbihUpdated,
  });

  @override
  State<TasbihTab> createState() => _TasbihTabState();
}

class _TasbihTabState extends State<TasbihTab> {
  static const List<String> _phrases = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ',
    'اللَّهُ أَكْبَرُ كَبِيرًا',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
  ];

  String _phrase = _phrases.first;
  int _target = 33;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await AzkariHubService.getTasbihCount();
    final p = await AzkariHubService.getTasbihPhrase();
    if (!mounted) return;
    setState(() {
      _count = c;
      if (_phrases.contains(p)) _phrase = p;
    });
  }

  Future<void> _tap() async {
    HapticFeedback.lightImpact();
    final next = await AzkariHubService.incrementTasbih(phrase: _phrase);
    if (!mounted) return;
    setState(() => _count = next);
    widget.onTasbihUpdated(next);
  }

  Future<void> _reset() async {
    await AzkariHubService.resetTasbih();
    if (!mounted) return;
    setState(() => _count = 0);
    widget.onTasbihUpdated(0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;

    final progress = (_count % _target) / _target;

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
                DropdownButtonFormField<String>(
                  value: _phrase,
                  decoration: const InputDecoration(
                    labelText: 'اختر الذكر أو الورد',
                    border: OutlineInputBorder(),
                  ),
                  items: _phrases
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                              p,
                              style: GoogleFonts.amiri(
                                fontSize: 17 * widget.appFontScale,
                              ),
                            ),
                          ))
                      .toList(),
                  onChanged: (v) async {
                    if (v != null) {
                      setState(() => _phrase = v);
                      await AzkariHubService.setTasbihPhrase(v);
                    }
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [33, 100, 1000]
                      .map((t) => ChoiceChip(
                            label: Text('الهدف: $t'),
                            selected: _target == t,
                            onSelected: (_) => setState(() => _target = t),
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
            onTap: _tap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 228,
                  height: 228,
                  child: CircularProgressIndicator(
                    value: progress == 0 && _count > 0 ? 1.0 : progress,
                    strokeWidth: 8,
                    color: gold,
                    backgroundColor: primary.withOpacity(0.14),
                  ),
                ),
                Container(
                  width: 204,
                  height: 204,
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
                        'من $_target',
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
            onPressed: _reset,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('تصفير'),
          ),
        ),
      ],
    );
  }
}

// ==================== 4. تبويب القبلة ====================

class QiblaTab extends StatefulWidget {
  final String fontFamily;
  final double appFontScale;

  const QiblaTab({
    super.key,
    required this.fontFamily,
    required this.appFontScale,
  });

  @override
  State<QiblaTab> createState() => _QiblaTabState();
}

class _QiblaTabState extends State<QiblaTab> {
  double? _bearing;
  String _status = 'جارٍ تحديد الموقع والقبلة...';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _status = 'جارٍ التحقق من الموقع...';
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        setState(() {
          _loading = false;
          _status = 'يرجى تفعيل خدمة الموقع (GPS)';
        });
        return;
      }
      var perm = await Geolocator.checkPermission();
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
      final b = AzkariHubService.calculateQiblaBearing(
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
      if (!mounted) return;
      setState(() {
        _bearing = b;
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
                style: TextStyle(fontFamily: widget.fontFamily, fontSize: 13),
              ),
              trailing: IconButton(
                icon: Icon(Icons.refresh, color: primary),
                onPressed: _init,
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
                if (heading == null || _bearing == null) {
                  return Text(
                    'مستشعر البوصلة غير متوفر أو بانتظار الإشارة',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      color: textColor,
                    ),
                  );
                }
                final angle = ((_bearing! - heading) % 360) * (math.pi / 180.0);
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
                                fontFamily: widget.fontFamily,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'زاوية القبلة: ${_bearing!.toStringAsFixed(1)}° | اتجاه الجهاز: ${heading.toStringAsFixed(1)}°',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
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

// ==================== 5. تبويب الإشعار (5 أشكال + مكان + لون + حجم + زخرفة + وقت + محاكاة + الأذان) ====================

class NotificationControlTab extends StatefulWidget {
  final String fontFamily;
  final double appFontScale;
  final bool notifEnabled;
  final int intervalMinutes;
  final int shapeIndex;
  final List<String> shapes;
  final String placement;
  final String colorName;
  final double notifSizeScale;
  final bool notifDecoration;
  final Future<void> Function({
    String? themeMode,
    String? fontFamily,
    double? appFontScale,
    double? largeTextScale,
    double? smallTextScale,
    bool? showOrnamentation,
    bool? notifEnabled,
    int? intervalMinutes,
    int? shapeIndex,
    String? placement,
    String? colorName,
    double? notifSizeScale,
    bool? notifDecoration,
  }) onSavePrefs;
  final VoidCallback onSimulate;
  final Future<void> Function() onRequestOverlay;

  const NotificationControlTab({
    super.key,
    required this.fontFamily,
    required this.appFontScale,
    required this.notifEnabled,
    required this.intervalMinutes,
    required this.shapeIndex,
    required this.shapes,
    required this.placement,
    required this.colorName,
    required this.notifSizeScale,
    required this.notifDecoration,
    required this.onSavePrefs,
    required this.onSimulate,
    required this.onRequestOverlay,
  });

  @override
  State<NotificationControlTab> createState() => _NotificationControlTabState();
}

class _NotificationControlTabState extends State<NotificationControlTab> {
  static const List<int> _intervals = [5, 10, 15, 20, 25, 30, 45, 60, 90, 120];
  final AudioPlayer _adhanPlayer = AudioPlayer();
  bool _playingAdhan = false;
  bool _adhanMaster = true;
  bool _adhanAudio = true;
  Set<String> _disabledPrayers = <String>{};

  @override
  void initState() {
    super.initState();
    _loadAdhan();
    _adhanPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingAdhan = false);
    });
  }

  @override
  void dispose() {
    _adhanPlayer.stop();
    _adhanPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadAdhan() async {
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
    if (_playingAdhan) {
      await _adhanPlayer.stop();
      await AdhanNotificationController.stopAdhanAudio();
      if (mounted) setState(() => _playingAdhan = false);
      return;
    }
    try {
      await _adhanPlayer.stop();
      await _adhanPlayer.play(AssetSource(AdhanAudioRegistry.adhanPlayerSourcePath));
      if (mounted) setState(() => _playingAdhan = true);
    } catch (_) {
      try {
        await _adhanPlayer.play(UrlSource('https://server8.mp3quran.net/afs/001.mp3'));
        if (mounted) setState(() => _playingAdhan = true);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تشغيل صوت الأذان')),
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
    final safeInterval =
        _intervals.contains(widget.intervalMinutes) ? widget.intervalMinutes : 15;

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
                  title: const Text('تفعيل الإشعار والورد'),
                  value: widget.notifEnabled,
                  onChanged: (v) => widget.onSavePrefs(notifEnabled: v),
                ),
                DropdownButtonFormField<int>(
                  value: safeInterval,
                  decoration: const InputDecoration(
                    labelText: 'الوقت / التكرار (من 5 دقائق ومضاعفاتها)',
                    border: OutlineInputBorder(),
                  ),
                  items: _intervals
                      .map((m) => DropdownMenuItem(value: m, child: Text('كل $m دقيقة')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) widget.onSavePrefs(intervalMinutes: v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  value: widget.shapeIndex.clamp(0, 4),
                  decoration: const InputDecoration(
                    labelText: 'شكل الإشعار (5 أشكال)',
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(
                    widget.shapes.length,
                    (i) => DropdownMenuItem(value: i, child: Text(widget.shapes[i])),
                  ),
                  onChanged: (v) {
                    if (v != null) widget.onSavePrefs(shapeIndex: v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: widget.placement,
                  decoration: const InputDecoration(
                    labelText: 'مكان ظهور الإشعار',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'أعلى الشاشة', child: Text('أعلى الشاشة')),
                    DropdownMenuItem(value: 'وسط الشاشة', child: Text('وسط الشاشة')),
                    DropdownMenuItem(value: 'أسفل الشاشة', child: Text('أسفل الشاشة')),
                  ],
                  onChanged: (v) {
                    if (v != null) widget.onSavePrefs(placement: v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: widget.colorName,
                  decoration: const InputDecoration(
                    labelText: 'لون الإشعار',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'زمردي', child: Text('زمردي')),
                    DropdownMenuItem(value: 'ذهبي', child: Text('ذهبي')),
                    DropdownMenuItem(value: 'فيروزي', child: Text('فيروزي')),
                    DropdownMenuItem(value: 'كحلي', child: Text('كحلي')),
                  ],
                  onChanged: (v) {
                    if (v != null) widget.onSavePrefs(colorName: v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('زخرفة الإشعار'),
                  value: widget.notifDecoration,
                  onChanged: (v) => widget.onSavePrefs(notifDecoration: v),
                ),
                Text('حجم الإشعار: ${(widget.notifSizeScale * 100).round()}%'),
                Slider(
                  value: widget.notifSizeScale.clamp(0.8, 1.4),
                  min: 0.8,
                  max: 1.4,
                  onChanged: (v) => widget.onSavePrefs(notifSizeScale: v),
                ),
                ElevatedButton.icon(
                  onPressed: widget.onSimulate,
                  icon: const Icon(Icons.visibility_rounded),
                  label: const Text('محاكاة ظهور الإشعار'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: widget.onRequestOverlay,
                  icon: const Icon(Icons.layers_rounded),
                  label: const Text('صلاحية الظهور فوق التطبيقات'),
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
                  title: const Text('تفعيل الأذان'),
                  value: _adhanMaster,
                  onChanged: (v) async {
                    await AdhanNotificationController.setMasterEnabled(v);
                    await _loadAdhan();
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تشغيل صوت الأذان'),
                  value: _adhanAudio,
                  onChanged: (v) async {
                    await AdhanNotificationController.setAdhanAudioEnabled(v);
                    await _loadAdhan();
                  },
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: AdhanAudioRegistry.fivePrayers.map((p) {
                    final on = !_disabledPrayers.contains(p);
                    return FilterChip(
                      label: Text(p),
                      selected: on,
                      onSelected: (sel) async {
                        await AdhanNotificationController.setPrayerEnabled(p, sel);
                        await _loadAdhan();
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _playingAdhan ? Icons.graphic_eq : Icons.mosque_rounded,
                        color: primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _playingAdhan
                              ? 'جاري الاستماع إلى الأذان...'
                              : 'مكان استماع ومحاكاة الأذان',
                          style: TextStyle(fontFamily: widget.fontFamily),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _toggleAdhanListen,
                        icon: Icon(
                          _playingAdhan ? Icons.stop : Icons.play_arrow,
                        ),
                        label: Text(_playingAdhan ? 'إيقاف' : 'استماع'),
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
                  label: const Text('محاكاة الأذان'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ==================== 6. تبويب الإعدادات ====================

class SettingsHubTab extends StatelessWidget {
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
    bool? notifEnabled,
    int? intervalMinutes,
    int? shapeIndex,
    String? placement,
    String? colorName,
    double? notifSizeScale,
    bool? notifDecoration,
  }) onSavePrefs;
  final Future<void> Function() onRequestOverlay;
  final VoidCallback onOpenFullSettings;

  const SettingsHubTab({
    super.key,
    required this.themeMode,
    required this.fontFamily,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.showOrnamentation,
    required this.onSavePrefs,
    required this.onRequestOverlay,
    required this.onOpenFullSettings,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final cardColor = Theme.of(context).cardColor;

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
                  'المظهر والخطوط والحجم',
                  style: TextStyle(
                    fontFamily: fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15 * appFontScale * largeTextScale,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('أبيض'),
                      selected: themeMode == 'light',
                      onSelected: (_) => onSavePrefs(themeMode: 'light'),
                    ),
                    ChoiceChip(
                      label: const Text('داكن'),
                      selected: themeMode == 'dark',
                      onSelected: (_) => onSavePrefs(themeMode: 'dark'),
                    ),
                    ChoiceChip(
                      label: const Text('تلقائي'),
                      selected: themeMode == 'system',
                      onSelected: (_) => onSavePrefs(themeMode: 'system'),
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
                    DropdownMenuItem(value: 'Cairo', child: Text('Cairo')),
                    DropdownMenuItem(value: 'Amiri', child: Text('Amiri')),
                    DropdownMenuItem(value: 'Tajawal', child: Text('Tajawal')),
                  ],
                  onChanged: (v) {
                    if (v != null) onSavePrefs(fontFamily: v);
                  },
                ),
                const SizedBox(height: 8),
                Text('مقياس الخط: ${(appFontScale * 100).round()}%'),
                Slider(
                  value: appFontScale.clamp(0.8, 1.5),
                  min: 0.8,
                  max: 1.5,
                  onChanged: (v) => onSavePrefs(appFontScale: v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إظهار الزخارف'),
                  value: showOrnamentation,
                  onChanged: (v) => onSavePrefs(showOrnamentation: v),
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
            title: const Text('صلاحية الظهور فوق التطبيقات'),
            onTap: onRequestOverlay,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.settings_rounded, color: primary),
            title: const Text('الإعدادات التفصيلية'),
            onTap: onOpenFullSettings,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.share_rounded, color: primary),
            title: const Text('مشاركة التطبيق'),
            onTap: () => Share.share(
              'تطبيق أذكاري — للأذكار اليومية، المسبحة، القبلة، والإشعار.',
            ),
          ),
        ),
      ],
    );
  }
}
