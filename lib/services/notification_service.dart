import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../data/adhkar/adhkar_my_notifications.dart';
import '../data/adhkar/wird_items.dart';

enum NotificationStylePreset {
  feminineFloral,
  feminineRoseGold,
  masculineRoyal,
  masculineEmeraldSand,
  customTheme,
}

enum OverlayAnchorPosition {
  top,
  center,
  bottom,
}

enum OverlaySideAlignment {
  right,
  center,
  left,
}

enum OverlayCardSize {
  compact,
  standard,
  large,
}

class AzkariSettingsConfig {
  final NotificationStylePreset stylePreset;
  final OverlayAnchorPosition anchorPosition;
  final OverlaySideAlignment sideAlignment;
  final OverlayCardSize cardSize;
  final double cardScaleFactor;
  final bool showOrnaments;
  final bool showAboveApps;

  final int customPrimaryColor;
  final int customSecondaryColor;
  final int customSurfaceStartColor;
  final int customSurfaceEndColor;
  final int customBorderColor;
  final int customTextColor;

  final double customAlignmentX;
  final double customAlignmentY;
  final bool useCustomAlignment;

  final String fontFamily;
  final double appFontScale;
  final bool compassAutoCalibrate;
  final bool prayerTimesReminderEnabled;
  final int prayerReminderMinutesBefore;
  final bool tasbihHapticEnabled;
  final int tasbihDefaultTarget;

  final bool generalNotifications;
  final bool morningNotifications;
  final bool eveningNotifications;
  final bool wirdNotifications;
  final bool periodicNotifications;
  final bool backgroundWorkEnabled;

  final int morningHour;
  final int morningMinute;
  final int eveningHour;
  final int eveningMinute;
  final int wirdHour;
  final int wirdMinute;
  final int intervalMinutes;

  const AzkariSettingsConfig({
    this.stylePreset = NotificationStylePreset.masculineRoyal,
    this.anchorPosition = OverlayAnchorPosition.top,
    this.sideAlignment = OverlaySideAlignment.center,
    this.cardSize = OverlayCardSize.standard,
    this.cardScaleFactor = 1.0,
    this.showOrnaments = true,
    this.showAboveApps = true,
    this.customPrimaryColor = 0xFF0F766E,
    this.customSecondaryColor = 0xFFD97706,
    this.customSurfaceStartColor = 0xFFFFFFFF,
    this.customSurfaceEndColor = 0xFFF0FDFA,
    this.customBorderColor = 0xFF2DD4BF,
    this.customTextColor = 0xFF102A27,
    this.customAlignmentX = 0.0,
    this.customAlignmentY = -0.75,
    this.useCustomAlignment = false,
    this.fontFamily = 'Cairo',
    this.appFontScale = 1.0,
    this.compassAutoCalibrate = true,
    this.prayerTimesReminderEnabled = true,
    this.prayerReminderMinutesBefore = 10,
    this.tasbihHapticEnabled = true,
    this.tasbihDefaultTarget = 33,
    this.generalNotifications = true,
    this.morningNotifications = true,
    this.eveningNotifications = true,
    this.wirdNotifications = true,
    this.periodicNotifications = true,
    this.backgroundWorkEnabled = true,
    this.morningHour = 8,
    this.morningMinute = 0,
    this.eveningHour = 17,
    this.eveningMinute = 0,
    this.wirdHour = 20,
    this.wirdMinute = 0,
    this.intervalMinutes = 10,
  });

  AzkariSettingsConfig copyWith({
    NotificationStylePreset? stylePreset,
    OverlayAnchorPosition? anchorPosition,
    OverlaySideAlignment? sideAlignment,
    OverlayCardSize? cardSize,
    double? cardScaleFactor,
    bool? showOrnaments,
    bool? showAboveApps,
    int? customPrimaryColor,
    int? customSecondaryColor,
    int? customSurfaceStartColor,
    int? customSurfaceEndColor,
    int? customBorderColor,
    int? customTextColor,
    double? customAlignmentX,
    double? customAlignmentY,
    bool? useCustomAlignment,
    String? fontFamily,
    double? appFontScale,
    bool? compassAutoCalibrate,
    bool? prayerTimesReminderEnabled,
    int? prayerReminderMinutesBefore,
    bool? tasbihHapticEnabled,
    int? tasbihDefaultTarget,
    bool? generalNotifications,
    bool? morningNotifications,
    bool? eveningNotifications,
    bool? wirdNotifications,
    bool? periodicNotifications,
    bool? backgroundWorkEnabled,
    int? morningHour,
    int? morningMinute,
    int? eveningHour,
    int? eveningMinute,
    int? wirdHour,
    int? wirdMinute,
    int? intervalMinutes,
  }) {
    return AzkariSettingsConfig(
      stylePreset: stylePreset ?? this.stylePreset,
      anchorPosition: anchorPosition ?? this.anchorPosition,
      sideAlignment: sideAlignment ?? this.sideAlignment,
      cardSize: cardSize ?? this.cardSize,
      cardScaleFactor: cardScaleFactor ?? this.cardScaleFactor,
      showOrnaments: showOrnaments ?? this.showOrnaments,
      showAboveApps: showAboveApps ?? this.showAboveApps,
      customPrimaryColor: customPrimaryColor ?? this.customPrimaryColor,
      customSecondaryColor: customSecondaryColor ?? this.customSecondaryColor,
      customSurfaceStartColor:
          customSurfaceStartColor ?? this.customSurfaceStartColor,
      customSurfaceEndColor: customSurfaceEndColor ?? this.customSurfaceEndColor,
      customBorderColor: customBorderColor ?? this.customBorderColor,
      customTextColor: customTextColor ?? this.customTextColor,
      customAlignmentX: customAlignmentX ?? this.customAlignmentX,
      customAlignmentY: customAlignmentY ?? this.customAlignmentY,
      useCustomAlignment: useCustomAlignment ?? this.useCustomAlignment,
      fontFamily: fontFamily ?? this.fontFamily,
      appFontScale: appFontScale ?? this.appFontScale,
      compassAutoCalibrate: compassAutoCalibrate ?? this.compassAutoCalibrate,
      prayerTimesReminderEnabled:
          prayerTimesReminderEnabled ?? this.prayerTimesReminderEnabled,
      prayerReminderMinutesBefore:
          prayerReminderMinutesBefore ?? this.prayerReminderMinutesBefore,
      tasbihHapticEnabled: tasbihHapticEnabled ?? this.tasbihHapticEnabled,
      tasbihDefaultTarget: tasbihDefaultTarget ?? this.tasbihDefaultTarget,
      generalNotifications: generalNotifications ?? this.generalNotifications,
      morningNotifications: morningNotifications ?? this.morningNotifications,
      eveningNotifications: eveningNotifications ?? this.eveningNotifications,
      wirdNotifications: wirdNotifications ?? this.wirdNotifications,
      periodicNotifications: periodicNotifications ?? this.periodicNotifications,
      backgroundWorkEnabled:
          backgroundWorkEnabled ?? this.backgroundWorkEnabled,
      morningHour: morningHour ?? this.morningHour,
      morningMinute: morningMinute ?? this.morningMinute,
      eveningHour: eveningHour ?? this.eveningHour,
      eveningMinute: eveningMinute ?? this.eveningMinute,
      wirdHour: wirdHour ?? this.wirdHour,
      wirdMinute: wirdMinute ?? this.wirdMinute,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
    );
  }
}

