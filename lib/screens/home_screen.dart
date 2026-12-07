import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/adhkar/adhkar_bundle.dart';
import '../data/adhkar/adhkar_my_notifications.dart';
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
  final int? remainingWird;

  const _PrimaryAlertBannerData({
    required this.title,
    required this.body,
    required this.isWird,
    required this.durationSeconds,
    this.remainingWird,
  });

  _PrimaryAlertBannerData copyWith({
    String? title,
    String? body,
    bool? isWird,
    int? durationSeconds,
    int? remainingWird,
  }) {
    return _PrimaryAlertBannerData(
      title: title ?? this.title,
      body: body ?? this.body,
      isWird: isWird ?? this.isWird,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      remainingWird: remainingWird ?? this.remainingWird,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const MethodChannel _overlayChannel =
      MethodChannel('muslim_adhkar/overlay_channel');

  int _tabIndex = 0; // 0: اليوم, 1: الأذكار, 2: المسبحة, 3: القبلة, 4: الإشعار, 5: الإعدادات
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
  Timer? _morningEveningTimer;
  String? _lastMorningEveningKey;

  StreamSubscription<AdhanAlertPayload?>? _adhanSub;
  StreamSubscription<List<DailyActivityRecord>>? _historySub;
  StreamSubscription<WirdCountdownState>? _wirdSub;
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

    _wirdSub = NotificationService.wirdStateStream.listen((wirdState) {
      if (!mounted) return;
      final current = _primaryAlert;
      if (current != null && current.isWird) {
        setState(() {
          _primaryAlert = current.copyWith(
            title: '${wirdState.title} • المتبقي ${wirdState.remainingCount}',
            body: wirdState.text,
            remainingWird: wirdState.remainingCount,
          );
        });
      }
    });

    AdhanNotificationController.startBackgroundWatch(
      loadPrayerTimesFn: _loadPrayerSlots,
    );
  }

  @override
  void dispose() {
    _alertAutoHideTimer?.cancel();
    _periodicReminderTimer?.cancel();
    _morningEveningTimer?.cancel();
    _adhanSub?.cancel();
    _historySub?.cancel();
    _wirdSub?.cancel();
    super.dispose();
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

  Future<String> _pickMainDhikrFromData() async {
    try {
      final records = await AdhkarBundleRepository.loadAll();
      final texts = records
          .map((e) => e.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      if (texts.isNotEmpty) {
        return texts[Random().nextInt(texts.length)];
      }
    } catch (_) {}

    if (myNotificationAdhkarList.isNotEmpty) {
      return myNotificationAdhkarList[
              Random().nextInt(myNotificationAdhkarList.length)]
          .text;
    }
    return _notifConfig.selectedWirdText;
  }

  void _startMorningEveningWatch() {
    _morningEveningTimer?.cancel();
    _morningEveningTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted || !_notifConfig.notifEnabled) return;
      final now = DateTime.now();

      final mTime = _appSettings.morningAdhkarTime;
      if (now.hour == mTime.hour && now.minute == mTime.minute) {
        final key = 'm_${now.year}_${now.month}_${now.day}';
        if (_lastMorningEveningKey != key) {
          _lastMorningEveningKey = key;
          _showPrimaryAlert(
            title: 'أذكار الصباح',
            body:
                'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.',
            isWird: false,
            durationSeconds: _notifConfig.wirdDisplaySeconds,
          );
        }
        return;
      }

      final eTime = _appSettings.eveningAdhkarTime;
      if (now.hour == eTime.hour && now.minute == eTime.minute) {
        final key = 'e_${now.year}_${now.month}_${now.day}';
        if (_lastMorningEveningKey != key) {
          _lastMorningEveningKey = key;
          _showPrimaryAlert(
            title: 'أذكار المساء',
            body:
                'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.',
            isWird: false,
            durationSeconds: _notifConfig.wirdDisplaySeconds,
          );
        }
      }
    });
  }

  void _reschedulePeriodicAlert() {
    _periodicReminderTimer?.cancel();
    final active = _notifConfig.notifEnabled || _notifConfig.wirdAlertEnabled;
    if (!active) return;

    final intervalMins = _notifConfig.intervalMinutes.clamp(5, 180);
    _periodicReminderTimer = Timer.periodic(
      Duration(minutes: intervalMins),
      (_) async {
        if (!mounted) return;
        if (_notifConfig.notifEnabled) {
          final dhikrText = await _pickMainDhikrFromData();
          if (!mounted) return;
          await _showPrimaryAlert(
            title: 'ذكر من أذكاري • كل $intervalMins دقيقة',
            body: dhikrText,
            isWird: false,
            durationSeconds: _notifConfig.wirdDisplaySeconds,
          );
        } else if (_notifConfig.wirdAlertEnabled) {
          await _showPrimaryAlert(
            title: 'تذكير الورد',
            body: _notifConfig.selectedWirdText,
            isWird: true,
            durationSeconds: _notifConfig.wirdDisplaySeconds,
          );
        }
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

    int? remainingWird;
    String resolvedTitle = title;
    String resolvedBody = body;

    if (isWird) {
      final wirdState =
          await NotificationService.ensureWirdCountdownInitialized();
      remainingWird = wirdState.remainingCount;
      resolvedTitle = '${wirdState.title} • المتبقي $remainingWird';
      resolvedBody = wirdState.text;
    } else if (body.trim().isEmpty) {
      resolvedBody = await _pickMainDhikrFromData();
    }

    try {
      await _overlayChannel.invokeMethod('showPrimaryNotification', {
        'title': resolvedTitle,
        'body': resolvedBody,
        'shapeIndex': _notifConfig.shapeIndex,
        'placement': _notifConfig.placement,
        'colorName': _notifConfig.colorName,
        'iconShapeName': _notifConfig.iconShapeName,
        'fontFamily': _notifConfig.alertFontFamily,
        'sizeScale': _notifConfig.notifSizeScale,
        'decoration': _notifConfig.notifDecoration,
        'isWird': isWird,
        'remainingWird': remainingWird,
        'durationSeconds': durationSeconds,
        'soundEnabled': _appSettings.notifSoundEnabled,
        'vibrationEnabled': _appSettings.notifVibrationEnabled,
      });
    } catch (_) {}

    _alertAutoHideTimer?.cancel();
    if (!mounted) return;

    setState(() {
      _primaryAlert = _PrimaryAlertBannerData(
        title: resolvedTitle,
        body: resolvedBody,
        isWird: isWird,
        durationSeconds: durationSeconds,
        remainingWird: remainingWird,
      );
    });

    final safeSec = durationSeconds.clamp(4, 90);
    _alertAutoHideTimer = Timer(Duration(seconds: safeSec), () {
      if (mounted) {
        setState(() => _primaryAlert = null);
      }
    });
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
        height: 1.65,
        color: color,
        fontWeight: FontWeight.w600,
      );
    }
    return TextStyle(
      fontFamily: family,
      fontSize: fontSize,
      height: 1.55,
      color: color,
      fontWeight: FontWeight.w600,
    );
  }

  Widget _buildPrimarySelectedAlertWidget(_PrimaryAlertBannerData alert) {
    final s = _notifConfig.notifSizeScale.clamp(0.8, 1.4);
    final idx = _notifConfig.shapeIndex.clamp(0, 4);
    final dec = _notifConfig.notifDecoration;

    final accent = _notifConfig.colorName == 'زمردي'
        ? const Color(0xFF10B981)
        : _notifConfig.colorName == 'فيروزي'
            ? const Color(0xFF14B8A6)
            : _notifConfig.colorName == 'كحلي'
                ? const Color(0xFF2563EB)
                : const Color(0xFFF59E0B);

    BorderRadius radius;
    EdgeInsets pad;
    switch (idx) {
      case 0:
        radius = BorderRadius.circular(36);
        pad = EdgeInsets.symmetric(horizontal: 18 * s, vertical: 14 * s);
        break;
      case 1:
        radius = BorderRadius.circular(22);
        pad = EdgeInsets.all(16 * s);
        break;
      case 2:
        radius = BorderRadius.circular(14);
        pad = EdgeInsets.symmetric(horizontal: 14 * s, vertical: 11 * s);
        break;
      case 3:
        radius = const BorderRadius.horizontal(
          right: Radius.circular(24),
          left: Radius.circular(10),
        );
        pad = EdgeInsets.all(15 * s);
        break;
      case 4:
      default:
        radius = BorderRadius.circular(26);
        pad = EdgeInsets.all(20 * s);
        break;
    }

    const cardSurface = Color(0xFFFDFEFE);
    const darkInk = Color(0xFF0F172A);

    return Material(
      elevation: 14,
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: alert.isWird
            ? () async {
                final next = await NotificationService.decrementWirdOnTap(
                  updateActiveAlert: false,
                );
                await AzkariHubService.recordDailyActivity(wirdDelta: 1);
                await _refreshStats();
                if (!mounted) return;
                setState(() {
                  _primaryAlert = alert.copyWith(
                    title: '${next.title} • المتبقي ${next.remainingCount}',
                    remainingWird: next.remainingCount,
                  );
                });
              }
            : () async {
                _alertAutoHideTimer?.cancel();
                setState(() => _primaryAlert = null);
                await _suppressBlackBar();
                await AzkariHubService.recordDailyActivity(adhkarDelta: 1);
                await _refreshStats();
              },
        child: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: pad,
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: radius,
            border: Border.all(
              color: accent,
              width: dec ? 2.5 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(dec ? 0.36 : 0.16),
                blurRadius: dec ? 20 : 8,
                spreadRadius: dec ? 1.5 : 0,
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
                    width: 34 * s,
                    height: 34 * s,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _resolveAlertIcon(),
                      color: accent,
                      size: 19 * s,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (dec) ...[
                    Icon(Icons.auto_awesome_rounded,
                        color: accent, size: 17 * s),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      alert.title,
                      style: TextStyle(
                        fontFamily: _notifConfig.alertFontFamily,
                        fontWeight: FontWeight.bold,
                        fontSize: 13 * s * _appSettings.appFontScale,
                        color: accent,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon:
                        const Icon(Icons.close_rounded, color: Colors.black54),
                    onPressed: () {
                      _alertAutoHideTimer?.cancel();
                      setState(() => _primaryAlert = null);
                      _suppressBlackBar();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                alert.body,
                textAlign: TextAlign.center,
                style: _resolveAlertBodyStyle(
                  (idx == 4 ? 21 : 18.5) * s * _appSettings.appFontScale,
                  darkInk,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (alert.isWird)
                    TextButton.icon(
                      onPressed: () async {
                        _alertAutoHideTimer?.cancel();
                        setState(() => _primaryAlert = null);
                        await _suppressBlackBar();
                        await NotificationService.snoozeWirdReminder(
                          minutes: 60,
                        );
                      },
                      icon: const Icon(Icons.snooze_rounded, size: 18),
                      label: Text(
                        'لاحقاً',
                        style:
                            TextStyle(fontFamily: _notifConfig.alertFontFamily),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () async {
                      if (alert.isWird) {
                        final next = await NotificationService.decrementWirdOnTap(
                          updateActiveAlert: false,
                        );
                        await AzkariHubService.recordDailyActivity(wirdDelta: 1);
                        await _refreshStats();
                        if (!mounted) return;
                        setState(() {
                          _primaryAlert = alert.copyWith(
                            title:
                                '${next.title} • المتبقي ${next.remainingCount}',
                            remainingWird: next.remainingCount,
                          );
                        });
                      } else {
                        _alertAutoHideTimer?.cancel();
                        setState(() => _primaryAlert = null);
                        await _suppressBlackBar();
                        await AzkariHubService.recordDailyActivity(
                            adhkarDelta: 1);
                        await _refreshStats();
                      }
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      alert.isWird && alert.remainingWird != null
                          ? 'تم (${alert.remainingWird})'
                          : 'تم',
                      style:
                          TextStyle(fontFamily: _notifConfig.alertFontFamily),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
          setState(() => _appSettings = nextState);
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
                      padding: const EdgeInsets.all(16),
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
