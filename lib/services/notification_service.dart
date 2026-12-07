import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../data/adhkar/adhkar_bundle.dart';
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
  final String iconShapeName;
  final bool showOrnaments;
  final bool showAboveApps;
  final bool soundEnabled;
  final bool vibrationEnabled;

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

  // الحقول المربوطة من NotificationTab
  final int shapeIndex;
  final String placement;
  final String colorName;
  final String alertFontFamily;
  final int wirdDisplaySeconds;
  final String selectedWirdText;
  final List<String> customWirds;

  const AzkariSettingsConfig({
    this.stylePreset = NotificationStylePreset.masculineRoyal,
    this.anchorPosition = OverlayAnchorPosition.top,
    this.sideAlignment = OverlaySideAlignment.center,
    this.cardSize = OverlayCardSize.standard,
    this.cardScaleFactor = 1.0,
    this.iconShapeName = 'هلال',
    this.showOrnaments = true,
    this.showAboveApps = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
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
    this.morningHour = 6,
    this.morningMinute = 0,
    this.eveningHour = 16,
    this.eveningMinute = 30,
    this.wirdHour = 9,
    this.wirdMinute = 0,
    this.intervalMinutes = 15,
    this.shapeIndex = 0,
    this.placement = 'وسط الشاشة',
    this.colorName = 'ذهبي',
    this.alertFontFamily = 'Amiri',
    this.wirdDisplaySeconds = 12,
    this.selectedWirdText =
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    this.customWirds = const [],
  });

  double get effectiveScale {
    final normalized =
        cardScaleFactor > 2.0 ? cardScaleFactor / 100.0 : cardScaleFactor;
    return normalized.clamp(0.65, 1.5);
  }

  AzkariSettingsConfig copyWith({
    NotificationStylePreset? stylePreset,
    OverlayAnchorPosition? anchorPosition,
    OverlaySideAlignment? sideAlignment,
    OverlayCardSize? cardSize,
    double? cardScaleFactor,
    String? iconShapeName,
    bool? showOrnaments,
    bool? showAboveApps,
    bool? soundEnabled,
    bool? vibrationEnabled,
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
    int? shapeIndex,
    String? placement,
    String? colorName,
    String? alertFontFamily,
    int? wirdDisplaySeconds,
    String? selectedWirdText,
    List<String>? customWirds,
  }) {
    return AzkariSettingsConfig(
      stylePreset: stylePreset ?? this.stylePreset,
      anchorPosition: anchorPosition ?? this.anchorPosition,
      sideAlignment: sideAlignment ?? this.sideAlignment,
      cardSize: cardSize ?? this.cardSize,
      cardScaleFactor: cardScaleFactor ?? this.cardScaleFactor,
      iconShapeName: iconShapeName ?? this.iconShapeName,
      showOrnaments: showOrnaments ?? this.showOrnaments,
      showAboveApps: showAboveApps ?? this.showAboveApps,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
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
      shapeIndex: shapeIndex ?? this.shapeIndex,
      placement: placement ?? this.placement,
      colorName: colorName ?? this.colorName,
      alertFontFamily: alertFontFamily ?? this.alertFontFamily,
      wirdDisplaySeconds: wirdDisplaySeconds ?? this.wirdDisplaySeconds,
      selectedWirdText: selectedWirdText ?? this.selectedWirdText,
      customWirds: customWirds ?? this.customWirds,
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
    switch (config.colorName) {
      case 'زمردي':
        return const NotificationPalette(
          primaryColor: Color(0xFF059669),
          secondaryColor: Color(0xFF10B981),
          surfaceStart: Color(0xFFFFFFFF),
          surfaceEnd: Color(0xFFECFDF5),
          borderColor: Color(0xFF10B981),
          textColor: Color(0xFF062E22),
          mutedTextColor: Color(0xFF1F5C49),
          badgeBg: Color(0xFFD1FAE5),
          badgeText: Color(0xFF047857),
          ornamentGlyph: '❖ ✦ ❖',
          styleLabel: 'زمردي',
        );
      case 'فيروزي':
        return const NotificationPalette(
          primaryColor: Color(0xFF0F766E),
          secondaryColor: Color(0xFF14B8A6),
          surfaceStart: Color(0xFFFFFFFF),
          surfaceEnd: Color(0xFFF0FDFA),
          borderColor: Color(0xFF2DD4BF),
          textColor: Color(0xFF0F2926),
          mutedTextColor: Color(0xFF335C58),
          badgeBg: Color(0xFFCCFBF1),
          badgeText: Color(0xFF0F766E),
          ornamentGlyph: '◈ ✦ ◈',
          styleLabel: 'فيروزي',
        );
      case 'كحلي':
        return const NotificationPalette(
          primaryColor: Color(0xFF1E3A8A),
          secondaryColor: Color(0xFF3B82F6),
          surfaceStart: Color(0xFFFFFFFF),
          surfaceEnd: Color(0xFFEFF6FF),
          borderColor: Color(0xFF3B82F6),
          textColor: Color(0xFF0F172A),
          mutedTextColor: Color(0xFF334155),
          badgeBg: Color(0xFFDBEAFE),
          badgeText: Color(0xFF1D4ED8),
          ornamentGlyph: '✦ ❖ ✦',
          styleLabel: 'كحلي',
        );
      case 'ذهبي':
      default:
        return const NotificationPalette(
          primaryColor: Color(0xFFB45309),
          secondaryColor: Color(0xFFF5B014),
          surfaceStart: Color(0xFFFFFFFF),
          surfaceEnd: Color(0xFFFFFBEB),
          borderColor: Color(0xFFF5B014),
          textColor: Color(0xFF1E1B12),
          mutedTextColor: Color(0xFF5C4B24),
          badgeBg: Color(0xFFFEF3C7),
          badgeText: Color(0xFF92400E),
          ornamentGlyph: '❖ ✦ ❖',
          styleLabel: 'ذهبي',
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
        (int.tryParse((json['targetCount'] ?? 50).toString()) ?? 50)
            .clamp(1, 10000);
    final int rem =
        (int.tryParse((json['remainingCount'] ?? target).toString()) ?? target)
            .clamp(0, target);
    return WirdCountdownState(
      itemId: (json['itemId'] ?? 'w_default').toString(),
      title: (json['title'] ?? 'وِرْدِي الْيَوْمِي').toString(),
      text: (json['text'] ??
              'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ')
          .toString(),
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
    this.dismissOnTap = true,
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

class ExternalAudioSession {
  final String title;
  final String? assetPath;
  final String? url;
  final bool isPlaying;

  const ExternalAudioSession({
    required this.title,
    this.assetPath,
    this.url,
    required this.isPlaying,
  });
}

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _overlayChannel =
      MethodChannel('muslim_adhkar/overlay_channel');
  static const MethodChannel _adhanChannel =
      MethodChannel('muslim_adhkar/adhan_channel');

  static final AudioPlayer _externalAudioPlayer = AudioPlayer();
  static ExternalAudioSession? _currentAudioSession;
  static StreamSubscription<PlayerState>? _playerStateSub;

  static bool _initialized = false;
  static bool _isRescheduling = false;
  static Timer? _liveTicker;
  static DateTime? _lastPeriodicTick;
  static String? _lastMorningEveningKey;

  static const String _wirdChannelId = 'azkari_wird_channel_v3';
  static const String _prayerChannelId = 'azkari_prayer_channel_v3';
  static const String _mediaPlayerChannelId = 'azkari_media_player_channel_v1';

  static const int _wirdScheduledId = 150;
  static const int _wirdCountdownNotifId = 151;
  static const int _prayerBaseId = 500;
  static const int _mediaPlayerNotifId = 808;

  static const String _notifTabKey = 'azkari_notif_tab_state_v1';
  static const String _settingsTabKey = 'azkari_settings_tab_state_v1';
  static const String _wirdStateKey = 'wird_countdown_state_v2';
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
  static final StreamController<ExternalAudioSession?>
      _audioSessionController =
      StreamController<ExternalAudioSession?>.broadcast();

  static Stream<ActiveDhikrAlert?> get activeAlertStream =>
      _alertStreamController.stream;
  static Stream<String> get navigationStream => _navigationStreamController.stream;
  static Stream<WirdCountdownState> get wirdStateStream =>
      _wirdStreamController.stream;
  static Stream<AzkariSettingsConfig> get settingsStream =>
      _settingsStreamController.stream;
  static Stream<AzkariSettingsConfig> get appearanceStream =>
      _settingsStreamController.stream;
  static Stream<ExternalAudioSession?> get audioSessionStream =>
      _audioSessionController.stream;

  static ExternalAudioSession? get currentAudioSession => _currentAudioSession;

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

  static Future<void> hideBlackOverlayCompletely() async {
    for (final method in const [
      'hideFloatingDhikr',
      'hideOverlay',
      'stopOverlayService',
    ]) {
      try {
        await _overlayChannel.invokeMethod<void>(method);
      } catch (_) {}
    }
  }

  static Future<void> requestOverlayPermission() async {
    try {
      await _overlayChannel.invokeMethod<void>('requestOverlayPermission');
    } catch (_) {}
  }

  static Future<void> pushNativeFloatingOverlay(
    ActiveDhikrAlert alert,
    AzkariSettingsConfig config,
  ) async {
    if (!config.showAboveApps) return;
    final palette = NotificationPalette.fromConfig(config);
    try {
      await _overlayChannel.invokeMethod<void>('showFloatingDhikr', {
        'id': alert.id,
        'title': alert.title,
        'body': alert.body,
        'routeTarget': alert.routeTarget,
        'shapeIndex': config.shapeIndex,
        'placement': config.placement,
        'colorName': config.colorName,
        'iconShapeName': config.iconShapeName,
        'fontFamily': config.alertFontFamily,
        'scale': config.effectiveScale,
        'showOrnaments': config.showOrnaments,
        'allowLater': alert.allowLater,
        'remainingWird': alert.remainingWird,
        'targetWird': alert.targetWird,
        'primaryColor': palette.primaryColor.value,
        'surfaceColor': palette.surfaceStart.value,
        'borderColor': palette.borderColor.value,
        'textColor': palette.textColor.value,
      });
    } catch (_) {}
  }

  static Future<void> init({
    void Function(String routeName)? onNavigate,
  }) async {
    if (onNavigate != null) {
      onNavigateToRoute = onNavigate;
    }

    _bindExternalAudioPlayer();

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
            _wirdChannelId,
            'الورد اليومي والعد التنازلي',
            description: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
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
            _mediaPlayerChannelId,
            'مشغّل الصوت الخارجي',
            description: 'إشعار التحكم بالصوت وإيقافه خارج التطبيق',
            importance: Importance.low,
            playSound: false,
            showBadge: false,
          ),
        );
      }

      _initialized = true;
    }

    _startWatchLoop();
    await ensureWirdCountdownInitialized();
    await rescheduleAll();
  }

  static void _startWatchLoop() {
    _liveTicker?.cancel();
    _liveTicker = Timer.periodic(const Duration(seconds: 15), (_) async {
      final cfg = await getSettingsConfig();
      if (!cfg.generalNotifications) return;

      final now = DateTime.now();

      // 1. فحص وقت أذكار الصباح والمساء المحدد من SettingsTab
      if (cfg.morningNotifications &&
          now.hour == cfg.morningHour &&
          now.minute == cfg.morningMinute) {
        final key = 'm_${now.year}_${now.month}_${now.day}';
        if (_lastMorningEveningKey != key) {
          _lastMorningEveningKey = key;
          await showMorningAdhkarAlertNow(showSystemNotif: false);
        }
      } else if (cfg.eveningNotifications &&
          now.hour == cfg.eveningHour &&
          now.minute == cfg.eveningMinute) {
        final key = 'e_${now.year}_${now.month}_${now.day}';
        if (_lastMorningEveningKey != key) {
          _lastMorningEveningKey = key;
          await showEveningAdhkarAlertNow(showSystemNotif: false);
        }
      }

      // 2. فحص التكرار الدوري للإشعار الرئيسي من بيانات الأذكار
      if (cfg.periodicNotifications) {
        final stepMins = cfg.intervalMinutes.clamp(5, 240);
        if (_lastPeriodicTick == null) {
          _lastPeriodicTick = now;
        } else if (now.difference(_lastPeriodicTick!).inMinutes >= stepMins) {
          _lastPeriodicTick = now;
          await triggerPeriodicDhikrAlert();
        }
      }
    });
  }

  static void _bindExternalAudioPlayer() {
    _playerStateSub ??= _externalAudioPlayer.onPlayerStateChanged.listen(
      (PlayerState state) async {
        if (state == PlayerState.completed || state == PlayerState.stopped) {
          _currentAudioSession = null;
          if (!_audioSessionController.isClosed) {
            _audioSessionController.add(null);
          }
          await _cancelMediaPlayerNotification();
        } else if (state == PlayerState.playing && _currentAudioSession != null) {
          _currentAudioSession = ExternalAudioSession(
            title: _currentAudioSession!.title,
            assetPath: _currentAudioSession!.assetPath,
            url: _currentAudioSession!.url,
            isPlaying: true,
          );
          if (!_audioSessionController.isClosed) {
            _audioSessionController.add(_currentAudioSession);
          }
          await _showMediaPlayerNotification(
            title: _currentAudioSession!.title,
            isPlaying: true,
          );
        } else if (state == PlayerState.paused && _currentAudioSession != null) {
          _currentAudioSession = ExternalAudioSession(
            title: _currentAudioSession!.title,
            assetPath: _currentAudioSession!.assetPath,
            url: _currentAudioSession!.url,
            isPlaying: false,
          );
          if (!_audioSessionController.isClosed) {
            _audioSessionController.add(_currentAudioSession);
          }
          await _showMediaPlayerNotification(
            title: _currentAudioSession!.title,
            isPlaying: false,
          );
        }
      },
    );
  }

  static Future<void> playAudioTrack({
    required String title,
    String? assetPath,
    String? url,
  }) async {
    if (!_initialized) await init();

    try {
      await _externalAudioPlayer.stop();
      await _externalAudioPlayer.setReleaseMode(ReleaseMode.stop);
      await _externalAudioPlayer.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {
              AVAudioSessionOptions.defaultToSpeaker,
              AVAudioSessionOptions.mixWithOthers,
            },
          ),
        ),
      );

      _currentAudioSession = ExternalAudioSession(
        title: title,
        assetPath: assetPath,
        url: url,
        isPlaying: true,
      );
      if (!_audioSessionController.isClosed) {
        _audioSessionController.add(_currentAudioSession);
      }

      await _showMediaPlayerNotification(title: title, isPlaying: true);

      if (assetPath != null && assetPath.trim().isNotEmpty) {
        final normalizedAsset = assetPath.startsWith('assets/')
            ? assetPath.replaceFirst('assets/', '')
            : assetPath;
        await _externalAudioPlayer.play(AssetSource(normalizedAsset));
      } else if (url != null && url.trim().isNotEmpty) {
        await _externalAudioPlayer.play(UrlSource(url.trim()));
      }
    } catch (e) {
      debugPrint('External audio play error: $e');
      await stopAudioTrack();
    }
  }

  static Future<void> pauseOrResumeAudioTrack() async {
    final session = _currentAudioSession;
    if (session == null) return;

    try {
      if (session.isPlaying) {
        await _externalAudioPlayer.pause();
      } else {
        await _externalAudioPlayer.resume();
      }
    } catch (_) {}
  }

  static Future<void> stopAudioTrack() async {
    try {
      await _externalAudioPlayer.stop();
    } catch (_) {}
    _currentAudioSession = null;
    if (!_audioSessionController.isClosed) {
      _audioSessionController.add(null);
    }
    await _cancelMediaPlayerNotification();
  }

  static Future<void> _showMediaPlayerNotification({
    required String title,
    required bool isPlaying,
  }) async {
    if (!_initialized) return;

    final AndroidNotificationDetails details = AndroidNotificationDetails(
      _mediaPlayerChannelId,
      'مشغّل الصوت الخارجي',
      channelDescription: 'إشعار التحكم بالصوت وإيقافه خارج التطبيق',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          'toggle_audio',
          isPlaying ? 'إيقاف مؤقت' : 'استئناف',
        ),
        const AndroidNotificationAction(
          'stop_audio',
          'إيقاف',
        ),
      ],
    );

    try {
      await _plugin.show(
        _mediaPlayerNotifId,
        title,
        isPlaying ? 'جاري التشغيل في الخلفية' : 'متوقف مؤقتاً',
        NotificationDetails(android: details),
        payload: 'audio_player',
      );
    } catch (_) {}
  }

  static Future<void> _cancelMediaPlayerNotification() async {
    try {
      await _plugin.cancel(_mediaPlayerNotifId);
    } catch (_) {}
  }

  @pragma('vm:entry-point')
  static void _handleBackgroundNotificationResponse(
    NotificationResponse response,
  ) {
    if (response.actionId == 'stop_audio') {
      _externalAudioPlayer.stop();
      _plugin.cancel(_mediaPlayerNotifId);
    }
  }

  static void _handleNotificationResponse(NotificationResponse response) {
    final String actionId = response.actionId ?? '';
    final String payload = response.payload ?? '';

    if (actionId == 'stop_audio') {
      stopAudioTrack();
      return;
    }

    if (actionId == 'toggle_audio') {
      pauseOrResumeAudioTrack();
      return;
    }

    if (actionId == 'later_wird' || payload == 'later_wird') {
      snoozeWirdReminder(minutes: 60);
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

  // إخفاء الإشعار بمجرد النقر عليه
  static void dismissCurrentAlert() {
    _currentAlert = null;
    _alertStreamController.add(null);
    hideBlackOverlayCompletely();
    for (final listener in List.of(_alertListeners)) {
      listener(null);
    }
  }

  static Future<void> triggerStyledAlert(ActiveDhikrAlert alert) async {
    final cfg = await getSettingsConfig();
    if (!cfg.generalNotifications) return;

    if (cfg.vibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
    if (cfg.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    _currentAlert = alert;
    _alertStreamController.add(alert);
    for (final listener in List.of(_alertListeners)) {
      listener(alert);
    }
    await pushNativeFloatingOverlay(alert, cfg);
  }

  // قراءة الإعدادات المدمجة من NotificationTab و SettingsTab
  static Future<AzkariSettingsConfig> getSettingsConfig() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    int morningHour = 6;
    int morningMinute = 0;
    int eveningHour = 16;
    int eveningMinute = 30;
    int wirdHour = 9;
    int wirdMinute = 0;
    int intervalMinutes = 15;
    String fontFamily = 'Amiri';
    double appFontScale = 1.0;
    bool showOrnaments = true;
    bool soundEnabled = true;
    bool vibrationEnabled = true;
    bool prayerReminderEnabled = true;

    final String? settingsRaw = prefs.getString(_settingsTabKey);
    if (settingsRaw != null && settingsRaw.isNotEmpty) {
      try {
        final sMap = json.decode(settingsRaw);
        if (sMap is Map<String, dynamic>) {
          fontFamily = (sMap['fontFamily'] as String?) ?? fontFamily;
          appFontScale =
              ((sMap['appFontScale'] as num?) ?? appFontScale).toDouble();
          showOrnaments =
              (sMap['showOrnamentation'] as bool?) ?? showOrnaments;
          soundEnabled =
              (sMap['notifSoundEnabled'] as bool?) ?? soundEnabled;
          vibrationEnabled =
              (sMap['notifVibrationEnabled'] as bool?) ?? vibrationEnabled;
          prayerReminderEnabled =
              (sMap['adhanNotificationEnabled'] as bool?) ??
                  prayerReminderEnabled;
          morningHour = (sMap['morningHour'] as int?) ?? morningHour;
          morningMinute = (sMap['morningMinute'] as int?) ?? morningMinute;
          eveningHour = (sMap['eveningHour'] as int?) ?? eveningHour;
          eveningMinute = (sMap['eveningMinute'] as int?) ?? eveningMinute;
          wirdHour = (sMap['wirdHour'] as int?) ?? wirdHour;
          wirdMinute = (sMap['wirdMinute'] as int?) ?? wirdMinute;
          intervalMinutes =
              (sMap['repeatIntervalMinutes'] as int?) ?? intervalMinutes;
        }
      } catch (_) {}
    }

    int shapeIndex = 0;
    String placement = 'وسط الشاشة';
    String colorName = 'ذهبي';
    String iconShapeName = 'هلال';
    String alertFontFamily = 'Amiri';
    double notifSizeScale = 1.0;
    bool notifEnabled = true;
    bool wirdAlertEnabled = true;
    int wirdDisplaySeconds = 12;
    String selectedWirdText =
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
    List<String> customWirds = const [];

    final String? notifRaw = prefs.getString(_notifTabKey);
    if (notifRaw != null && notifRaw.isNotEmpty) {
      try {
        final nMap = json.decode(notifRaw);
        if (nMap is Map<String, dynamic>) {
          notifEnabled = (nMap['notifEnabled'] as bool?) ?? notifEnabled;
          intervalMinutes =
              (nMap['intervalMinutes'] as int?) ?? intervalMinutes;
          shapeIndex = ((nMap['shapeIndex'] as int?) ?? shapeIndex).clamp(0, 4);
          placement = (nMap['placement'] as String?) ?? placement;
          colorName = (nMap['colorName'] as String?) ?? colorName;
          iconShapeName = (nMap['iconShapeName'] as String?) ?? iconShapeName;
          alertFontFamily =
              (nMap['alertFontFamily'] as String?) ?? alertFontFamily;
          notifSizeScale =
              ((nMap['notifSizeScale'] as num?) ?? notifSizeScale).toDouble();
          showOrnaments = (nMap['notifDecoration'] as bool?) ?? showOrnaments;
          wirdAlertEnabled =
              (nMap['wirdAlertEnabled'] as bool?) ?? wirdAlertEnabled;
          wirdDisplaySeconds =
              (nMap['wirdDisplaySeconds'] as int?) ?? wirdDisplaySeconds;
          selectedWirdText =
              (nMap['selectedWirdText'] as String?) ?? selectedWirdText;
          if (nMap['customWirds'] is List) {
            customWirds = (nMap['customWirds'] as List)
                .map((e) => e.toString().trim())
                .where((e) => e.isNotEmpty)
                .toList();
          }
        }
      } catch (_) {}
    }

    OverlayAnchorPosition anchor = OverlayAnchorPosition.top;
    if (placement == 'وسط الشاشة') {
      anchor = OverlayAnchorPosition.center;
    } else if (placement == 'أسفل الشاشة') {
      anchor = OverlayAnchorPosition.bottom;
    }

    return AzkariSettingsConfig(
      anchorPosition: anchor,
      cardScaleFactor: notifSizeScale.clamp(0.65, 1.5),
      iconShapeName: iconShapeName,
      showOrnaments: showOrnaments,
      showAboveApps: true,
      soundEnabled: soundEnabled,
      vibrationEnabled: vibrationEnabled,
      fontFamily: fontFamily,
      appFontScale: appFontScale.clamp(0.85, 1.45),
      prayerTimesReminderEnabled: prayerReminderEnabled,
      generalNotifications: notifEnabled,
      morningNotifications: true,
      eveningNotifications: true,
      wirdNotifications: wirdAlertEnabled,
      periodicNotifications: notifEnabled,
      backgroundWorkEnabled: true,
      morningHour: morningHour,
      morningMinute: morningMinute,
      eveningHour: eveningHour,
      eveningMinute: eveningMinute,
      wirdHour: wirdHour,
      wirdMinute: wirdMinute,
      intervalMinutes: intervalMinutes.clamp(5, 240),
      shapeIndex: shapeIndex,
      placement: placement,
      colorName: colorName,
      alertFontFamily: alertFontFamily,
      wirdDisplaySeconds: wirdDisplaySeconds,
      selectedWirdText: selectedWirdText,
      customWirds: customWirds,
    );
  }

  static Future<AzkariSettingsConfig> getAppearanceConfig() =>
      getSettingsConfig();

  static Future<void> saveSettingsConfig(AzkariSettingsConfig config) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _notifTabKey,
      jsonEncode({
        'notifEnabled': config.generalNotifications,
        'intervalMinutes': config.intervalMinutes,
        'shapeIndex': config.shapeIndex,
        'placement': config.placement,
        'colorName': config.colorName,
        'iconShapeName': config.iconShapeName,
        'alertFontFamily': config.alertFontFamily,
        'notifSizeScale': config.cardScaleFactor,
        'notifDecoration': config.showOrnaments,
        'wirdAlertEnabled': config.wirdNotifications,
        'wirdDisplaySeconds': config.wirdDisplaySeconds,
        'selectedWirdText': config.selectedWirdText,
        'customWirds': config.customWirds,
      }),
    );
    await prefs.setString(
      _settingsTabKey,
      jsonEncode({
        'fontFamily': config.fontFamily,
        'appFontScale': config.appFontScale,
        'showOrnamentation': config.showOrnaments,
        'notifSoundEnabled': config.soundEnabled,
        'notifVibrationEnabled': config.vibrationEnabled,
        'adhanNotificationEnabled': config.prayerTimesReminderEnabled,
        'morningHour': config.morningHour,
        'morningMinute': config.morningMinute,
        'eveningHour': config.eveningHour,
        'eveningMinute': config.eveningMinute,
        'wirdHour': config.wirdHour,
        'wirdMinute': config.wirdMinute,
        'repeatIntervalMinutes': config.intervalMinutes,
      }),
    );

    _settingsStreamController.add(config);
    for (final listener in List.of(_settingsListeners)) {
      listener(config);
    }
    await rescheduleAll();
  }

  static Future<void> saveAppearanceConfig(AzkariSettingsConfig config) =>
      saveSettingsConfig(config);

  // ==================== الأذكار الرئيسية من بيانات الأذكار ====================
  static Future<List<String>> _loadAdhkarPoolFromData() async {
    final List<String> pool = [];
    try {
      final records = await AdhkarBundleRepository.loadAll();
      for (final r in records) {
        final txt = r.text.trim();
        if (txt.isNotEmpty && !pool.contains(txt)) {
          pool.add(txt);
        }
      }
    } catch (_) {}

    if (pool.isEmpty) {
      for (final entry in myNotificationAdhkarList) {
        final txt = entry.text.trim();
        if (txt.isNotEmpty && !pool.contains(txt)) {
          pool.add(txt);
        }
      }
    }
    return pool;
  }

  static Future<void> triggerPeriodicDhikrAlert() async {
    final cfg = await getSettingsConfig();
    if (!cfg.generalNotifications || !cfg.periodicNotifications) return;

    final pool = await _loadAdhkarPoolFromData();
    if (pool.isEmpty) return;

    final chosen = pool[Random().nextInt(pool.length)];
    await triggerStyledAlert(
      ActiveDhikrAlert(
        id: 'adhkar_main_${DateTime.now().millisecondsSinceEpoch}',
        routeTarget: '/adhkar',
        categoryTitle: 'أذكاري',
        title: 'ذكر من أذكاري',
        body: chosen,
        allowLater: false,
        dismissOnTap: true,
      ),
    );
  }

  // ==================== الورد من ملف داتا ورد والعد التنازلي + لاحقاً ====================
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
                      (int.tryParse((item['targetCount'] ?? 50).toString()) ??
                              50)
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
    final cfg = await getSettingsConfig();
    final List<WirdItem> items = await _loadCombinedWirdList();

    WirdItem selected = items.first;
    if (preferredItemId != null) {
      selected = items.firstWhere(
        (w) => w.id == preferredItemId,
        orElse: () => items.first,
      );
    } else if (cfg.selectedWirdText.trim().isNotEmpty) {
      selected = items.firstWhere(
        (w) => w.text.trim() == cfg.selectedWirdText.trim(),
        orElse: () => WirdItem(
          id: 'w_selected_custom',
          title: 'وِرْدِي الْيَوْمِي',
          text: cfg.selectedWirdText.trim(),
          targetCount: 50,
          isCustom: true,
        ),
      );
    }

    final String? rawState = prefs.getString(_wirdStateKey);
    if (rawState != null && rawState.isNotEmpty) {
      try {
        final decoded = json.decode(rawState);
        if (decoded is Map<String, dynamic>) {
          final state = WirdCountdownState.fromJson(decoded);
          if (preferredItemId == null && state.text.trim() == selected.text.trim()) {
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
    bool showCountdownNotif = false,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_wirdStateKey, json.encode(state.toJson()));
    _wirdStreamController.add(state);
    for (final listener in List.of(_wirdListeners)) {
      listener(state);
    }

    if (showCountdownNotif && _initialized) {
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _wirdChannelId,
        'الورد اليومي والعد التنازلي',
        channelDescription: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
        importance: Importance.high,
        priority: Priority.high,
        onlyAlertOnce: true,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction('open_wird', 'فتح الورد'),
          AndroidNotificationAction('later_wird', 'لاحقاً'),
        ],
      );

      try {
        await _plugin.show(
          _wirdCountdownNotifId,
          '${state.title} • المتبقي ${state.remainingCount}',
          state.text,
          const NotificationDetails(android: details),
          payload: 'route:/wird',
        );
      } catch (_) {}
    }
  }

  // مع كل نقرة يتناقص العدد (50 -> 49 -> 48...)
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

    await _persistAndPublishWirdState(updated, showCountdownNotif: false);

    if (openAlertCard) {
      await triggerStyledAlert(
        ActiveDhikrAlert(
          id: 'wird_tap_${DateTime.now().millisecondsSinceEpoch}',
          routeTarget: '/wird',
          categoryTitle: 'الورد',
          title: '${updated.title} • المتبقي ${updated.remainingCount}',
          body: updated.text,
          remainingWird: updated.remainingCount,
          targetWird: updated.targetCount,
          allowLater: true,
          dismissOnTap: false,
        ),
      );
    } else if (updateActiveAlert && _currentAlert != null) {
      final refreshed = _currentAlert!.copyWith(
        title: '${updated.title} • المتبقي ${updated.remainingCount}',
        remainingWird: updated.remainingCount,
        targetWird: updated.targetCount,
      );
      _currentAlert = refreshed;
      _alertStreamController.add(refreshed);
      for (final listener in List.of(_alertListeners)) {
        listener(refreshed);
      }
      final cfg = await getSettingsConfig();
      await pushNativeFloatingOverlay(refreshed, cfg);
    }

    return updated;
  }

  static Future<WirdCountdownState> resetWirdCountdown() async {
    final WirdCountdownState current = await ensureWirdCountdownInitialized();
    final WirdCountdownState resetState = current.copyWith(
      remainingCount: current.targetCount,
      updatedAt: DateTime.now(),
    );
    await _persistAndPublishWirdState(resetState, showCountdownNotif: false);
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
    await _persistAndPublishWirdState(state, showCountdownNotif: false);
    return state;
  }

  static Future<void> snoozeWirdReminder({int minutes = 60}) async {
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
        '${state.title} (لاحقاً) • المتبقي ${state.remainingCount}',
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

  static Future<void> showWirdAlertNow({bool showSystemNotif = false}) async {
    if (!_initialized) await init();
    final WirdCountdownState state = await ensureWirdCountdownInitialized();

    await triggerStyledAlert(
      ActiveDhikrAlert(
        id: 'wird_alert_${DateTime.now().millisecondsSinceEpoch}',
        routeTarget: '/wird',
        categoryTitle: 'الورد',
        title: '${state.title} • المتبقي ${state.remainingCount}',
        body: state.text,
        remainingWird: state.remainingCount,
        targetWird: state.targetCount,
        allowLater: true,
        dismissOnTap: false,
      ),
    );
  }

  // ===============