typedef NotificationAppearanceConfig = AzkariSettingsConfig;

class NotificationPalette {
  final Color primaryColor;
  final Color secondaryColor;
  final Color surfaceStart;
  final Color surfaceEnd;
  final Color borderColor;
  final Color textColor;
  final Color mutedTextColor;
  final Color badgeBg;
  final Color badgeText;
  final String ornamentGlyph;
  final String styleLabel;

  const NotificationPalette({
    required this.primaryColor,
    required this.secondaryColor,
    required this.surfaceStart,
    required this.surfaceEnd,
    required this.borderColor,
    required this.textColor,
    required this.mutedTextColor,
    required this.badgeBg,
    required this.badgeText,
    required this.ornamentGlyph,
    required this.styleLabel,
  });

  static NotificationPalette fromConfig(AzkariSettingsConfig config) {
    switch (config.stylePreset) {
      case NotificationStylePreset.feminineFloral:
        return const NotificationPalette(
          primaryColor: Color(0xFFD85A8A),
          secondaryColor: Color(0xFF9D72C8),
          surfaceStart: Color(0xFFFFF5F8),
          surfaceEnd: Color(0xFFF7EEFF),
          borderColor: Color(0xFFE9A8C2),
          textColor: Color(0xFF3B1E2E),
          mutedTextColor: Color(0xFF7A4B63),
          badgeBg: Color(0xFFFCE4EE),
          badgeText: Color(0xFFB83B6B),
          ornamentGlyph: '✿ ❀ ✿',
          styleLabel: 'نسائي ناعم — وردي ولافندر',
        );
      case NotificationStylePreset.feminineRoseGold:
        return const NotificationPalette(
          primaryColor: Color(0xFFC25975),
          secondaryColor: Color(0xFFD49A6A),
          surfaceStart: Color(0xFFFFFAF7),
          surfaceEnd: Color(0xFFFFF0F3),
          borderColor: Color(0xFFEAB8A8),
          textColor: Color(0xFF3E2228),
          mutedTextColor: Color(0xFF835560),
          badgeBg: Color(0xFFFDE8EC),
          badgeText: Color(0xFFA6435E),
          ornamentGlyph: '❀ ✧ ❀',
          styleLabel: 'نسائي راقٍ — روز جولد وكريمي',
        );
      case NotificationStylePreset.masculineEmeraldSand:
        return const NotificationPalette(
          primaryColor: Color(0xFF0F766E),
          secondaryColor: Color(0xFF0284C7),
          surfaceStart: Color(0xFFFFFFFF),
          surfaceEnd: Color(0xFFECFDF5),
          borderColor: Color(0xFF2DD4BF),
          textColor: Color(0xFF102A27),
          mutedTextColor: Color(0xFF3F625E),
          badgeBg: Color(0xFFCCFBF1),
          badgeText: Color(0xFF0F766E),
          ornamentGlyph: '◈ ✦ ◈',
          styleLabel: 'رجالي عصري — أبيض وفيروزي مضيء',
        );
      case NotificationStylePreset.customTheme:
        final p = Color(config.customPrimaryColor);
        final s = Color(config.customSecondaryColor);
        final st = Color(config.customSurfaceStartColor);
        final en = Color(config.customSurfaceEndColor);
        final bd = Color(config.customBorderColor);
        final tx = Color(config.customTextColor);
        return NotificationPalette(
          primaryColor: p,
          secondaryColor: s,
          surfaceStart: st,
          surfaceEnd: en,
          borderColor: bd,
          textColor: tx,
          mutedTextColor: tx.withOpacity(0.72),
          badgeBg: p.withOpacity(0.12),
          badgeText: p,
          ornamentGlyph: '✦ ❖ ✦',
          styleLabel: 'تصميم مخصص بالكامل',
        );
      case NotificationStylePreset.masculineRoyal:
        return const NotificationPalette(
          primaryColor: Color(0xFF1B5E4A),
          secondaryColor: Color(0xFFC59B27),
          surfaceStart: Color(0xFFF4F9F6),
          surfaceEnd: Color(0xFFFAF5E6),
          borderColor: Color(0xFFD5BE78),
          textColor: Color(0xFF132A22),
          mutedTextColor: Color(0xFF426356),
          badgeBg: Color(0xFFE3F1EB),
          badgeText: Color(0xFF144E3D),
          ornamentGlyph: '❖ ✦ ❖',
          styleLabel: 'رجالي ملكي — زمردي وذهبي',
        );
    }
  }
}

class WirdCountdownState {
  final String itemId;
  final String title;
  final String text;
  final int remainingCount;
  final int targetCount;
  final DateTime? updatedAt;

  const WirdCountdownState({
    required this.itemId,
    required this.title,
    required this.text,
    required this.remainingCount,
    required this.targetCount,
    this.updatedAt,
  });

  bool get isCompleted => remainingCount <= 0;

