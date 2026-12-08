import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/adhan_service.dart';
import '../services/azkari_hub_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';
import 'tabs/adhkar_tab.dart';
import 'tabs/notification_tab.dart';
import 'tabs/qibla_tab.dart';
import 'tabs/settings_tab.dart';
import 'tabs/tasbih_tab.dart';
import 'tabs/today_tab.dart';

class _PrimaryAlertBannerData {
  final String title;
  final String body;
  final bool isWird;
  final int durationSeconds;
  final bool isMorningEveningCircle;
  final bool isEvening;
  final String circleLabel;

  const _PrimaryAlertBannerData({
    required this.title,
    required this.body,
    required this.isWird,
    required this.durationSeconds,
    this.isMorningEveningCircle = false,
    this.isEvening = false,
    this.circleLabel = '',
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

  int _tabIndex =
      0; // 0: اليوم, 1: الأذكار, 2: المسبحة, 3: القبلة, 4: الإشعار, 5: الإعدادات
  int _adhkarSectionIndex = 0;

  AppSettingsState _appSettings = const AppSettingsState();
  NotificationConfigState _notifConfig = const NotificationConfigState();

  Map<String, int> _stats = const {
    'adhkarCompleted': 0,
    'tasbihCount': 0,
    'wirdCompleted': 0,
    'storiesRead': 0,
    'activeDays': 1,
  };

  _PrimaryAlertBannerData? _primaryAlert;
  Timer? _alertAutoHideTimer;
  Timer? _periodicReminderTimer;
  Timer? _periodWatchTimer;
  String? _lastTriggeredMorningDayKey;
  String? _lastTriggeredEveningDayKey;
  int _rotatingDhikrIndex = 0;

  static const List<String> _rotatingAdhkarPool = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
    'سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
  ];

  StreamSubscription<AdhanAlertPayload?>? _adhanSub;
  StreamSubscription<List<DailyActivityRecord>>? _historySub;
  AdhanAlertPayload? _activeAdhanPayload;

  @override
  void initState() {
    super.initState();
    _suppressBlackBar();
    _refreshStats();
    _reschedulePeriodicAlert();
    _startMorningEveningWatch();

    _activeAdhanPayload = AdhanNotificationController.currentAlert;
    _adhanSub =
        AdhanNotificationController.activeAlertStream.listen((payload) {
      if (!mounted) return;
      if (!_appSettings.adhanNotificationEnabled && payload != null) {
        AdhanNotificationController.dismissActiveAlert(stopAudio: true);
        return;
      }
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
    _alertAutoHideTimer?.cancel();
    _periodicReminderTimer?.cancel();
    _periodWatchTimer?.cancel();
    _adhanSub?.cancel();
    _historySub?.cancel();
    super.dispose();
  }

  String _nextRotatingDhikr() {
    final item =
        _rotatingAdhkarPool[_rotatingDhikrIndex % _rotatingAdhkarPool.length];
    _rotatingDhikrIndex =
        (_rotatingDhikrIndex + 1) % _rotatingAdhkarPool.length;
    return item;
  }

  void _startMorningEveningWatch() {
    _periodWatchTimer?.cancel();
    _periodWatchTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      final dayKey = '${now.year}-${now.month}-${now.day}';

      final mTime = _appSettings.morningAdhkarTime;
      if (now.hour == mTime.hour &&
          now.minute == mTime.minute &&
          _lastTriggeredMorningDayKey != dayKey) {
        _lastTriggeredMorningDayKey = dayKey;
        showMorningAdhkarCircleAlert();
      }

      final eTime = _appSettings.eveningAdhkarTime;
      if (now.hour == eTime.hour &&
          now.minute == eTime.minute &&
          _lastTriggeredEveningDayKey != dayKey) {
        _lastTriggeredEveningDayKey = dayKey;
        showEveningAdhkarCircleAlert();
      }
    });
  }

  void showMorningAdhkarCircleAlert({int durationSeconds = 45}) {
    _alertAutoHideTimer?.cancel();
    if (!mounted) return;
    if (_appSettings.notifVibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
    if (_appSettings.notifSoundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() {
      _primaryAlert = _PrimaryAlertBannerData(
        title: 'أذكار الصباح',
        body: '',
        isWird: false,
        durationSeconds: durationSeconds,
        isMorningEveningCircle: true,
        isEvening: false,
        circleLabel: 'أذكار الصباح',
      );
    });
    _alertAutoHideTimer = Timer(Duration(seconds: durationSeconds.clamp(5, 180)),
        () {
      if (mounted) setState(() => _primaryAlert = null);
    });
  }

  void showEveningAdhkarCircleAlert({int durationSeconds = 45}) {
    _alertAutoHideTimer?.cancel();
    if (!mounted) return;
    if (_appSettings.notifVibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
    if (_appSettings.notifSoundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() {
      _primaryAlert = _PrimaryAlertBannerData(
        title: 'أذكار المساء',
        body: '',
        isWird: false,
        durationSeconds: durationSeconds,
        isMorningEveningCircle: true,
        isEvening: true,
        circleLabel: 'أذكار المساء',
      );
    });
    _alertAutoHideTimer = Timer(Duration(seconds: durationSeconds.clamp(5, 180)),
        () {
      if (mounted) setState(() => _primaryAlert = null);
    });
  }

  Future<void> _suppressBlackBar() async {
    for (final method in const [
      'hideFloatingDhikr',
      'hideOverlay',
      'stopOverlayService',
    ]) {
      try {
        await _overlayChannel.invokeMethod(method);
      } catch (_) {}
    }
  }

  Future<List<PrayerSlot>> _loadPrayerSlots() async {
    final map = await AzkariHubService.loadPrayerTimes();
    return map.entries
        .map((e) => PrayerSlot(e.key, e.value))
        .toList(growable: false);
  }

  Future<void> _refreshStats() async {
    final total = await AzkariHubService.getTotalStats();
    final tasbih = await AzkariHubService.getTasbihCount();
    await AdhanNotificationController.syncAndCheckPrayers(
      loadPrayerTimesFn: _loadPrayerSlots,
    );
    if (!mounted) return;
    final fromHistory = total['tasbihCount'] ?? 0;
    setState(() {
      _stats = {
        ...total,
        'tasbihCount': fromHistory > tasbih ? fromHistory : tasbih,
      };
    });
  }

  void _reschedulePeriodicAlert() {
    _periodicReminderTimer?.cancel();
    if (!_notifConfig.notifEnabled) return;

    final intervalMins = _notifConfig.intervalMinutes.clamp(5, 180);
    _periodicReminderTimer = Timer.periodic(
      Duration(minutes: intervalMins),
      (_) {
        if (!mounted) return;
        _showPrimaryAlert(
          title: '',
          body: _nextRotatingDhikr(),
          isWird: false,
          durationSeconds: _notifConfig.wirdDisplaySeconds,
        );
      },
    );
  }

  Future<void> _showPrimaryAlert({
    required String title,
    required String body,
    required bool isWird,
    required int durationSeconds,
  }) async {
    await _suppressBlackBar();

    if (_appSettings.notifVibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
    if (_appSettings.notifSoundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }

    final bool cleanPeriodic = !isWird;
    final String resolvedBody =
        cleanPeriodic ? _nextRotatingDhikr() : body;

    try {
      await _overlayChannel.invokeMethod('showPrimaryNotification', {
        'title': cleanPeriodic ? '' : title,
        'body': resolvedBody,
        'shapeIndex': _notifConfig.shapeIndex,
        'placement': _notifConfig.placement,
        'colorName': _notifConfig.colorName,
        'iconShapeName': _notifConfig.iconShapeName,
        'fontFamily': _notifConfig.alertFontFamily,
        'sizeScale': computeBalancedAlertScale(_notifConfig.notifSizeScale),
        'decoration': _notifConfig.notifDecoration,
        'isWird': isWird,
        'cleanDhikrOnly': cleanPeriodic,
        'showActionButtons': false,
        'durationSeconds': durationSeconds,
        'soundEnabled': _appSettings.notifSoundEnabled,
        'vibrationEnabled': _appSettings.notifVibrationEnabled,
      });
    } catch (_) {}

    _alertAutoHideTimer?.cancel();
    if (cleanPeriodic) {
      setState(() {
        _primaryAlert = _PrimaryAlertBannerData(
          title: '',
          body: resolvedBody,
          isWird: false,
          durationSeconds: durationSeconds,
        );
      });
      _alertAutoHideTimer =
          Timer(Duration(seconds: durationSeconds.clamp(4, 60)), () {
        if (mounted) setState(() => _primaryAlert = null);
      });
    }
  }

  Future<void> _requestOverlayAccess() async {
    try {
      await _overlayChannel.invokeMethod('requestOverlayPermission');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'افتح إعدادات الهاتف > التطبيقات > أذكاري > الظهور فوق التطبيقات',
          ),
        ),
      );
    }
  }

  Color _resolveAccentColor(bool isDark) {
    switch (_notifConfig.colorName) {
      case 'زمردي':
        return isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
      case 'فيروزي':
        return const Color(0xFF14B8A6);
      case 'كحلي':
        return const Color(0xFF3B82F6);
      case 'ذهبي':
      default:
        return isDark ? AppColors.darkGold : AppColors.warmGold;
    }
  }

  IconData _resolveAlertIcon() {
    switch (_notifConfig.iconShapeName) {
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

  TextStyle _resolveAlertBodyStyle(double fontSize, Color color) {
    final family = _notifConfig.alertFontFamily;
    if (family == 'Amiri') {
      return GoogleFonts.amiri(
        fontSize: fontSize,
        height: 1.35,
        color: color,
        fontWeight: FontWeight.w600,
      );
    }
    return TextStyle(
      fontFamily: family,
      fontSize: fontSize,
      height: 1.3,
      color: color,
      fontWeight: FontWeight.w600,
    );
  }

  Widget _buildMorningEveningCircleAlert(_PrimaryAlertBannerData alert) {
    final bool evening = alert.isEvening;
    final Color primaryCircleColor =
        evening ? const Color(0xFF1E3A8A) : const Color(0xFFD97706);
    final Color secondaryCircleColor =
        evening ? const Color(0xFF312E81) : const Color(0xFFF59E0B);
    final String label = alert.circleLabel.isNotEmpty
        ? alert.circleLabel
        : (evening ? 'أذكار المساء' : 'أذكار الصباح');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () {
            _alertAutoHideTimer?.cancel();
            setState(() {
              _primaryAlert = null;
              _adhkarSectionIndex = evening ? 1 : 0;
              _tabIndex = 1;
            });
          },
          child: Container(
            width: 148,
            height: 148,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primaryCircleColor, secondaryCircleColor],
              ),
              border: _appSettings.showOrnamentation
                  ? Border.all(color: const Color(0xFFFDE68A), width: 3)
                  : Border.all(color: Colors.white70, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: primaryCircleColor.withOpacity(0.45),
                  blurRadius: 22,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  evening ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded,
                  color: const Color(0xFFFFFBEB),
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: _appSettings.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 16 * _appSettings.appFontScale.clamp(0.85, 1.35),
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () {
            _alertAutoHideTimer?.cancel();
            setState(() => _primaryAlert = null);
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.75),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white30),
            ),
            child: const Icon(
              Icons.close_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimarySelectedAlertWidget(_PrimaryAlertBannerData alert) {
    if (alert.isMorningEveningCircle) {
      return _buildMorningEveningCircleAlert(alert);
    }

    final s = computeBalancedAlertScale(_notifConfig.notifSizeScale);
    final idx = _notifConfig.shapeIndex.clamp(0, 4);
    final dec = _notifConfig.notifDecoration;
    final bool cleanPeriodic = !alert.isWird;

    final accent = _notifConfig.colorName == 'زمردي'
        ? const Color(0xFF10B981)
        : _notifConfig.colorName == 'فيروزي'
            ? const Color(0xFF14B8A6)
            : _notifConfig.colorName == 'كحلي'
                ? const Color(0xFF2563EB)
                : const Color(0xFFF59E0B);

    BorderRadius radius;
    switch (idx) {
      case 0:
        radius = BorderRadius.circular(22);
        break;
      case 1:
        radius = BorderRadius.circular(14);
        break;
      case 2:
        radius = BorderRadius.circular(10);
        break;
      case 3:
        radius = const BorderRadius.horizontal(
          right: Radius.circular(16),
          left: Radius.circular(8),
        );
        break;
      case 4:
      default:
        radius = BorderRadius.circular(18);
        break;
    }

    const cardSurface = Color(0xFFFDFEFE);
    const darkInk = Color(0xFF0F172A);

    final double hPad = (12.0 * s).clamp(8.0, 18.0);
    final double vPad = (7.0 * s).clamp(5.0, 12.0);
    final double maxCardWidth = (280.0 * s).clamp(180.0, 390.0);
    final double bodyFontSize = computeBalancedAlertFontSize(
      baseSize: idx == 4 ? 13.0 : 12.0,
      alertScale: _notifConfig.notifSizeScale,
      appFontScale: _appSettings.appFontScale,
    );

    if (cleanPeriodic) {
      return GestureDetector(
        onTap: () {
          _alertAutoHideTimer?.cancel();
          setState(() => _primaryAlert = null);
        },
        child: Material(
          elevation: 8,
          color: Colors.transparent,
          borderRadius: radius,
          child: Container(
            constraints: BoxConstraints(maxWidth: maxCardWidth),
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
            decoration: BoxDecoration(
              color: cardSurface,
              borderRadius: radius,
              border: Border.all(
                color: accent,
                width: dec ? 1.8 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withOpacity(dec ? 0.24 : 0.12),
                  blurRadius: dec ? 12 : 6,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Text(
              alert.body,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: _resolveAlertBodyStyle(bodyFontSize, darkInk),
            ),
          ),
        ),
      );
    }

    return Material(
      elevation: 10,
      color: Colors.transparent,
      borderRadius: radius,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxCardWidth + 60),
        padding: EdgeInsets.symmetric(horizontal: hPad + 2, vertical: vPad + 2),
        decoration: BoxDecoration(
          color: cardSurface,
          borderRadius: radius,
          border: Border.all(
            color: accent,
            width: dec ? 2.0 : 1.1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  _resolveAlertIcon(),
                  color: accent,
                  size: (16.0 * s).clamp(13.0, 22.0),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    alert.title,
                    style: TextStyle(
                      fontFamily: _notifConfig.alertFontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: computeBalancedAlertFontSize(
                        baseSize: 11.0,
                        alertScale: _notifConfig.notifSizeScale,
                        appFontScale: _appSettings.appFontScale,
                      ),
                      color: accent,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    _alertAutoHideTimer?.cancel();
                    setState(() => _primaryAlert = null);
                  },
                  child: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              alert.body,
              textAlign: TextAlign.center,
              style: _resolveAlertBodyStyle(bodyFontSize, darkInk),
            ),
          ],
        ),
      ),
    );
  }

  ThemeData _buildAppTheme(BuildContext context) {
    final platformDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final useDark = _appSettings.themeMode == 'dark' ||
        (_appSettings.themeMode == 'system' && platformDark);

    final scale = _appSettings.appFontScale.clamp(0.8, 1.45);
    final base = useDark
        ? AppTheme.darkTheme(scale, fontFamily: _appSettings.fontFamily)
        : AppTheme.lightTheme(scale, fontFamily: _appSettings.fontFamily);

    return base.copyWith(
      colorScheme: base.colorScheme.copyWith(
        primary: _resolveAccentColor(useDark),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _buildAppTheme(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final cardColor = theme.cardColor;
    final bgColor = theme.scaffoldBackgroundColor;

    final tabs = <Widget>[
      // 0: اليوم
      TodayTab(
        stats: _stats,
        fontFamily: _appSettings.fontFamily,
        appFontScale: _appSettings.appFontScale,
        largeTextScale: _appSettings.largeTextScale,
        smallTextScale: _appSettings.smallTextScale,
        showOrnamentation: _appSettings.showOrnamentation,
        onOpenAdhkarSection: (idx) {
          setState(() {
            _adhkarSectionIndex = idx;
            _tabIndex = 1;
          });
        },
        onOpenTasbih: () => setState(() => _tabIndex = 2),
        onOpenQibla: () => setState(() => _tabIndex = 3),
        onOpenNotif: () => setState(() => _tabIndex = 4),
        onStoryRead: () async {
          await AzkariHubService.recordDailyActivity(storiesDelta: 1);
          await _refreshStats();
        },
      ),
      // 1: الأذكار
      AdhkarTab(
        initialCategoryIndex: _adhkarSectionIndex,
        fontFamily: _appSettings.fontFamily,
        appFontScale: _appSettings.appFontScale,
        onDhikrDone: () async {
          await AzkariHubService.recordDailyActivity(adhkarDelta: 1);
          await _refreshStats();
        },
      ),
      // 2: المسبحة
      TasbihTab(
        fontFamily: _appSettings.fontFamily,
        appFontScale: _appSettings.appFontScale,
        onTasbihUpdated: (_) => _refreshStats(),
      ),
      // 3: القبلة
      QiblaTab(
        fontFamily: _appSettings.fontFamily,
        appFontScale: _appSettings.appFontScale,
        isActive: _tabIndex == 3,
      ),
      // 4: الإشعار
      NotificationTab(
        fontFamily: _appSettings.fontFamily,
        appFontScale: _appSettings.appFontScale,
        config: _notifConfig,
        onConfigChanged: (nextCfg) {
          setState(() => _notifConfig = nextCfg);
          _reschedulePeriodicAlert();
          AdhanNotificationController.syncAndCheckPrayers(
            loadPrayerTimesFn: _loadPrayerSlots,
          );
        },
        onTriggerPrimarySimulation: ({
          required String title,
          required String body,
          required bool isWird,
          required int durationSeconds,
        }) {
          _showPrimaryAlert(
            title: title,
            body: body,
            isWird: isWird,
            durationSeconds: durationSeconds,
          );
        },
        onRequestOverlayPermission: _requestOverlayAccess,
      ),
      // 5: الإعدادات
      SettingsTab(
        state: _appSettings,
        onStateChanged: (nextState) async {
          setState(() {
            _appSettings = nextState;
            _lastTriggeredMorningDayKey = null;
            _lastTriggeredEveningDayKey = null;
          });
          _startMorningEveningWatch();
          if (!nextState.adhanNotificationEnabled) {
            await AdhanNotificationController.dismissActiveAlert(stopAudio: true);
          } else {
            await AdhanNotificationController.syncAndCheckPrayers(
              loadPrayerTimesFn: _loadPrayerSlots,
            );
          }
        },
        onOpenDetailedSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ).then((_) => _refreshStats());
        },
      ),
    ];

    Alignment alertAlignment = Alignment.center;
    if (_notifConfig.placement == 'أعلى الشاشة') {
      alertAlignment = Alignment.topCenter;
    } else if (_notifConfig.placement == 'أسفل الشاشة') {
      alertAlignment = Alignment.bottomCenter;
    }

    return Theme(
      data: theme,
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontFamily: _appSettings.fontFamily,
          fontSize: 14 * _appSettings.appFontScale,
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            backgroundColor: bgColor,
            appBar: AppBar(
              elevation: 0,
              backgroundColor: isDark ? const Color(0xFF0E1626) : primary,
              foregroundColor: Colors.white,
              title: Text(
                'أذكاري',
                style: TextStyle(
                  fontFamily: _appSettings.fontFamily,
                  fontWeight: FontWeight.bold,
                  fontSize: 19 *
                      _appSettings.appFontScale *
                      _appSettings.largeTextScale,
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
                if (_activeAdhanPayload != null &&
                    _appSettings.adhanNotificationEnabled)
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
                            _adhkarSectionIndex = 2;
                            _tabIndex = 1;
                          });
                        }
                      },
                    ),
                  ),
                if (_primaryAlert != null)
                  Align(
                    alignment: alertAlignment,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _buildPrimarySelectedAlertWidget(_primaryAlert!),
                    ),
                  ),
              ],
            ),
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: _tabIndex,
              type: BottomNavigationBarType.fixed,
              backgroundColor: isDark ? const Color(0xFF0E1626) : cardColor,
              selectedItemColor: primary,
              unselectedItemColor:
                  isDark ? AppColors.darkSubtext : AppColors.lightSubtext,
              selectedLabelStyle: TextStyle(
                fontFamily: _appSettings.fontFamily,
                fontWeight: FontWeight.bold,
                fontSize: 11 *
                    _appSettings.appFontScale *
                    _appSettings.smallTextScale,
              ),
              unselectedLabelStyle: TextStyle(
                fontFamily: _appSettings.fontFamily,
                fontSize: 10.5 *
                    _appSettings.appFontScale *
                    _appSettings.smallTextScale,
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
