import 'dart:async';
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

import '../data/adhkar/adhkar_registry_and_loader.dart';
import '../services/adhan_service.dart';
import '../services/azkari_hub_service.dart';
import '../data/adhkar/stories_data.dart' as stories_mod;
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

  int _currentIndex = 0;
  int _adhkarSectionIndex = 0;
  int _totalTasbihCount = 0;
  int _completedDhikrCount = 0;
  AzkariSettingsConfig _config = const AzkariSettingsConfig();
  StreamSubscription<AzkariSettingsConfig>? _settingsSub;
  StreamSubscription<AdhanAlertPayload?>? _adhanAlertSub;
  AdhanAlertPayload? _activeAdhanAlert;

  @override
  void initState() {
    super.initState();
    _loadStatsAndConfig();
    _activeAdhanAlert = AdhanNotificationController.currentAlert;
    _adhanAlertSub = AdhanNotificationController.activeAlertStream.listen((alert) {
      if (!mounted) return;
      setState(() => _activeAdhanAlert = alert);
    });
    AdhanNotificationController.startBackgroundWatch(
      loadPrayerTimesFn: () => AzkariHubService.loadPrayerTimes(),
    );
    _settingsSub = NotificationService.settingsStream.listen((cfg) {
      if (!mounted) return;
      setState(() => _config = cfg);
    });
  }

  @override
  void dispose() {
    _settingsSub?.cancel();
    _adhanAlertSub?.cancel();
    super.dispose();
  }

  Future<void> _loadStatsAndConfig() async {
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

  Future<void> _recordDhikrCompletion() async {
    await AzkariHubService.recordDailyActivity(adhkarDelta: 1);
    final stats = await AzkariHubService.getTotalStats();
    if (!mounted) return;
    setState(() => _completedDhikrCount = stats['adhkarCompleted'] ?? (_completedDhikrCount + 1));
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

  Future<void> _triggerFloatingAdhkarPopup({
    required String title,
    required String body,
    required int remainingCount,
  }) async {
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
        'shape': 'cylindrical_neon',
        'colorPreset': 'neon_white',
        'position': 'top',
        'soundEnabled': true,
        'vibrationEnabled': true,
      });
    } catch (_) {
      if (!mounted) return;
      NotificationService.triggerStyledAlert(
        ActiveDhikrAlert(
          id: 'inapp_${DateTime.now().millisecondsSinceEpoch}',
          routeTarget: '/home',
          categoryTitle: title,
          title: title,
          body: body,
          remainingWird: remainingCount,
          allowLater: true,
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

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = Theme.of(context).colorScheme.primary;
    final Color cardColor =
        isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color bgColor = Theme.of(context).scaffoldBackgroundColor;

    final List<Widget> tabs = [
      TodayDashboardTab(
        config: _config,
        totalTasbihCount: _totalTasbihCount,
        completedDhikrCount: _completedDhikrCount,
        onOpenAdhkarSection: _openAdhkarSection,
        onOpenTasbih: () => setState(() => _currentIndex = 2),
        onOpenAlerts: () => setState(() => _currentIndex = 3),
        onOpenQibla: _openQiblaSheet,
      ),
      AdhkarLibraryTab(
        config: _config,
        initialCategoryIndex: _adhkarSectionIndex,
        onDhikrCompleted: _recordDhikrCompletion,
        onTriggerFloatingNotification: _triggerFloatingAdhkarPopup,
      ),
      TasbihTab(
        config: _config,
        onCountChanged: (newTotal) {
          if (mounted) setState(() => _totalTasbihCount = newTotal);
        },
      ),
      AlertsAndWirdTab(
        config: _config,
        onConfigChanged: (nextCfg) => setState(() => _config = nextCfg),
        onRequestOverlayPermission: _requestOverlayPermission,
        onTriggerFloatingNotification: _triggerFloatingAdhkarPopup,
        onOpenAdhkar: () => setState(() => _currentIndex = 1),
      ),
      MoreSettingsHubTab(
        config: _config,
        onOpenFullSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ).then((_) => _loadStatsAndConfig());
        },
        onOpenQibla: _openQiblaSheet,
      ),
    ];

    return Directionality(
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
              fontSize: 18 * _config.appFontScale * _config.largeTextScale,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'اتجاه القبلة',
              icon: const Icon(Icons.explore_outlined),
              onPressed: _openQiblaSheet,
            ),
            IconButton(
              tooltip: 'إشعار دائري لأذكار الصباح والمساء',
              icon: const Icon(Icons.album_outlined),
              onPressed: () {
                final isMorning = DateTime.now().hour < 15;
                _triggerFloatingAdhkarPopup(
                  title: isMorning ? 'أذكار الصباح' : 'أذكار المساء',
                  body: isMorning
                      ? 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ'
                      : 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ',
                  remainingCount: 1,
                );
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
                top: 'top' == 'top' ? 12 : null,
                bottom: 'top' == 'bottom' ? 14 : null,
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
                    await AdhanNotificationController.disableThisPrayerFromAlert(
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
            fontSize: 11.5 * _config.appFontScale * _config.smallTextScale,
          ),
          unselectedLabelStyle: GoogleFonts.cairo(
            fontSize: 11 * _config.appFontScale * _config.smallTextScale,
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
    );
  }
}

class TodayDashboardTab extends StatefulWidget {
  final AzkariSettingsConfig config;
  final int totalTasbihCount;
  final int completedDhikrCount;
  final void Function(int sectionIndex) onOpenAdhkarSection;
  final VoidCallback onOpenTasbih;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenQibla;

  const TodayDashboardTab({
    super.key,
    required this.config,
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
    final decl =
        23.44 * math.sin((2 * math.pi / 365.0) * (dayOfYear - 81));
    final latRad = lat * math.pi / 180.0;
    final declRad = decl * math.pi / 180.0;

    double cosHa =
        (math.cos(90.833 * math.pi / 180.0) -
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

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final bool isMorning = now.hour >= 3 && now.hour < 15;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double largeScale = widget.config.appFontScale * 1.05;
    final double smallScale = widget.config.appFontScale * 0.95;
    final hijriInfo = _getHijriAndOccasion(now);
    final dailyStory = _getDailyStory(now);

    final Color primary = isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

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
            border: true
                ? Border.all(color: Colors.white.withOpacity(0.28), width: 1.2)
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
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20 * largeScale,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                      style: GoogleFonts.amiri(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 18 * largeScale,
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _statItem(
                  label: 'تسبيحاتك',
                  value: '${widget.totalTasbihCount}',
                  icon: Icons.fingerprint,
                  color: primary,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  largeScale: largeScale,
                  smallScale: smallScale,
                ),
                _statItem(
                  label: 'أذكار مكتملة',
                  value: '${widget.completedDhikrCount}',
                  icon: Icons.verified_rounded,
                  color: gold,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  largeScale: largeScale,
                  smallScale: smallScale,
                ),
                _statItem(
                  label: 'أوراد محفوظة',
                  value: '${wird_mod.initialWirdItems.length}',
                  icon: Icons.auto_awesome_rounded,
                  color: primary,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  largeScale: largeScale,
                  smallScale: smallScale,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_month_rounded, color: gold),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hijriInfo['hijri'] ?? '',
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 16 * largeScale,
                          color: textColor,
                        ),
                      ),
                    ),
                  ],
                ),
                if ((hijriInfo['occasion'] ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      hijriInfo['occasion']!,
                      style: GoogleFonts.cairo(
                        fontSize: 13 * smallScale,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.access_time_rounded, color: primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'مواقيت الصلوات اليوم',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 15.5 * largeScale,
                              color: textColor,
                            ),
                          ),
                          Text(
                            _locationLabel,
                            style: GoogleFonts.cairo(
                              fontSize: 11.5 * smallScale,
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
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _prayerTimes.entries.map((e) {
                    return Container(
                      width: (MediaQuery.of(context).size.width - 72) / 3,
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.04)
                            : AppColors.softEmerald,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Text(
                            e.key,
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 13 * smallScale,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            e.value,
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w600,
                              fontSize: 13 * smallScale,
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

        Row(
          children: [
            Expanded(
              child: _quickActionTile(
                title: 'أذكار الصباح',
                icon: Icons.wb_sunny_outlined,
                color: primary,
                cardColor: cardColor,
                textColor: textColor,
                scale: smallScale,
                onTap: () => widget.onOpenAdhkarSection(0),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _quickActionTile(
                title: 'أذكار المساء',
                icon: Icons.nights_stay_outlined,
                color: primary,
                cardColor: cardColor,
                textColor: textColor,
                scale: smallScale,
                onTap: () => widget.onOpenAdhkarSection(1),
              ),
            ),
            const SizedBox(width: 8),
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
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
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
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 16 * largeScale,
                color: textColor,
              ),
            ),
            Text(
              dailyStory.badge.isNotEmpty
                  ? dailyStory.badge
                  : 'مكتبة (${stories_mod.storiesDataList.length})',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 13 * smallScale,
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
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      dailyStory.category,
                      style: GoogleFonts.cairo(
                        fontSize: 12 * smallScale,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  dailyStory.title,
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 17 * largeScale,
                    color: gold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  dailyStory.body,
                  style: GoogleFonts.cairo(
                    fontSize: 14 * largeScale,
                    height: 1.65,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: gold.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'حكمة وفائدة: ${dailyStory.lesson}',
                    style: GoogleFonts.cairo(
                      fontSize: 13 * smallScale,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => _showStoryDialog(context, dailyStory),
                    icon: Icon(Icons.menu_book_rounded, color: primary),
                    label: Text(
                      'قراءة القصة كاملة',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _showStoryDialog(BuildContext context, stories_mod.StoryItem story) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          builder: (_, ctrl) => Padding(
            padding: const EdgeInsets.all(20),
            child: ListView(
              controller: ctrl,
              children: [
                Text(
                  story.title,
                  style: GoogleFonts.cairo(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(height: 24),
                Text(
                  story.body,
                  style: GoogleFonts.cairo(fontSize: 16, height: 1.8),
                ),
                const SizedBox(height: 16),
                Text(
                  'الحكمة: ${story.lesson}',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color textColor,
    required Color subtextColor,
    required double largeScale,
    required double smallScale,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.cairo(
            fontWeight: FontWeight.bold,
            fontSize: 18 * largeScale,
            color: textColor,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11.5 * smallScale,
            color: subtextColor,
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
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5 * scale,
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
    this.initialCategoryIndex = 0,
    required this.onDhikrCompleted,
    required this.onTriggerFloatingNotification,
  });

  @override
  State<AdhkarLibraryTab> createState() => _AdhkarLibraryTabState();
}

class _AdhkarLibraryTabState extends State<AdhkarLibraryTab> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  static const List<String> _categories = [
    'أذكار الصباح',
    'أذكار المساء',
    'أذكار بعد الصلاة',
    'أذكار النوم',
    'أدعية متنوعة',
  ];

  List<Map<String, dynamic>> _items = [
    {
      'id': 'm1',
      'category': 'أذكار الصباح',
      'text': 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
      'count': 1,
      'reward': 'من قالها حين يصبح وحين يمسي كان حقاً على الله أن يرضيه',
      'audio': 'audio/morning_adhkar.mp3',
      'isCustom': false,
    },
    {
      'id': 'm2',
      'category': 'أذكار الصباح',
      'text': 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
      'count': 100,
      'reward': 'حُطَّتْ خَطَايَاهُ وَلَوْ كَانَتْ مِثْلَ زَبَدِ الْبَحْرِ',
      'audio': 'audio/morning_adhkar.mp3',
      'isCustom': false,
    },
    {
      'id': 'e1',
      'category': 'أذكار المساء',
      'text': 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
      'count': 1,
      'reward': 'من أذكار المساء المأثورة',
      'audio': 'audio/evening_adhkar.mp3',
      'isCustom': false,
    },
    {
      'id': 'p1',
      'category': 'أذكار بعد الصلاة',
      'text': 'أَسْتَغْفِرُ اللَّهَ (ثلاثاً) اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ',
      'count': 1,
      'reward': 'يقال عقب كل صلاة مكتوبة',
      'audio': 'audio/morning_adhkar.mp3',
      'isCustom': false,
    },
    {
      'id': 's1',
      'category': 'أذكار النوم',
      'text': 'بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا',
      'count': 1,
      'reward': 'يقال عند النوم',
      'audio': 'audio/evening_adhkar.mp3',
      'isCustom': false,
    },
  ];

  late String _selectedCategory;
  String _searchQuery = '';
  String? _playingId;
  bool _isLoading = false;
  final Map<String, int> _progress = {};

  @override
  void initState() {
    super.initState();
    final safeIdx = widget.initialCategoryIndex.clamp(0, _categories.length - 1);
    _selectedCategory = _categories[safeIdx];
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state != PlayerState.playing && mounted) {
        setState(() => _playingId = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant AdhkarLibraryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategoryIndex != widget.initialCategoryIndex) {
      final safeIdx = widget.initialCategoryIndex.clamp(0, _categories.length - 1);
      setState(() => _selectedCategory = _categories[safeIdx]);
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _toggleAudio(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    if (_playingId == id) {
      await _audioPlayer.stop();
      setState(() => _playingId = null);
      return;
    }

    try {
      await _audioPlayer.stop();
      setState(() => _playingId = id);
      final assetPath = item['audio'].toString();
      await _audioPlayer.play(AssetSource(assetPath));
    } catch (e) {
      if (!mounted) return;
      setState(() => _playingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تشغيل الصوت: $e')),
      );
    }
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
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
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
                  'audio': 'audio/morning_adhkar.mp3',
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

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
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Column(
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
                  itemCount: _categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final cat = _categories[idx];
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
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    );
                  },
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
                    final isPlaying = _playingId == id;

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
                                  if (isCustom) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: gold.withOpacity(0.18),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'مخصص',
                                        style: GoogleFonts.cairo(
                                          fontSize: 11,
                                          color: gold,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  IconButton(
                                    tooltip: isPlaying ? 'إيقاف الصوت' : 'تشغيل الصوت',
                                    icon: Icon(
                                      isPlaying
                                          ? Icons.stop_circle
                                          : Icons.volume_up_outlined,
                                      color: primary,
                                    ),
                                    onPressed: () => _toggleAudio(item),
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
                                  0.9 * 1.05,
                                ),
                              ),
                              if (reward.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  reward,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12.5 * 0.95,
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
  final void Function(int newTotal)? onCountChanged;

  const TasbihTab({
    super.key,
    required this.config,
    this.onCountChanged,
  });

  @override
  State<TasbihTab> createState() => _TasbihTabState();
}

class _TasbihTabState extends State<TasbihTab> {
  int _count = 0;
  int _target = 33;
  String _currentPhrase = 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';
  List<Map<String, dynamic>> _wirdPresets = [];

  @override
  void initState() {
    super.initState();
    _loadWirdPresets();
    _restoreCount();
  }

  void _loadWirdPresets() {
    final List<Map<String, dynamic>> list = [];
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

    final bool reached33Cycle = next % 33 == 0;
    final bool reachedTarget = _target > 0 && next % _target == 0;

    if (true) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          if (reached33Cycle || reachedTarget) {
            Vibration.vibrate(pattern: [0, 70, 50, 110]);
          } else {
            Vibration.vibrate(duration: 18);
          }
        }
      } catch (_) {}
    }

    if (reached33Cycle && mounted) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 900),
          content: Text(
            'أتممت دورة $next تسبيحة — بارك الله فيك',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
        ),
      );
    }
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
    final Color primary = isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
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
          // قائمة منسدلة لاختيار الذكر أو الورد المطلوب في المسبحة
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
                fontSize: 23,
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
                          boxShadow: isLit
                              ? [
                                  BoxShadow(
                                    color: gold.withOpacity(0.45),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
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
                            fontSize: 42,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        Text(
                          'الدورة: $cycleCount من $_target',
                          style: GoogleFonts.cairo(
                            fontSize: 12.5,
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
  final ValueChanged<AzkariSettingsConfig> onConfigChanged;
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
    required this.onConfigChanged,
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

  int _morningHour = 6;
  int _morningMinute = 0;
  int _eveningHour = 17;
  int _eveningMinute = 0;
  int _periodicIntervalMinutes = 60;
  String _notificationColorPreset = 'neon_white';
  String _notificationPosition = 'top';
  String _notificationShape = 'cylindrical_neon';
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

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

  Future<void> _addCustomWirdDialog() async {
    final titleCtrl = TextEditingController(text: 'وِرْدٌ مَخْصُوصٌ');
    final textCtrl = TextEditingController();
    final countCtrl = TextEditingController(text: '33');

    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'إضافة ورد إلى القائمة',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان الورد'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'نص الذكر أو الورد'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: countCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'عدد التكرار'),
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
                final count =
                    (int.tryParse(countCtrl.text.trim()) ?? 33).clamp(1, 10000);
                final item = wird_mod.WirdItem(
                  id: 'w_custom_${DateTime.now().millisecondsSinceEpoch}',
                  title: titleCtrl.text.trim().isEmpty
                      ? 'وِرْدٌ مَخْصُوصٌ'
                      : titleCtrl.text.trim(),
                  text: text,
                  targetCount: count,
                  isCustom: true,
                );
                setState(() => _wirdList.insert(0, item));
                await NotificationService.selectWirdItem(item);
                await _initWird();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('إضافة وتفعيل'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final wirdState = _wirdState;
    final cfg = widget.config;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // إعدادات الإشعارات الكاملة (الزمن، الوقت، اللون، المكان، الشكل، الصوت، الاهتزاز)
            Card(
              color: cardColor,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.tune_rounded, color: primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'تخصيص الإشعارات (الزمن، الوقت، اللون، المكان، الشكل)',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final t = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(
                                  hour: _morningHour,
                                  minute: _morningMinute,
                                ),
                              );
                              if (t != null && mounted) {
                                setState(() {
                                  _morningHour = t.hour;
                                  _morningMinute = t.minute;
                                });
                              }
                            },
                            icon: const Icon(Icons.wb_sunny_outlined, size: 18),
                            label: Text(
                              'صباح: ${_morningHour.toString().padLeft(2, '0')}:${_morningMinute.toString().padLeft(2, '0')}',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final t = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(
                                  hour: _eveningHour,
                                  minute: _eveningMinute,
                                ),
                              );
                              if (t != null && mounted) {
                                setState(() {
                                  _eveningHour = t.hour;
                                  _eveningMinute = t.minute;
                                });
                              }
                            },
                            icon: const Icon(Icons.nights_stay_outlined, size: 18),
                            label: Text(
                              'مساء: ${_eveningHour.toString().padLeft(2, '0')}:${_eveningMinute.toString().padLeft(2, '0')}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      value: _periodicIntervalMinutes,
                      decoration: const InputDecoration(
                        labelText: 'زمن التكرار الدوري',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('متوقف')),
                        DropdownMenuItem(value: 15, child: Text('كل 15 دقيقة')),
                        DropdownMenuItem(value: 30, child: Text('كل 30 دقيقة')),
                        DropdownMenuItem(value: 60, child: Text('كل ساعة')),
                        DropdownMenuItem(value: 120, child: Text('كل ساعتين')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _periodicIntervalMinutes = v);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _notificationColorPreset,
                            decoration: const InputDecoration(
                              labelText: 'لون الإشعار',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'neon_white', child: Text('أبيض بحواف نيون')),
                              DropdownMenuItem(value: 'emerald', child: Text('زمردي')),
                              DropdownMenuItem(value: 'gold', child: Text('ذهبي')),
                              DropdownMenuItem(value: 'night', child: Text('ليلي')),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _notificationColorPreset = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _notificationPosition,
                            decoration: const InputDecoration(
                              labelText: 'مكان الإشعار',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'top', child: Text('أعلى')),
                              DropdownMenuItem(value: 'center', child: Text('منتصف')),
                              DropdownMenuItem(value: 'bottom', child: Text('أسفل')),
                            ],
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _notificationPosition = v);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: _notificationShape,
                      decoration: const InputDecoration(
                        labelText: 'شكل الإشعار (الأساسي: أبيض أسطواني بحواف نيون)',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'cylindrical_neon',
                          child: Text('أبيض أسطواني بحواف نيون (الأساسي)'),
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
                          setState(() => _notificationShape = v);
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
                            value: _soundEnabled,
                            onChanged: (v) => setState(() => _soundEnabled = v),
                          ),
                        ),
                        Expanded(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('الاهتزاز'),
                            value: _vibrationEnabled,
                            onChanged: (v) =>
                                setState(() => _vibrationEnabled = v),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // بطاقة الورد المستقل مع ضغطة تناقص وزر لاحقاً
            Card(
              color: cardColor,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_stories_rounded, color: gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'الورد اليومي المستقل والعد التنازلي',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.bold,
                              fontSize: 15.5,
                              color: textColor,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'إضافة ورد جديد',
                          icon: Icon(Icons.add_circle_outline, color: primary),
                          onPressed: _addCustomWirdDialog,
                        ),
                      ],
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
                                  content: Text('تم تأجيل تذكير الورد (لاحقاً) 15 دقيقة'),
                                ),
                              );
                            },
                            icon: const Icon(Icons.snooze, size: 18),
                            label: const Text('لاحقاً'),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              await NotificationService.showWirdAlertNow();
                            },
                            icon: const Icon(Icons.notifications_active, size: 18),
                            label: const Text('إشعار الورد الآن'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // إشعار دائري لأذكار الصباح والمساء على الشاشة
            Card(
              color: cardColor,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'إشعار دائري لأذكار الصباح والمساء',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'يعرض زرّاً دائرياً باسم الذكر وتحته إغلاق (×) أو نقر لفتح الأذكار مباشرة، مع إمكانية تفعيل الظهور فوق التطبيقات.',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        color: subtextColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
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
                        OutlinedButton.icon(
                          onPressed: widget.onRequestOverlayPermission,
                          icon: const Icon(Icons.layers),
                          label: const Text('صلاحية فوق التطبيقات'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            Text(
              'قائمة الأوراد (${_wirdList.length})',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 15.5,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            ..._wirdList.take(12).map((item) {
              final isSelected = wirdState?.itemId == item.id;
              return Card(
                color: cardColor,
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(
                    item.text,
                    style: GoogleFonts.amiri(fontSize: 18, color: textColor),
                  ),
                  subtitle: Text(
                    '${item.title} • الهدف: ${item.targetCount}',
                    style: GoogleFonts.cairo(fontSize: 12, color: subtextColor),
                  ),
                  trailing: IconButton(
                    tooltip: 'تفعيل هذا الورد',
                    icon: Icon(
                      isSelected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: isSelected ? primary : subtextColor,
                    ),
                    onPressed: () async {
                      final st = await NotificationService.selectWirdItem(item);
                      if (mounted) setState(() => _wirdState = st);
                    },
                  ),
                ),
              );
            }),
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
  final VoidCallback onOpenFullSettings;
  final VoidCallback onOpenQibla;

  const MoreSettingsHubTab({
    super.key,
    required this.config,
    required this.onOpenFullSettings,
    required this.onOpenQibla,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: cardColor,
          child: ListTile(
            leading: Icon(Icons.palette_outlined, color: primary),
            title: Text(
              'إعدادات المظهر والخطوط والزخارف والإشعارات',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            subtitle: Text(
              'حجم الخط الكبير والصغير، نوع الخط، الداكن/الأبيض، وتخصيص الإشعارات',
              style: GoogleFonts.cairo(fontSize: 12, color: subtextColor),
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
            subtitle: Text(
              'تحديد اتجاه الكعبة بدقة مع عرض إحداثيات الموقع',
              style: GoogleFonts.cairo(fontSize: 12, color: subtextColor),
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
            subtitle: Text(
              'انشر التطبيق والدال على الخير كفاعله',
              style: GoogleFonts.cairo(fontSize: 12, color: subtextColor),
            ),
            trailing: const Icon(Icons.share_outlined),
            onTap: () => Share.share(
              'تطبيق أذكاري — للأذكار اليومية، المسبحة، الورد، والقبلة. شاركه لتعم الفائدة والأجر.',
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
          _locationStatus = 'يرجى تفعيل خدمة الموقع (GPS) لتحديد القبلة تلقائياً';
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
    final Color primary = isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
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