  WirdCountdownState copyWith({
    String? itemId,
    String? title,
    String? text,
    int? remainingCount,
    int? targetCount,
    DateTime? updatedAt,
  }) {
    return WirdCountdownState(
      itemId: itemId ?? this.itemId,
      title: title ?? this.title,
      text: text ?? this.text,
      remainingCount: remainingCount ?? this.remainingCount,
      targetCount: targetCount ?? this.targetCount,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'title': title,
        'text': text,
        'remainingCount': remainingCount,
        'targetCount': targetCount,
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory WirdCountdownState.fromJson(Map<String, dynamic> json) {
    final int target =
        (int.tryParse((json['targetCount'] ?? 33).toString()) ?? 33)
            .clamp(1, 10000);
    final int rem =
        (int.tryParse((json['remainingCount'] ?? target).toString()) ?? target)
            .clamp(0, target);
    return WirdCountdownState(
      itemId: (json['itemId'] ?? 'w_default').toString(),
      title: (json['title'] ?? 'وِرْدِي الْيَوْمِي').toString(),
      text: (json['text'] ?? 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ').toString(),
      remainingCount: rem,
      targetCount: target,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}

class ActiveDhikrAlert {
  final String id;
  final String routeTarget;
  final String categoryTitle;
  final String title;
  final String body;
  final int? remainingWird;
  final int? targetWird;
  final bool allowLater;
  final bool dismissOnTap;

  const ActiveDhikrAlert({
    required this.id,
    required this.routeTarget,
    required this.categoryTitle,
    required this.title,
    required this.body,
    this.remainingWird,
    this.targetWird,
    this.allowLater = false,
    this.dismissOnTap = false,
  });

  ActiveDhikrAlert copyWith({
    String? id,
    String? routeTarget,
    String? categoryTitle,
    String? title,
    String? body,
    int? remainingWird,
    int? targetWird,
    bool? allowLater,
    bool? dismissOnTap,
  }) {
    return ActiveDhikrAlert(
      id: id ?? this.id,
      routeTarget: routeTarget ?? this.routeTarget,
      categoryTitle: categoryTitle ?? this.categoryTitle,
      title: title ?? this.title,
      body: body ?? this.body,
      remainingWird: remainingWird ?? this.remainingWird,
      targetWird: targetWird ?? this.targetWird,
      allowLater: allowLater ?? this.allowLater,
      dismissOnTap: dismissOnTap ?? this.dismissOnTap,
    );
  }
}

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _overlayChannel =
      MethodChannel('muslim_adhkar/overlay_channel');

  static bool _initialized = false;
  static bool _isRescheduling = false;

  static const String _periodChannelId = 'azkari_period_channel_v2';
  static const String _wirdChannelId = 'azkari_wird_channel_v2';
  static const String _periodicChannelId = 'azkari_periodic_channel_v2';
  static const String _prayerChannelId = 'azkari_prayer_channel_v2';
  static const String _launcherChannelId = 'azkari_launcher_channel_v2';

  static const int _morningId = 101;
  static const int _eveningId = 102;
  static const int _wirdScheduledId = 150;
  static const int _wirdCountdownNotifId = 151;
  static const int _persistentLauncherId = 200;
  static const int _periodicBaseId = 300;
  static const int _prayerBaseId = 500;
  static const int _testNotifId = 999;

  static const String _wirdStateKey = 'wird_countdown_state_v2';
  static const String _wirdHourKey = 'wirdReminderHour';
  static const String _wirdMinuteKey = 'wirdReminderMinute';
  static const String _wirdEnabledKey = 'wirdNotificationsEnabled';
  static const String _stylePresetKey = 'notificationStylePreset';
  static const String _anchorPosKey = 'overlayAnchorPosition';
  static const String _sideAlignKey = 'overlaySideAlignment';
  static const String _cardSizeKey = 'overlayCardSize';
  static const String _cardScaleKey = 'overlayCardScaleFactor';
  static const String _showOrnamentsKey = 'overlayShowOrnaments';
  static const String _showAboveAppsKey = 'overlayShowAboveApps';
  static const String _customPrimaryKey = 'overlayCustomPrimary';
  static const String _customSecondaryKey = 'overlayCustomSecondary';
  static const String _customSurfStartKey = 'overlayCustomSurfStart';
  static const String _customSurfEndKey = 'overlayCustomSurfEnd';
  static const String _customBorderKey = 'overlayCustomBorder';
  static const String _customTextKey = 'overlayCustomText';
  static const String _customAlignXKey = 'overlayCustomAlignX';
  static const String _customAlignYKey = 'overlayCustomAlignY';
  static const String _useCustomAlignKey = 'overlayUseCustomAlign';
  static const String _fontFamilyKey = 'appFontFamily';
  static const String _appFontScaleKey = 'appFontScale';
  static const String _compassCalibrateKey = 'compassAutoCalibrate';
  static const String _prayerReminderKey = 'prayerTimesReminderEnabled';
  static const String _prayerBeforeMinKey = 'prayerReminderMinutesBefore';
  static const String _tasbihHapticKey = 'tasbihHapticEnabled';
  static const String _tasbihTargetKey = 'tasbihDefaultTarget';
  static const String _customAdhkarKey = 'modular_custom_adhkar_v2';
  static const String _customWirdKey = 'modular_custom_wird_v2';

  static final StreamController<ActiveDhikrAlert?> _alertStreamController =
      StreamController<ActiveDhikrAlert?>.broadcast();
  static final StreamController<String> _navigationStreamController =
      StreamController<String>.broadcast();
  static final StreamController<WirdCountdownState> _wirdStreamController =
      StreamController<WirdCountdownState>.broadcast();
  static final StreamController<AzkariSettingsConfig>
      _settingsStreamController =
      StreamController<AzkariSettingsConfig>.broadcast();

  static Stream<ActiveDhikrAlert?> get activeAlertStream =>
      _alertStreamController.stream;
  static Stream<String> get navigationStream => _navigationStreamController.stream;
  static Stream<WirdCountdownState> get wirdStateStream =>
      _wirdStreamController.stream;
  static Stream<AzkariSettingsConfig> get settingsStream =>
      _settingsStreamController.stream;
  static Stream<AzkariSettingsConfig> get appearanceStream =>
      _settingsStreamController.stream;

  static void Function(String routeName)? onNavigateToRoute;
  static ActiveDhikrAlert? _currentAlert;
  static ActiveDhikrAlert? get currentAlert => _currentAlert;

  static final List<void Function(String routeName)> _routeListeners = [];
  static final List<void Function(WirdCountdownState state)> _wirdListeners = [];
  static final List<void Function(ActiveDhikrAlert? alert)> _alertListeners = [];
  static final List<void Function(AzkariSettingsConfig config)>
      _settingsListeners = [];

  static void addRouteListener(void Function(String routeName) listener) {
    if (!_routeListeners.contains(listener)) _routeListeners.add(listener);
  }

  static void removeRouteListener(void Function(String routeName) listener) {
    _routeListeners.remove(listener);
  }

  static void addWirdListener(void Function(WirdCountdownState state) listener) {
    if (!_wirdListeners.contains(listener)) _wirdListeners.add(listener);
  }

  static void removeWirdListener(void Function(WirdCountdownState state) listener) {
    _wirdListeners.remove(listener);
  }

  static void addAlertListener(void Function(ActiveDhikrAlert? alert) listener) {
    if (!_alertListeners.contains(listener)) _alertListeners.add(listener);
  }

  static void removeAlertListener(void Function(ActiveDhikrAlert? alert) listener) {
    _alertListeners.remove(listener);
  }

  static void addSettingsListener(
      void Function(AzkariSettingsConfig config) listener) {
    if (!_settingsListeners.contains(listener)) {
      _settingsListeners.add(listener);
    }
  }

  static void removeSettingsListener(
      void Function(AzkariSettingsConfig config) listener) {
    _settingsListeners.remove(listener);
  }

  static void addAppearanceListener(
      void Function(AzkariSettingsConfig config) listener) {
    addSettingsListener(listener);
  }

  static void removeAppearanceListener(
      void Function(AzkariSettingsConfig config) listener) {
    removeSettingsListener(listener);
  }

  // طلب صلاحية الظهور فوق التطبيقات مع إظهار أي خطأ بدلاً من تجاهله بصمت.
  static Future<void> requestOverlayPermission() async {
    try {
      await _overlayChannel.invokeMethod<void>(
        'requestOverlayPermission',
      );
    } on PlatformException catch (e) {
      debugPrint(
        'Overlay permission error: ${e.code} - ${e.message}',
      );
    } on MissingPluginException catch (e) {
      debugPrint('Overlay channel is not implemented: $e');
    } catch (e) {
      debugPrint('Unexpected overlay permission error: $e');
    }
  }

  // إرسال جميع إعدادات البطاقة إلى Android Native Overlay.
  static Future<void> pushNativeFloatingOverlay(
    ActiveDhikrAlert alert,
    AzkariSettingsConfig config,
  ) async {
    if (!config.showAboveApps) return;

    final NotificationPalette palette =
        NotificationPalette.fromConfig(config);

    try {
      final Map<String, dynamic> overlayData = {
        // محتوى البطاقة
        'id': alert.id,
        'title': alert.title,
        'body': alert.body,
        'categoryTitle': alert.categoryTitle,
        'routeTarget': alert.routeTarget,

        // بيانات الورد
        'remainingCount': alert.remainingWird ?? 0,
        'targetCount': alert.targetWird ?? 0,
        'allowLater': alert.allowLater,
        'dismissOnTap': alert.dismissOnTap,

        // الألوان
        'primaryColor': palette.primaryColor.value,
        'secondaryColor': palette.secondaryColor.value,
        'surfaceColor': palette.surfaceStart.value,
        'surfaceStartColor': palette.surfaceStart.value,
        'surfaceEndColor': palette.surfaceEnd.value,
        'borderColor': palette.borderColor.value,
        'textColor': palette.textColor.value,
        'mutedTextColor': palette.mutedTextColor.value,
        'badgeBgColor': palette.badgeBg.value,
        'badgeTextColor': palette.badgeText.value,

        // معلومات التصميم
        'stylePreset': config.stylePreset.name,
        'styleLabel': palette.styleLabel,
        'ornamentGlyph': palette.ornamentGlyph,
        'showOrnaments': config.showOrnaments,

        // حجم البطاقة
        'cardSize': config.cardSize.name,
        'cardScaleFactor': config.cardScaleFactor,
        'appFontScale': config.appFontScale,
        'scaleFactor': config.cardScaleFactor * config.appFontScale,

        // الخط
        'fontFamily': config.fontFamily,

        // موضع البطاقة
        'anchor': config.anchorPosition.name,
        'side': config.sideAlignment.name,
        'useCustomAlignment': config.useCustomAlignment,
        'customAlignmentX': config.customAlignmentX,
        'customAlignmentY': config.customAlignmentY,

        // خيارات العرض
        'showAboveApps': config.showAboveApps,
      };

      await _overlayChannel.invokeMethod<void>(
        'showFloatingDhikr',
        overlayData,
      );

      debugPrint(
        'Floating Dhikr overlay request sent: ${alert.id}',
      );
    } on PlatformException catch (e) {
      debugPrint(
        'Floating overlay platform error: ${e.code} - ${e.message}',
      );
    } on MissingPluginException catch (e) {
      debugPrint(
        'Floating overlay method not implemented: $e',
      );
    } catch (e) {
      debugPrint(
        'Unexpected floating overlay error: $e',
      );
    }
  }

  static Future<void> init({
    void Function(String routeName)? onNavigate,
  }) async {
    if (onNavigate != null) {
      onNavigateToRoute = onNavigate;
    }

    if (!_initialized) {
      tz.initializeTimeZones();
      try {
        final String localName = tz.local.name;
        if (localName.isEmpty || localName == 'UTC') {
          tz.setLocalLocation(tz.getLocation('Asia/Aden'));
        }
      } catch (_) {
        try {
          tz.setLocalLocation(tz.getLocation('UTC'));
        } catch (_) {}
      }

      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
      );

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _handleNotificationResponse,
        onDidReceiveBackgroundNotificationResponse:
            _handleBackgroundNotificationResponse,
      );

      final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
          _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        await androidPlugin.requestExactAlarmsPermission();
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _periodChannelId,
            'أذكار الصباح والمساء',
            description: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
            importance: Importance.max,
            playSound: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _wirdChannelId,
            'الورد اليومي والعد التنازلي',
            description: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
            importance: Importance.high,
            playSound: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _periodicChannelId,
            'الإشعارات العادية والدورية',
            description: 'إشعارات تختفي عند النقر وتذكير دوري من أذكاري',
            importance: Importance.high,
            playSound: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _prayerChannelId,
            'تذكير أوقات الصلوات',
            description: 'تنبيهات أوقات الصلوات الخمس والبوصلة',
            importance: Importance.high,
            playSound: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _launcherChannelId,
            'تشغيل أذكاري والصوت',
            description: 'إشعار سريع لفتح تطبيق أذكاري وتشغيل الأذكار والرقية',
            importance: Importance.low,
            playSound: false,
          ),
        );
      }

      _initialized = true;
    }

    await ensureWirdCountdownInitialized();
    await rescheduleAll();
  }

  @pragma('vm:entry-point')
  static void _handleBackgroundNotificationResponse(
      NotificationResponse response) {}

  static void _handleNotificationResponse(NotificationResponse response) {
    final String payload = response.payload ?? '';
    if (response.actionId == 'later_wird' || payload == 'later_wird') {
      snoozeWirdReminder(minutes: 15);
      return;
    }

    if (payload.startsWith('dismiss_route:')) {
      final int? notifId = int.tryParse(response.id.toString());
      if (notifId != null) {
        _plugin.cancel(notifId);
      }
      final String targetRoute = payload.replaceFirst('dismiss_route:', '');
      dismissCurrentAlert();
      navigateTo(targetRoute);
      return;
    }

    if (payload.startsWith('route:')) {
      final String targetRoute = payload.replaceFirst('route:', '');
      navigateTo(targetRoute);
    }
  }

  static void navigateTo(String routeName) {
    dismissCurrentAlert();
    _navigationStreamController.add(routeName);
    if (onNavigateToRoute != null) {
      onNavigateToRoute!(routeName);
    }
    for (final listener in List.of(_routeListeners)) {
      listener(routeName);
    }
  }

  static void dismissCurrentAlert() {
    _currentAlert = null;
    _alertStreamController.add(null);
    for (final listener in List.of(_alertListeners)) {
      listener(null);
    }
  }

  static Future<void> triggerStyledAlert(ActiveDhikrAlert alert) async {
    _currentAlert = alert;
    _alertStreamController.add(alert);
    for (final listener in List.of(_alertListeners)) {
      listener(alert);
    }
    final cfg = await getSettingsConfig();
    await pushNativeFloatingOverlay(alert, cfg);
  }

  static Future<AzkariSettingsConfig> getSettingsConfig() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String presetStr = prefs.getString(_stylePresetKey) ??
        NotificationStylePreset.masculineRoyal.name;
    final String anchorStr =
        prefs.getString(_anchorPosKey) ?? OverlayAnchorPosition.top.name;
    final String sideStr =
        prefs.getString(_sideAlignKey) ?? OverlaySideAlignment.center.name;
    final String sizeStr =
        prefs.getString(_cardSizeKey) ?? OverlayCardSize.standard.name;

    return AzkariSettingsConfig(
      stylePreset: NotificationStylePreset.values.firstWhere(
        (e) => e.name == presetStr,
        orElse: () => NotificationStylePreset.masculineRoyal,
      ),
      anchorPosition: OverlayAnchorPosition.values.firstWhere(
        (e) => e.name == anchorStr,
        orElse: () => OverlayAnchorPosition.top,
      ),
      sideAlignment: OverlaySideAlignment.values.firstWhere(
        (e) => e.name == sideStr,
        orElse: () => OverlaySideAlignment.center,
      ),
      cardSize: OverlayCardSize.values.firstWhere(
        (e) => e.name == sizeStr,
        orElse: () => OverlayCardSize.standard,
      ),
      cardScaleFactor:
          (prefs.getDouble(_cardScaleKey) ?? 1.0).clamp(0.75, 1.5),
      showOrnaments: prefs.getBool(_showOrnamentsKey) ?? true,
      showAboveApps: prefs.getBool(_showAboveAppsKey) ?? true,
      customPrimaryColor: prefs.getInt(_customPrimaryKey) ?? 0xFF0F766E,
      customSecondaryColor: prefs.getInt(_customSecondaryKey) ?? 0xFFD97706,
      customSurfaceStartColor:
          prefs.getInt(_customSurfStartKey) ?? 0xFFFFFFFF,
      customSurfaceEndColor: prefs.getInt(_customSurfEndKey) ?? 0xFFF0FDFA,
      customBorderColor: prefs.getInt(_customBorderKey) ?? 0xFF2DD4BF,
      customTextColor: prefs.getInt(_customTextKey) ?? 0xFF102A27,
      customAlignmentX:
          (prefs.getDouble(_customAlignXKey) ?? 0.0).clamp(-1.0, 1.0),
      customAlignmentY:
          (prefs.getDouble(_customAlignYKey) ?? -0.75).clamp(-1.0, 1.0),
      useCustomAlignment: prefs.getBool(_useCustomAlignKey) ?? false,
      fontFamily: prefs.getString(_fontFamilyKey) ?? 'Cairo',
      appFontScale: (prefs.getDouble(_appFontScaleKey) ?? 1.0).clamp(0.85, 1.45),
      compassAutoCalibrate: prefs.getBool(_compassCalibrateKey) ?? true,
      prayerTimesReminderEnabled: prefs.getBool(_prayerReminderKey) ?? true,
      prayerReminderMinutesBefore:
          (prefs.getInt(_prayerBeforeMinKey) ?? 10).clamp(0, 60),
      tasbihHapticEnabled: prefs.getBool(_tasbihHapticKey) ?? true,
      tasbihDefaultTarget:
          (prefs.getInt(_tasbihTargetKey) ?? 33).clamp(1, 10000),
      generalNotifications: prefs.getBool('generalNotifications') ?? true,
      morningNotifications: prefs.getBool('morningNotifications') ?? true,
      eveningNotifications: prefs.getBool('eveningNotifications') ?? true,
      wirdNotifications: prefs.getBool(_wirdEnabledKey) ?? true,
      periodicNotifications: prefs.getBool('periodicNotifications') ?? true,
      backgroundWorkEnabled: prefs.getBool('backgroundWorkEnabled') ?? true,
      morningHour: prefs.getInt('morningHour') ?? 8,
      morningMinute: prefs.getInt('morningMinute') ?? 0,
      eveningHour: prefs.getInt('eveningHour') ?? 17,
      eveningMinute: prefs.getInt('eveningMinute') ?? 0,
      wirdHour: prefs.getInt(_wirdHourKey) ?? 20,
      wirdMinute: prefs.getInt(_wirdMinuteKey) ?? 0,
      intervalMinutes: (prefs.getInt('intervalMinutes') ?? 10).clamp(1, 240),
    );
  }

  static Future<AzkariSettingsConfig> getAppearanceConfig() =>
      getSettingsConfig();

  static Future<void> saveSettingsConfig(AzkariSettingsConfig config) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_stylePresetKey, config.stylePreset.name);
    await prefs.setString(_anchorPosKey, config.anchorPosition.name);
    await prefs.setString(_sideAlignKey, config.sideAlignment.name);
    await prefs.setString(_cardSizeKey, config.cardSize.name);
    await prefs.setDouble(_cardScaleKey, config.cardScaleFactor);
    await prefs.setBool(_showOrnamentsKey, config.showOrnaments);
    await prefs.setBool(_showAboveAppsKey, config.showAboveApps);
    await prefs.setInt(_customPrimaryKey, config.customPrimaryColor);
    await prefs.setInt(_customSecondaryKey, config.customSecondaryColor);
    await prefs.setInt(_customSurfStartKey, config.customSurfaceStartColor);
    await prefs.setInt(_customSurfEndKey, config.customSurfaceEndColor);
    await prefs.setInt(_customBorderKey, config.customBorderColor);
    await prefs.setInt(_customTextKey, config.customTextColor);
    await prefs.setDouble(_customAlignXKey, config.customAlignmentX);
    await prefs.setDouble(_customAlignYKey, config.customAlignmentY);
    await prefs.setBool(_useCustomAlignKey, config.useCustomAlignment);
    await prefs.setString(_fontFamilyKey, config.fontFamily);
    await prefs.setDouble(_appFontScaleKey, config.appFontScale);
    await prefs.setBool(_compassCalibrateKey, config.compassAutoCalibrate);
    await prefs.setBool(_prayerReminderKey, config.prayerTimesReminderEnabled);
    await prefs.setInt(
        _prayerBeforeMinKey, config.prayerReminderMinutesBefore);
    await prefs.setBool(_tasbihHapticKey, config.tasbihHapticEnabled);
    await prefs.setInt(_tasbihTargetKey, config.tasbihDefaultTarget);

    await prefs.setBool('generalNotifications', config.generalNotifications);
    await prefs.setBool('morningNotifications', config.morningNotifications);
    await prefs.setBool('eveningNotifications', config.eveningNotifications);
    await prefs.setBool(_wirdEnabledKey, config.wirdNotifications);
    await prefs.setBool('periodicNotifications', config.periodicNotifications);
    await prefs.setBool('backgroundWorkEnabled', config.backgroundWorkEnabled);
    await prefs.setInt('morningHour', config.morningHour);
    await prefs.setInt('morningMinute', config.morningMinute);
    await prefs.setInt('eveningHour', config.eveningHour);
    await prefs.setInt('eveningMinute', config.eveningMinute);
    await prefs.setInt(_wirdHourKey, config.wirdHour);
    await prefs.setInt(_wirdMinuteKey, config.wirdMinute);
    await prefs.setInt('intervalMinutes', config.intervalMinutes);

    _settingsStreamController.add(config);
    for (final listener in List.of(_settingsListeners)) {
      listener(config);
    }
    await rescheduleAll();
  }

  static Future<void> saveAppearanceConfig(AzkariSettingsConfig config) =>
      saveSettingsConfig(config);

  static Future<List<WirdItem>> _loadCombinedWirdList() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<WirdItem> list = List<WirdItem>.from(initialWirdItems);
    final String? raw = prefs.getString(_customWirdKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = json.decode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              list.add(
                WirdItem(
                  id: (item['id'] ?? 'w_custom_${list.length}').toString(),
                  title: (item['title'] ?? 'وِرْدِي الْيَوْمِي').toString(),
                  text: (item['text'] ?? '').toString(),
                  targetCount:
                      (int.tryParse((item['targetCount'] ?? 33).toString()) ??
                              33)
                          .clamp(1, 10000),
                  isCustom: true,
                ),
              );
            }
          }
        }
      } catch (_) {}
    }
    return list;
  }

  static Future<WirdCountdownState> ensureWirdCountdownInitialized({
    String? preferredItemId,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<WirdItem> items = await _loadCombinedWirdList();
    final WirdItem selected = preferredItemId != null
        ? items.firstWhere(
            (w) => w.id == preferredItemId,
            orElse: () => items.first,
          )
        : items.first;

    final String? rawState = prefs.getString(_wirdStateKey);
    if (rawState != null && rawState.isNotEmpty) {
      try {
        final decoded = json.decode(rawState);
        if (decoded is Map<String, dynamic>) {
          final state = WirdCountdownState.fromJson(decoded);
          if (preferredItemId == null || state.itemId == selected.id) {
            return state;
          }
        }
      } catch (_) {}
    }

    final initialState = WirdCountdownState(
      itemId: selected.id,
      title: selected.title,
      text: selected.text,
      remainingCount: selected.targetCount,
      targetCount: selected.targetCount,
      updatedAt: DateTime.now(),
    );
    await _persistAndPublishWirdState(initialState, showCountdownNotif: false);
    return initialState;
  }

  static Future<void> _persistAndPublishWirdState(
    WirdCountdownState state, {
    bool showCountdownNotif = true,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_wirdStateKey, json.encode(state.toJson()));
    _wirdStreamController.add(state);
    for (final listener in List.of(_wirdListeners)) {
      listener(state);
    }

    if (showCountdownNotif && _initialized) {
      final String statusLine = state.isCompleted
          ? 'تم إتمام الورد بحمد الله (${state.targetCount}/${state.targetCount})'
          : 'المتبقي تنازلياً: ${state.remainingCount} من ${state.targetCount}';

      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _wirdChannelId,
        'الورد اليومي والعد التنازلي',
        channelDescription: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
        importance: Importance.high,
        priority: Priority.high,
        onlyAlertOnce: true,
      );

      try {
        await _plugin.show(
          _wirdCountdownNotifId,
          '${state.title} • متبقي ${state.remainingCount}',
          '${state.text}\n$statusLine',
          const NotificationDetails(android: details),
          payload: 'route:/wird',
        );
      } catch (_) {}
    }
  }

  static Future<WirdCountdownState> decrementWirdOnTap({
    bool openAlertCard = false,
    bool updateActiveAlert = true,
  }) async {
    final WirdCountdownState current = await ensureWirdCountdownInitialized();
    final int nextRemaining =
        current.remainingCount > 0 ? current.remainingCount - 1 : 0;

    final WirdCountdownState updated = current.copyWith(
      remainingCount: nextRemaining,
      updatedAt: DateTime.now(),
    );

    await _persistAndPublishWirdState(updated, showCountdownNotif: true);

    if (openAlertCard) {
      await triggerStyledAlert(
        ActiveDhikrAlert(
          id: 'wird_tap_${DateTime.now().millisecondsSinceEpoch}',
          routeTarget: '/wird',
          categoryTitle: 'وِرْدِي الْيَوْمِي',
          title: updated.title,
          body: updated.text,
          remainingWird: updated.remainingCount,
          targetWird: updated.targetCount,
          allowLater: true,
          dismissOnTap: false,
        ),
      );
    } else if (updateActiveAlert && _currentAlert != null) {
      final refreshed = _currentAlert!.copyWith(
        remainingWird: updated.remainingCount,
        targetWird: updated.targetCount,
      );
      _currentAlert = refreshed;
      _alertStreamController.add(refreshed);
      for (final listener in List.of(_alertListeners)) {
        listener(refreshed);
      }
    }

    return updated;
  }

  static Future<WirdCountdownState> resetWirdCountdown() async {
    final WirdCountdownState current = await ensureWirdCountdownInitialized();
    final WirdCountdownState resetState = current.copyWith(
      remainingCount: current.targetCount,
      updatedAt: DateTime.now(),
    );
    await _persistAndPublishWirdState(resetState, showCountdownNotif: true);
    return resetState;
  }

  static Future<WirdCountdownState> selectWirdItem(WirdItem item) async {
    final WirdCountdownState state = WirdCountdownState(
      itemId: item.id,
      title: item.title,
      text: item.text,
      remainingCount: item.targetCount,
      targetCount: item.targetCount,
      updatedAt: DateTime.now(),
    );
    await _persistAndPublishWirdState(state, showCountdownNotif: true);
    return state;
  }

  static Future<void> snoozeWirdReminder({int minutes = 15}) async {
    if (!_initialized) await init();
    dismissCurrentAlert();
    await _plugin.cancel(_wirdCountdownNotifId);

    final WirdCountdownState state = await ensureWirdCountdownInitialized();
    final tz.TZDateTime snoozeTime =
        tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes));

    const AndroidNotificationDetails details = AndroidNotificationDetails(
      _wirdChannelId,
      'الورد اليومي والعد التنازلي',
      channelDescription: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
      importance: Importance.high,
      priority: Priority.high,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction('open_wird', 'فتح الورد'),
        AndroidNotificationAction('later_wird', 'لاحقاً'),
      ],
    );

    try {
      await _plugin.zonedSchedule(
        _wirdScheduledId,
        'تذكير الورد (لاحقاً) • متبقي ${state.remainingCount}',
        state.text,
        snoozeTime,
        const NotificationDetails(android: details),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'route:/wird',
      );
    } catch (_) {}
  }

  static Future<void> showWirdAlertNow({bool showSystemNotif = true}) async {
    if (!_initialized) await init();
    final WirdCountdownState state = await ensureWirdCountdownInitialized();

    await triggerStyledAlert(
      ActiveDhikrAlert(
        id: 'wird_alert_${DateTime.now().millisecondsSinceEpoch}',
        routeTarget: '/wird',
        categoryTitle: 'وِرْدِي الْيَوْمِي',
        title: '${state.title} • متبقي ${state.remainingCount}',
        body: state.text,
        remainingWird: state.remainingCount,
        targetWird: state.targetCount,
        allowLater: true,
        dismissOnTap: false,
      ),
    );

    if (showSystemNotif) {
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _wirdChannelId,
        'الورد اليومي والعد التنازلي',
        channelDescription: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
        importance: Importance.high,
        priority: Priority.high,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction('open_wird', 'فتح الورد'),
          AndroidNotificationAction('later_wird', 'لاحقاً'),
        ],
      );
      await _plugin.show(
        _wirdCountdownNotifId,
        '${state.title} • متبقي ${state.remainingCount}',
        '${state.text}\n(المتبقي: ${state.remainingCount} — اختر «لاحقاً» للتأجيل)',
        const NotificationDetails(android: details),
        payload: 'route:/wird',
      );
    }
  }

  static Future<void> showMorningAdhkarAlertNow({
    bool showSystemNotif = true,
  }) async {
    if (!_initialized) await init();
    const String title = 'أذكار الصباح';
    const String body =
        'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.';

    await triggerStyledAlert(
      const ActiveDhikrAlert(
        id: 'morning_alert',
        routeTarget: '/morning',
        categoryTitle: 'أذكار الصباح',
        title: title,
        body: body,
        allowLater: true,
        dismissOnTap: false,
      ),
    );

    if (showSystemNotif) {
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _periodChannelId,
        'أذكار الصباح والمساء',
        channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
        importance: Importance.max,
        priority: Priority.max,
        fullScreenIntent: true,
        category: AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(body),
      );
      await _plugin.show(
        _morningId,
        title,
        body,
        const NotificationDetails(android: details),
        payload: 'route:/morning',
      );
    }
  }

  static Future<void> showEveningAdhkarAlertNow({
    bool showSystemNotif = true,
  }) async {
    if (!_initialized) await init();
    const String title = 'أذكار المساء';
    const String body =
        'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.';

    await triggerStyledAlert(
      const ActiveDhikrAlert(
        id: 'evening_alert',
        routeTarget: '/evening',
        categoryTitle: 'أذكار المساء',
        title: title,
        body: body,
        allowLater: true,
        dismissOnTap: false,
      ),
    );

    if (showSystemNotif) {
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _periodChannelId,
        'أذكار الصباح والمساء',
        channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
        importance: Importance.max,
        priority: Priority.max,
        fullScreenIntent: true,
        category: AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(body),
      );
      await _plugin.show(
        _eveningId,
        title,
        body,
        const NotificationDetails(android: details),
        payload: 'route:/evening',
      );
    }
  }

  static Future<void> showDismissibleRegularNotification({
    int id = _testNotifId,
    required String title,
    required String body,
    String routeTarget = '/my_adhkar',
  }) async {
    if (!_initialized) await init();

    await triggerStyledAlert(
      ActiveDhikrAlert(
        id: 'reg_$id',
        routeTarget: routeTarget,
        categoryTitle: title,
        title: title,
        body: body,
        allowLater: false,
        dismissOnTap: true,
      ),
    );

    final AndroidNotificationDetails details = AndroidNotificationDetails(
      _periodicChannelId,
      'الإشعارات العادية والدورية',
      channelDescription: 'إشعارات تختفي عند النقر وتذكير دوري من أذكاري',
      importance: Importance.high,
      priority: Priority.high,
      autoCancel: true,
      styleInformation: BigTextStyleInformation(body),
    );

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(android: details),
      payload: 'dismiss_route:$routeTarget',
    );
  }

  static Future<List<String>> _loadMyAdhkarPool() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> pool =
        myNotificationAdhkarList.map((e) => e.text).toList();

    final String? rawCustom = prefs.getString(_customAdhkarKey);
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final decoded = json.decode(rawCustom);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final String cat = (item['category'] ?? 'أذكاري').toString();
              final String txt = (item['text'] ?? '').toString().trim();
              if (txt.isNotEmpty &&
                  (cat == 'أذكاري' || cat.contains('إشعار'))) {
                pool.insert(0, txt);
              }
            }
          }
        }
      } catch (_) {}
    }

    return pool.isNotEmpty
        ? pool
        : ['سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ.'];
  }

  static Future<void> showImmediateTestNotification({
    String title = 'أذكار الصباح',
    String body = 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ',
    String routeTarget = '/morning',
  }) async {
    await showDismissibleRegularNotification(
      id: _testNotifId,
      title: title,
      body: body,
      routeTarget: routeTarget,
    );
  }

  static Future<void> _syncPersistentLauncherNotification({
    required bool generalEnabled,
    required bool backgroundEnabled,
  }) async {
    if (!generalEnabled || !backgroundEnabled) {
      await _plugin.cancel(_persistentLauncherId);
      return;
    }

    const AndroidNotificationDetails details = AndroidNotificationDetails(
      _launcherChannelId,
      'تشغيل أذكاري والصوت',
      channelDescription: 'إشعار سريع لفتح تطبيق أذكاري وتشغيل الأذكار والرقية',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
    );

    await _plugin.show(
      _persistentLauncherId,
      'أذكاري — جاهز للتشغيل',
      'اضغط لفتح أذكار الصباح والمساء والرقية الشرعية وسورة الجمعة',
      const NotificationDetails(android: details),
      payload: 'route:/home',
    );
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static Future<void> scheduleDailyPrayers({
    required Map<String, TimeOfDay> prayerTimes,
    int minutesBefore = 10,
  }) async {
    if (!_initialized) await init();
    for (int i = 0; i < 12; i++) {
      await _plugin.cancel(_prayerBaseId + i);
    }

    final AzkariSettingsConfig cfg = await getSettingsConfig();
    if (!cfg.generalNotifications || !cfg.prayerTimesReminderEnabled) return;

    int idx = 0;
    for (final entry in prayerTimes.entries) {
      final String prayerName = entry.key;
      final TimeOfDay tod = entry.value;
      final tz.TZDateTime atTime = _nextInstanceOfTime(tod.hour, tod.minute);

      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _prayerChannelId,
        'تذكير أوقات الصلوات',
        channelDescription: 'تنبيهات أوقات الصلوات الخمس والبوصلة',
        importance: Importance.high,
        priority: Priority.high,
        autoCancel: true,
      );

      try {
        await _plugin.zonedSchedule(
          _prayerBaseId + (idx++),
          'حان الآن وقت صلاة $prayerName',
          'استقبل القبلة وتوجه إلى الصلاة — اضغط لفتح البوصلة وأوقات الصلاة',
          atTime,
          const NotificationDetails(android: details),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'dismiss_route:/compass',
        );
      } catch (_) {}

      if (minutesBefore > 0) {
        final tz.TZDateTime beforeTime =
            atTime.subtract(Duration(minutes: minutesBefore));
        try {
          await _plugin.zonedSchedule(
            _prayerBaseId + (idx++),
            'يقترب وقت صلاة $prayerName',
            'متبقي $minutesBefore دقائق على صلاة $prayerName',
            beforeTime,
            const NotificationDetails(android: details),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'dismiss_route:/prayer_times',
          );
        } catch (_) {}
      }
    }
  }

  static Future<void> rescheduleAll() async {
    if (!_initialized) {
      await init();
      return;
    }
    if (_isRescheduling) return;
    _isRescheduling = true;

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final bool generalEnabled = prefs.getBool('generalNotifications') ?? true;
      final bool morningEnabled = prefs.getBool('morningNotifications') ?? true;
      final bool eveningEnabled = prefs.getBool('eveningNotifications') ?? true;
      final bool wirdEnabled = prefs.getBool(_wirdEnabledKey) ?? true;
      final bool periodicEnabled = prefs.getBool('periodicNotifications') ?? true;
      final bool backgroundEnabled =
          prefs.getBool('backgroundWorkEnabled') ?? true;

      final int morningHour = prefs.getInt('morningHour') ?? 8;
      final int morningMinute = prefs.getInt('morningMinute') ?? 0;
      final int eveningHour = prefs.getInt('eveningHour') ?? 17;
      final int eveningMinute = prefs.getInt('eveningMinute') ?? 0;
      final int wirdHour = prefs.getInt(_wirdHourKey) ?? 20;
      final int wirdMinute = prefs.getInt(_wirdMinuteKey) ?? 0;
      final int intervalMinutes =
          (prefs.getInt('intervalMinutes') ?? 10).clamp(1, 240);

      await _plugin.cancel(_morningId);
      await _plugin.cancel(_eveningId);
      await _plugin.cancel(_wirdScheduledId);
      for (int i = 0; i < 12; i++) {
        await _plugin.cancel(_periodicBaseId + i);
      }

      if (!generalEnabled) {
        await _plugin.cancel(_persistentLauncherId);
        return;
      }

      await _syncPersistentLauncherNotification(
        generalEnabled: generalEnabled,
        backgroundEnabled: backgroundEnabled,
      );

      if (morningEnabled) {
        final tz.TZDateTime morningDate =
            _nextInstanceOfTime(morningHour, morningMinute);
        const String morningBody =
            'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.';
        const AndroidNotificationDetails morningDetails =
            AndroidNotificationDetails(
          _periodChannelId,
          'أذكار الصباح والمساء',
          channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.reminder,
          styleInformation: BigTextStyleInformation(morningBody),
        );
        try {
          await _plugin.zonedSchedule(
            _morningId,
            'أذكار الصباح',
            '$morningBody — حان وقت أذكار الصباح',
            morningDate,
            const NotificationDetails(android: morningDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'route:/morning',
          );
        } catch (_) {}
      }

      if (eveningEnabled) {
        final tz.TZDateTime eveningDate =
            _nextInstanceOfTime(eveningHour, eveningMinute);
        const String eveningBody =
            'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.';
        const AndroidNotificationDetails eveningDetails =
            AndroidNotificationDetails(
          _periodChannelId,
          'أذكار الصباح والمساء',
          channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.reminder,
          styleInformation: BigTextStyleInformation(eveningBody),
        );
        try {
          await _plugin.zonedSchedule(
            _eveningId,
            'أذكار المساء',
            '$eveningBody — حان وقت أذكار المساء',
            eveningDate,
            const NotificationDetails(android: eveningDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'route:/evening',
          );
        } catch (_) {}
      }

      if (wirdEnabled) {
        final WirdCountdownState wirdState =
            await ensureWirdCountdownInitialized();
        final tz.TZDateTime wirdDate =
            _nextInstanceOfTime(wirdHour, wirdMinute);
        const AndroidNotificationDetails wirdDetails =
            AndroidNotificationDetails(
          _wirdChannelId,
          'الورد اليومي والعد التنازلي',
          channelDescription: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
          importance: Importance.high,
          priority: Priority.high,
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction('open_wird', 'فتح الورد'),
            AndroidNotificationAction('later_wird', 'لاحقاً'),
          ],
        );
        try {
          await _plugin.zonedSchedule(
            _wirdScheduledId,
            '${wirdState.title} • متبقي ${wirdState.remainingCount}',
            wirdState.text,
            wirdDate,
            const NotificationDetails(android: wirdDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'route:/wird',
          );
        } catch (_) {}
      }

      if (periodicEnabled) {
        final List<String> pool = await _loadMyAdhkarPool();
        final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
        const AndroidNotificationDetails periodicDetails =
            AndroidNotificationDetails(
          _periodicChannelId,
          'الإشعارات العادية والدورية',
          channelDescription: 'إشعارات تختفي عند النقر وتذكير دوري من أذكاري',
          importance: Importance.high,
          priority: Priority.high,
          autoCancel: true,
        );
        for (int i = 1; i <= 12; i++) {
          final tz.TZDateTime triggerTime =
              now.add(Duration(minutes: intervalMinutes * i));
          final String dhikrText = pool[(i - 1) % pool.length];
          try {
            await _plugin.zonedSchedule(
              _periodicBaseId + i,
              'أذكاري • كل $intervalMinutes دقائق',
              dhikrText,
              triggerTime,
              const NotificationDetails(android: periodicDetails),
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              payload: 'dismiss_route:/my_adhkar',
            );
          } catch (_) {}
        }
      }
    } finally {
      _isRescheduling = false;
    }
  }
}

class StyledDhikrOverlayBanner extends StatelessWidget {
  final ActiveDhikrAlert alert;
  final AzkariSettingsConfig config;
  final VoidCallback onOpenTarget;
  final VoidCallback? onLater;
  final VoidCallback? onTapDecrementWird;
  final VoidCallback onDismiss;

  const StyledDhikrOverlayBanner({
    super.key,
    required this.alert,
    required this.config,
    required this.onOpenTarget,
    this.onLater,
    this.onTapDecrementWird,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final palette = NotificationPalette.fromConfig(config);
    final double scale = config.appFontScale;
    final double cardScale = config.cardScaleFactor;

    final AlignmentGeometry alignment = config.useCustomAlignment
        ? Alignment(config.customAlignmentX, config.customAlignmentY)
        : switch ((config.anchorPosition, config.sideAlignment)) {
            (OverlayAnchorPosition.top, OverlaySideAlignment.right) =>
              Alignment.topRight,
            (OverlayAnchorPosition.top, OverlaySideAlignment.left) =>
              Alignment.topLeft,
            (OverlayAnchorPosition.top, OverlaySideAlignment.center) =>
              Alignment.topCenter,
            (OverlayAnchorPosition.center, OverlaySideAlignment.right) =>
              Alignment.centerRight,
            (OverlayAnchorPosition.center, OverlaySideAlignment.left) =>
              Alignment.centerLeft,
            (OverlayAnchorPosition.center, OverlaySideAlignment.center) =>
              Alignment.center,
            (OverlayAnchorPosition.bottom, OverlaySideAlignment.right) =>
              Alignment.bottomRight,
            (OverlayAnchorPosition.bottom, OverlaySideAlignment.left) =>
              Alignment.bottomLeft,
            (OverlayAnchorPosition.bottom, OverlaySideAlignment.center) =>
              Alignment.bottomCenter,
          };

    final double baseWidth = switch (config.cardSize) {
      OverlayCardSize.compact => 310,
      OverlayCardSize.standard => 370,
      OverlayCardSize.large => 430,
    };
    final double maxWidth = baseWidth * cardScale;

    final double basePadding = switch (config.cardSize) {
      OverlayCardSize.compact => 12,
      OverlayCardSize.standard => 16,
      OverlayCardSize.large => 20,
    };
    final double paddingVal = basePadding * cardScale;

    void handleMainTap() {
      if (alert.dismissOnTap) {
        onDismiss();
      }
      onOpenTarget();
    }

    return SafeArea(
      child: Align(
        alignment: alignment,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              padding: EdgeInsets.all(paddingVal),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [palette.surfaceStart, palette.surfaceEnd],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(22 * cardScale),
                border: Border.all(color: palette.borderColor, width: 1.8),
                boxShadow: [
                  BoxShadow(
                    color: palette.primaryColor.withOpacity(0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (config.showOrnaments)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            palette.ornamentGlyph,
                            style: TextStyle(
                              fontFamily: config.fontFamily,
                              color: palette.secondaryColor,
                              fontSize: 13 * scale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: palette.badgeBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              alert.categoryTitle,
                              style: TextStyle(
                                fontFamily: config.fontFamily,
                                color: palette.badgeText,
                                fontSize: 11.5 * scale,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: onDismiss,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: palette.mutedTextColor,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: handleMainTap,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.title,
                            style: TextStyle(
                              fontFamily: config.fontFamily,
                              color: palette.primaryColor,
                              fontSize: (config.cardSize == OverlayCardSize.large
                                      ? 17
                                      : 15) *
                                  scale,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            alert.body,
                            maxLines: config.cardSize == OverlayCardSize.compact
                                ? 2
                                : 4,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: config.fontFamily,
                              color: palette.textColor,
                              fontSize: (config.cardSize == OverlayCardSize.large
                                      ? 15
                                      : 13.5) *
                                  scale,
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (alert.remainingWird != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'العد التنازلي المتبقي: ${alert.remainingWird} / ${alert.targetWird ?? alert.remainingWird}',
                              style: TextStyle(
                                fontFamily: config.fontFamily,
                                color: palette.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13 * scale,
                              ),
                            ),
                          ),
                          if (onTapDecrementWird != null)
                            ElevatedButton.icon(
                              onPressed: onTapDecrementWird,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: palette.primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.touch_app_rounded, size: 16),
                              label: Text(
                                'تسبيحة (-1)',
                                style: TextStyle(
                                  fontFamily: config.fontFamily,
                                  fontSize: 12 * scale,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (alert.allowLater && onLater != null)
                          TextButton(
                            onPressed: onLater,
                            child: Text(
                              'لاحقاً',
                              style: TextStyle(
                                fontFamily: config.fontFamily,
                                color: palette.secondaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13 * scale,
                              ),
                            ),
                          ),
                        const SizedBox(width: 6),
                        FilledButton(
                          onPressed: handleMainTap,
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.secondaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            'فتح الصفحة',
                            style: TextStyle(
                              fontFamily: config.fontFamily,
                              fontSize: 12.5 * scale,
                            ),
                          ),
                        ),
                      ],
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
