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
  final String colorName;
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
  final String alertFontFamily;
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
  final int wirdTargetCount;
  final int intervalMinutes;

  const AzkariSettingsConfig({
    this.stylePreset = NotificationStylePreset.masculineRoyal,
    this.anchorPosition = OverlayAnchorPosition.center,
    this.sideAlignment = OverlaySideAlignment.center,
    this.cardSize = OverlayCardSize.standard,
    this.cardScaleFactor = 0.85,
    this.colorName = 'ذهبي',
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
    this.customAlignmentY = 0.0,
    this.useCustomAlignment = false,
    this.fontFamily = 'Cairo',
    this.alertFontFamily = 'Amiri',
    this.appFontScale = 1.0,
    this.compassAutoCalibrate = true,
    this.prayerTimesReminderEnabled = true,
    this.prayerReminderMinutesBefore = 0,
    this.tasbihHapticEnabled = true,
    this.tasbihDefaultTarget = 50,
    this.generalNotifications = true,
    this.morningNotifications = true,
    this.eveningNotifications = true,
    this.wirdNotifications = true,
    this.periodicNotifications = true,
    this.backgroundWorkEnabled = true,
    this.morningHour = 6,
    this.morningMinute = 0,
    this.eveningHour = 17,
    this.eveningMinute = 0,
    this.wirdHour = 20,
    this.wirdMinute = 0,
    this.wirdTargetCount = 50,
    this.intervalMinutes = 15,
  });

  double get effectiveScale {
    final normalized =
        cardScaleFactor > 2.0 ? cardScaleFactor / 100.0 : cardScaleFactor;
    return normalized.clamp(0.55, 1.0);
  }

  AzkariSettingsConfig copyWith({
    NotificationStylePreset? stylePreset,
    OverlayAnchorPosition? anchorPosition,
    OverlaySideAlignment? sideAlignment,
    OverlayCardSize? cardSize,
    double? cardScaleFactor,
    String? colorName,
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
    String? alertFontFamily,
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
    int? wirdTargetCount,
    int? intervalMinutes,
  }) {
    return AzkariSettingsConfig(
      stylePreset: stylePreset ?? this.stylePreset,
      anchorPosition: anchorPosition ?? this.anchorPosition,
      sideAlignment: sideAlignment ?? this.sideAlignment,
      cardSize: cardSize ?? this.cardSize,
      cardScaleFactor:
          (cardScaleFactor ?? this.cardScaleFactor).clamp(0.55, 1.0),
      colorName: colorName ?? this.colorName,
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
      alertFontFamily: alertFontFamily ?? this.alertFontFamily,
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
      wirdTargetCount: wirdTargetCount ?? this.wirdTargetCount,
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
    if (config.colorName == 'زمردي') {
      return const NotificationPalette(
        primaryColor: Color(0xFF059669),
        secondaryColor: Color(0xFF10B981),
        surfaceStart: Color(0xFFF3FDF9),
        surfaceEnd: Color(0xFFE6FBF2),
        borderColor: Color(0xFF34D399),
        textColor: Color(0xFF0F2922),
        mutedTextColor: Color(0xFF365E53),
        badgeBg: Color(0xFFD1FAE5),
        badgeText: Color(0xFF065F46),
        ornamentGlyph: '❖ ✦ ❖',
        styleLabel: 'زمردي أنيق',
      );
    }
    if (config.colorName == 'فيروزي') {
      return const NotificationPalette(
        primaryColor: Color(0xFF0D9488),
        secondaryColor: Color(0xFF14B8A6),
        surfaceStart: Color(0xFFF2FCFB),
        surfaceEnd: Color(0xFFE5F7F5),
        borderColor: Color(0xFF2DD4BF),
        textColor: Color(0xFF0E2A28),
        mutedTextColor: Color(0xFF355E5A),
        badgeBg: Color(0xFFCCFBF1),
        badgeText: Color(0xFF115E59),
        ornamentGlyph: '◈ ✦ ◈',
        styleLabel: 'فيروزي مشرق',
      );
    }
    if (config.colorName == 'كحلي') {
      return const NotificationPalette(
        primaryColor: Color(0xFF1D4ED8),
        secondaryColor: Color(0xFF3B82F6),
        surfaceStart: Color(0xFFF4F7FE),
        surfaceEnd: Color(0xFFE8EFFD),
        borderColor: Color(0xFF60A5FA),
        textColor: Color(0xFF101D3A),
        mutedTextColor: Color(0xFF394C75),
        badgeBg: Color(0xFFDBEAFE),
        badgeText: Color(0xFF1E40AF),
        ornamentGlyph: '✦ ❖ ✦',
        styleLabel: 'كحلي ملكي',
      );
    }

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
          styleLabel: 'وردي ولافندر',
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
          styleLabel: 'روز جولد وكريمي',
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
          styleLabel: 'أبيض وفيروزي',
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
          styleLabel: 'تصميم مخصص',
        );
      case NotificationStylePreset.masculineRoyal:
        return const NotificationPalette(
          primaryColor: Color(0xFFB47B08),
          secondaryColor: Color(0xFFF5B014),
          surfaceStart: Color(0xFFFFFDF7),
          surfaceEnd: Color(0xFFFEF6E0),
          borderColor: Color(0xFFE7B844),
          textColor: Color(0xFF231A08),
          mutedTextColor: Color(0xFF6B5420),
          badgeBg: Color(0xFFFEF0C7),
          badgeText: Color(0xFF926104),
          ornamentGlyph: '❖ ✦ ❖',
          styleLabel: 'ذهبي مضيء',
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

class ExternalAudioSession {
  final String id;
  final String title;
  final String assetOrUrl;
  final bool isPlaying;

  const ExternalAudioSession({
    required this.id,
    required this.title,
    required this.assetOrUrl,
    this.isPlaying = false,
  });

  ExternalAudioSession copyWith({
    String? id,
    String? title,
    String? assetOrUrl,
    bool? isPlaying,
  }) {
    return ExternalAudioSession(
      id: id ?? this.id,
      title: title ?? this.title,
      assetOrUrl: assetOrUrl ?? this.assetOrUrl,
      isPlaying: isPlaying ?? this.isPlaying,
    );
  }
}

typedef AudioTrackSession = ExternalAudioSession;

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const MethodChannel _overlayChannel =
      MethodChannel('muslim_adhkar/overlay_channel');
  static const MethodChannel _adhanChannel =
      MethodChannel('muslim_adhkar/adhan_channel');
  static final AudioPlayer _audioPlayer = AudioPlayer();

  static bool _initialized = false;
  static bool _isRescheduling = false;

  static ExternalAudioSession? _currentAudioSession;
  static ExternalAudioSession? get currentAudioSession => _currentAudioSession;

  static final StreamController<ExternalAudioSession?>
      _audioSessionController =
      StreamController<ExternalAudioSession?>.broadcast();
  static Stream<ExternalAudioSession?> get audioSessionStream =>
      _audioSessionController.stream;

  static Future<void> playAudioTrack({
    String id = 'dhikr_audio',
    String title = 'تلاوة وذكر',
    String assetPath = '',
    String url = '',
  }) async {
    try {
      await _audioPlayer.stop();
      final String resolvedSource = url.trim().isNotEmpty ? url.trim() : assetPath.trim();
      if (resolvedSource.isNotEmpty) {
        if (resolvedSource.startsWith('http://') ||
            resolvedSource.startsWith('https://')) {
          await _audioPlayer.play(UrlSource(resolvedSource));
        } else {
          final cleanPath =
              resolvedSource.replaceFirst(RegExp(r'^assets/'), '');
          await _audioPlayer.play(AssetSource(cleanPath));
        }
      }
      _currentAudioSession = ExternalAudioSession(
        id: id,
        title: title,
        assetOrUrl: resolvedSource,
        isPlaying: true,
      );
      _audioSessionController.add(_currentAudioSession);
    } catch (_) {}
  }

  static Future<void> pauseOrResumeAudioTrack() async {
    try {
      if (_currentAudioSession?.isPlaying == true) {
        await _audioPlayer.pause();
        _currentAudioSession = _currentAudioSession!.copyWith(isPlaying: false);
        _audioSessionController.add(_currentAudioSession);
      } else if (_currentAudioSession != null) {
        await _audioPlayer.resume();
        _currentAudioSession = _currentAudioSession!.copyWith(isPlaying: true);
        _audioSessionController.add(_currentAudioSession);
      }
    } catch (_) {}
  }

  static Future<void> stopAudioTrack() async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    _currentAudioSession = null;
    _audioSessionController.add(null);
  }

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
  static const String _colorNameKey = 'overlayColorName';
  static const String _iconShapeKey = 'overlayIconShapeName';
  static const String _showOrnamentsKey = 'overlayShowOrnaments';
  static const String _showAboveAppsKey = 'overlayShowAboveApps';
  static const String _soundEnabledKey = 'notifSoundEnabled';
  static const String _vibrationEnabledKey = 'notifVibrationEnabled';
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
  static const String _alertFontFamilyKey = 'alertFontFamily';
  static const String _appFontScaleKey = 'appFontScale';
  static const String _compassCalibrateKey = 'compassAutoCalibrate';
  static const String _prayerReminderKey = 'prayerTimesReminderEnabled';
  static const String _prayerBeforeMinKey = 'prayerReminderMinutesBefore';
  static const String _tasbihHapticKey = 'tasbihHapticEnabled';
  static const String _tasbihTargetKey = 'tasbihDefaultTarget';
  static const String _customAdhkarKey = 'modular_custom_adhkar_v2';
  static const String _customWirdKey = 'modular_custom_wird_v2';
  static const String _prayersStorageKey =
      'azkari_notification_service_prayers_v1';
  static const String _notifTabStateKey = 'azkari_notif_tab_state_v1';
  static const String _settingsTabStateKey = 'azkari_settings_tab_state_v1';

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

  static Future<void> hideOverlayCard() async {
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
    } on PlatformException catch (e) {
      debugPrint('Overlay permission error: ${e.code} - ${e.message}');
    } on MissingPluginException catch (e) {
      debugPrint('Overlay channel is not implemented: $e');
    } catch (e) {
      debugPrint('Unexpected overlay permission error: $e');
    }
  }

  static Future<void> pushNativeOverlay(
    ActiveDhikrAlert alert,
    AzkariSettingsConfig config,
  ) async {
    final String placement = config.anchorPosition == OverlayAnchorPosition.top
        ? 'أعلى الشاشة'
        : config.anchorPosition == OverlayAnchorPosition.bottom
            ? 'أسفل الشاشة'
            : 'وسط الشاشة';

    try {
      await _overlayChannel.invokeMethod<void>('showPrimaryNotification', {
        'title': alert.title,
        'body': alert.body,
        'shapeIndex': config.stylePreset.index.clamp(0, 4),
        'placement': placement,
        'colorName': config.colorName,
        'iconShapeName': config.iconShapeName,
        'fontFamily': config.alertFontFamily,
        'sizeScale': config.effectiveScale,
        'decoration': config.showOrnaments,
        'dismissOnTap': alert.dismissOnTap,
        'allowLater': alert.allowLater,
        'remainingWird': alert.remainingWird,
        'targetWird': alert.targetWird,
        'soundEnabled': config.soundEnabled,
        'vibrationEnabled': config.vibrationEnabled,
      });
    } catch (_) {}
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
            'إشعار دائم لأذكاري',
            description: 'إشعار دائم لفتح تطبيق أذكاري والوصول السريع للأذكار',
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
    final int? notifId = int.tryParse(response.id.toString());

    if (response.actionId == 'later_wird' || payload == 'later_wird') {
      snoozeWirdReminder(minutes: 60);
      return;
    }

    if (payload == 'wird_tap') {
      decrementWirdOnTap(openAlertCard: false, updateActiveAlert: true);
      return;
    }

    if (payload.startsWith('dismiss_route:')) {
      if (notifId != null) {
        _plugin.cancel(notifId);
      }
      hideOverlayCard();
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
    hideOverlayCard();
    _alertStreamController.add(null);
    for (final listener in List.of(_alertListeners)) {
      listener(null);
    }
  }

  static Future<void> triggerStyledAlert(ActiveDhikrAlert alert) async {
    final cfg = await getSettingsConfig();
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
    await pushNativeOverlay(alert, cfg);
  }

  static Future<AzkariSettingsConfig> getSettingsConfig() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String presetStr = prefs.getString(_stylePresetKey) ??
        NotificationStylePreset.masculineRoyal.name;
    final String anchorStr =
        prefs.getString(_anchorPosKey) ?? OverlayAnchorPosition.center.name;
    final String sideStr =
        prefs.getString(_sideAlignKey) ?? OverlaySideAlignment.center.name;
    final String sizeStr =
        prefs.getString(_cardSizeKey) ?? OverlayCardSize.standard.name;

    var cfg = AzkariSettingsConfig(
      stylePreset: NotificationStylePreset.values.firstWhere(
        (e) => e.name == presetStr,
        orElse: () => NotificationStylePreset.masculineRoyal,
      ),
      anchorPosition: OverlayAnchorPosition.values.firstWhere(
        (e) => e.name == anchorStr,
        orElse: () => OverlayAnchorPosition.center,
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
          (prefs.getDouble(_cardScaleKey) ?? 0.85).clamp(0.55, 1.0),
      colorName: prefs.getString(_colorNameKey) ?? 'ذهبي',
      iconShapeName: prefs.getString(_iconShapeKey) ?? 'هلال',
      showOrnaments: prefs.getBool(_showOrnamentsKey) ?? true,
      showAboveApps: prefs.getBool(_showAboveAppsKey) ?? true,
      soundEnabled: prefs.getBool(_soundEnabledKey) ?? true,
      vibrationEnabled: prefs.getBool(_vibrationEnabledKey) ?? true,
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
          (prefs.getDouble(_customAlignYKey) ?? 0.0).clamp(-1.0, 1.0),
      useCustomAlignment: prefs.getBool(_useCustomAlignKey) ?? false,
      fontFamily: prefs.getString(_fontFamilyKey) ?? 'Cairo',
      alertFontFamily: prefs.getString(_alertFontFamilyKey) ?? 'Amiri',
      appFontScale: (prefs.getDouble(_appFontScaleKey) ?? 1.0).clamp(0.85, 1.45),
      compassAutoCalibrate: prefs.getBool(_compassCalibrateKey) ?? true,
      prayerTimesReminderEnabled: prefs.getBool(_prayerReminderKey) ?? true,
      prayerReminderMinutesBefore:
          (prefs.getInt(_prayerBeforeMinKey) ?? 0).clamp(0, 60),
      tasbihHapticEnabled: prefs.getBool(_tasbihHapticKey) ?? true,
      tasbihDefaultTarget:
          (prefs.getInt(_tasbihTargetKey) ?? 50).clamp(1, 10000),
      generalNotifications: prefs.getBool('generalNotifications') ?? true,
      morningNotifications: prefs.getBool('morningNotifications') ?? true,
      eveningNotifications: prefs.getBool('eveningNotifications') ?? true,
      wirdNotifications: prefs.getBool(_wirdEnabledKey) ?? true,
      periodicNotifications: prefs.getBool('periodicNotifications') ?? true,
      backgroundWorkEnabled: prefs.getBool('backgroundWorkEnabled') ?? true,
      morningHour: prefs.getInt('morningHour') ?? 6,
      morningMinute: prefs.getInt('morningMinute') ?? 0,
      eveningHour: prefs.getInt('eveningHour') ?? 17,
      eveningMinute: prefs.getInt('eveningMinute') ?? 0,
      wirdHour: prefs.getInt(_wirdHourKey) ?? 20,
      wirdMinute: prefs.getInt(_wirdMinuteKey) ?? 0,
      wirdTargetCount: (prefs.getInt('wirdTargetCount') ?? 50).clamp(1, 10000),
      intervalMinutes: (prefs.getInt('intervalMinutes') ?? 15).clamp(1, 240),
    );

    final rawSettingsTab = prefs.getString(_settingsTabStateKey);
    if (rawSettingsTab != null && rawSettingsTab.isNotEmpty) {
      try {
        final sMap = jsonDecode(rawSettingsTab);
        if (sMap is Map<String, dynamic>) {
          cfg = cfg.copyWith(
            fontFamily: (sMap['fontFamily'] as String?) ?? cfg.fontFamily,
            appFontScale:
                ((sMap['appFontScale'] as num?) ?? cfg.appFontScale).toDouble(),
            showOrnaments:
                (sMap['showOrnamentation'] as bool?) ?? cfg.showOrnaments,
            soundEnabled:
                (sMap['notifSoundEnabled'] as bool?) ?? cfg.soundEnabled,
            vibrationEnabled: (sMap['notifVibrationEnabled'] as bool?) ??
                cfg.vibrationEnabled,
            prayerTimesReminderEnabled:
                (sMap['adhanNotificationEnabled'] as bool?) ??
                    cfg.prayerTimesReminderEnabled,
            morningHour: (sMap['morningHour'] as int?) ?? cfg.morningHour,
            morningMinute: (sMap['morningMinute'] as int?) ?? cfg.morningMinute,
            eveningHour: (sMap['eveningHour'] as int?) ?? cfg.eveningHour,
            eveningMinute: (sMap['eveningMinute'] as int?) ?? cfg.eveningMinute,
            wirdHour: (sMap['wirdHour'] as int?) ?? cfg.wirdHour,
            wirdMinute: (sMap['wirdMinute'] as int?) ?? cfg.wirdMinute,
            intervalMinutes:
                (sMap['repeatIntervalMinutes'] as int?) ?? cfg.intervalMinutes,
          );
        }
      } catch (_) {}
    }

    final rawNotifTab = prefs.getString(_notifTabStateKey);
    if (rawNotifTab != null && rawNotifTab.isNotEmpty) {
      try {
        final nMap = jsonDecode(rawNotifTab);
        if (nMap is Map<String, dynamic>) {
          final placementStr = (nMap['placement'] as String?) ?? '';
          final resolvedAnchor = placementStr == 'أعلى الشاشة'
              ? OverlayAnchorPosition.top
              : placementStr == 'أسفل الشاشة'
                  ? OverlayAnchorPosition.bottom
                  : placementStr == 'وسط الشاشة'
                      ? OverlayAnchorPosition.center
                      : cfg.anchorPosition;

          final shapeIdx = ((nMap['shapeIndex'] as int?) ?? cfg.stylePreset.index)
              .clamp(0, 4);

          cfg = cfg.copyWith(
            stylePreset: NotificationStylePreset.values[shapeIdx],
            anchorPosition: resolvedAnchor,
            colorName: (nMap['colorName'] as String?) ?? cfg.colorName,
            iconShapeName:
                (nMap['iconShapeName'] as String?) ?? cfg.iconShapeName,
            alertFontFamily:
                (nMap['alertFontFamily'] as String?) ?? cfg.alertFontFamily,
            cardScaleFactor:
                (((nMap['notifSizeScale'] as num?) ?? cfg.cardScaleFactor)
                        .toDouble())
                    .clamp(0.55, 1.0),
            showOrnaments:
                (nMap['notifDecoration'] as bool?) ?? cfg.showOrnaments,
            wirdNotifications:
                (nMap['wirdAlertEnabled'] as bool?) ?? cfg.wirdNotifications,
            wirdHour: (nMap['wirdStartHour'] as int?) ?? cfg.wirdHour,
            wirdMinute: (nMap['wirdStartMinute'] as int?) ?? cfg.wirdMinute,
            intervalMinutes:
                (nMap['intervalMinutes'] as int?) ?? cfg.intervalMinutes,
          );
        }
      } catch (_) {}
    }

    return cfg.copyWith(cardScaleFactor: cfg.effectiveScale);
  }

  static Future<AzkariSettingsConfig> getAppearanceConfig() =>
      getSettingsConfig();

  static Future<void> saveSettingsConfig(AzkariSettingsConfig config) async {
    final normalized = config.copyWith(cardScaleFactor: config.effectiveScale);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_stylePresetKey, normalized.stylePreset.name);
    await prefs.setString(_anchorPosKey, normalized.anchorPosition.name);
    await prefs.setString(_sideAlignKey, normalized.sideAlignment.name);
    await prefs.setString(_cardSizeKey, normalized.cardSize.name);
    await prefs.setDouble(_cardScaleKey, normalized.cardScaleFactor);
    await prefs.setString(_colorNameKey, normalized.colorName);
    await prefs.setString(_iconShapeKey, normalized.iconShapeName);
    await prefs.setBool(_showOrnamentsKey, normalized.showOrnaments);
    await prefs.setBool(_showAboveAppsKey, normalized.showAboveApps);
    await prefs.setBool(_soundEnabledKey, normalized.soundEnabled);
    await prefs.setBool(_vibrationEnabledKey, normalized.vibrationEnabled);
    await prefs.setInt(_customPrimaryKey, normalized.customPrimaryColor);
    await prefs.setInt(_customSecondaryKey, normalized.customSecondaryColor);
    await prefs.setInt(_customSurfStartKey, normalized.customSurfaceStartColor);
    await prefs.setInt(_customSurfEndKey, normalized.customSurfaceEndColor);
    await prefs.setInt(_customBorderKey, normalized.customBorderColor);
    await prefs.setInt(_customTextKey, normalized.customTextColor);
    await prefs.setDouble(_customAlignXKey, normalized.customAlignmentX);
    await prefs.setDouble(_customAlignYKey, normalized.customAlignmentY);
    await prefs.setBool(_useCustomAlignKey, normalized.useCustomAlignment);
    await prefs.setString(_fontFamilyKey, normalized.fontFamily);
    await prefs.setString(_alertFontFamilyKey, normalized.alertFontFamily);
    await prefs.setDouble(_appFontScaleKey, normalized.appFontScale);
    await prefs.setBool(_compassCalibrateKey, normalized.compassAutoCalibrate);
    await prefs.setBool(
        _prayerReminderKey, normalized.prayerTimesReminderEnabled);
    await prefs.setInt(
        _prayerBeforeMinKey, normalized.prayerReminderMinutesBefore);
    await prefs.setBool(_tasbihHapticKey, normalized.tasbihHapticEnabled);
    await prefs.setInt(_tasbihTargetKey, normalized.tasbihDefaultTarget);

    await prefs.setBool('generalNotifications', normalized.generalNotifications);
    await prefs.setBool('morningNotifications', normalized.morningNotifications);
    await prefs.setBool('eveningNotifications', normalized.eveningNotifications);
    await prefs.setBool(_wirdEnabledKey, normalized.wirdNotifications);
    await prefs.setBool('periodicNotifications', normalized.periodicNotifications);
    await prefs.setBool('backgroundWorkEnabled', normalized.backgroundWorkEnabled);
    await prefs.setInt('morningHour', normalized.morningHour);
    await prefs.setInt('morningMinute', normalized.morningMinute);
    await prefs.setInt('eveningHour', normalized.eveningHour);
    await prefs.setInt('eveningMinute', normalized.eveningMinute);
    await prefs.setInt(_wirdHourKey, normalized.wirdHour);
    await prefs.setInt(_wirdMinuteKey, normalized.wirdMinute);
    await prefs.setInt('wirdTargetCount', normalized.wirdTargetCount);
    await prefs.setInt('intervalMinutes', normalized.intervalMinutes);

    _settingsStreamController.add(normalized);
    for (final listener in List.of(_settingsListeners)) {
      listener(normalized);
    }
    await rescheduleAll();
  }

  static Future<void> saveAppearanceConfig(AzkariSettingsConfig config) =>
      saveSettingsConfig(config);

  static Future<List<WirdItem>> _loadCombinedWirdList() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<WirdItem> list = <WirdItem>[];

    try {
      list.addAll(initialWirdItems);
    } catch (_) {}

    if (list.isEmpty) {
      list.add(
        const WirdItem(
          id: 'wird_default_50',
          title: 'وِرْدِي الْيَوْمِي',
          text:
              'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
          targetCount: 50,
          isCustom: false,
        ),
      );
    }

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
    final List<WirdItem> items = await _loadCombinedWirdList();
    final WirdItem selected = preferredItemId != null
        ? items.firstWhere(
            (w) => w.id == preferredItemId,
            orElse: () => items.first,
          )
        : items.first;

    final int configuredTarget =
        (prefs.getInt('wirdTargetCount') ?? selected.targetCount)
            .clamp(1, 10000);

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
      remainingCount: configuredTarget,
      targetCount: configuredTarget,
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
          : 'المتبقي: ${state.remainingCount} من ${state.targetCount}';

      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _wirdChannelId,
        'الورد اليومي والعد التنازلي',
        channelDescription: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
        importance: Importance.high,
        priority: Priority.high,
        onlyAlertOnce: true,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction('later_wird', 'لاحقاً (بعد ساعة)'),
        ],
      );

      try {
        await _plugin.show(
          _wirdCountdownNotifId,
          '${state.title} • متبقي ${state.remainingCount}',
          '${state.text}\n$statusLine',
          const NotificationDetails(android: details),
          payload: 'wird_tap',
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
          title: '${updated.title} • متبقي ${updated.remainingCount}',
          body: updated.text,
          remainingWird: updated.remainingCount,
          targetWird: updated.targetCount,
          allowLater: true,
          dismissOnTap: false,
        ),
      );
    } else if (updateActiveAlert && _currentAlert != null) {
      final refreshed = _currentAlert!.copyWith(
        title: '${updated.title} • متبقي ${updated.remainingCount}',
        remainingWird: updated.remainingCount,
        targetWird: updated.targetCount,
      );
      _currentAlert = refreshed;
      _alertStreamController.add(refreshed);
      for (final listener in List.of(_alertListeners)) {
        listener(refreshed);
      }
      final cfg = await getSettingsConfig();
      await pushNativeOverlay(refreshed, cfg);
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
        AndroidNotificationAction('later_wird', 'لاحقاً (بعد ساعة)'),
      ],
    );

    try {
      await _plugin.zonedSchedule(
        _wirdScheduledId,
        '${state.title} • متبقي ${state.remainingCount}',
        state.text,
        snoozeTime,
        const NotificationDetails(android: details),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'wird_tap',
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
          AndroidNotificationAction('later_wird', 'لاحقاً (بعد ساعة)'),
        ],
      );
      await _plugin.show(
        _wirdCountdownNotifId,
        '${state.title} • متبقي ${state.remainingCount}',
        '${state.text}\n(المتبقي: ${state.remainingCount})',
        const NotificationDetails(android: details),
        payload: 'wird_tap',
      );
    }
  }

  static Future<void> showMorningAdhkarAlertNow({
    bool showSystemNotif = true,
  }) async {
    if (!_initialized) await init();
    const String title = 'أذكار الصباح';
    final List<String> pool = await _loadMyAdhkarPool();
    final String body = pool.isNotEmpty
        ? pool.first
        : 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.';

    await triggerStyledAlert(
      ActiveDhikrAlert(
        id: 'morning_alert',
        routeTarget: '/morning',
        categoryTitle: 'أذكار الصباح',
        title: title,
        body: body,
        allowLater: false,
        dismissOnTap: true,
      ),
    );

    if (showSystemNotif) {
      final AndroidNotificationDetails details = AndroidNotificationDetails(
        _periodChannelId,
        'أذكار الصباح والمساء',
        channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
        importance: Importance.max,
        priority: Priority.max,
        autoCancel: true,
        styleInformation: BigTextStyleInformation(body),
      );
      await _plugin.show(
        _morningId,
        title,
        body,
        NotificationDetails(android: details),
        payload: 'dismiss_route:/morning',
      );
    }
  }

  static Future<void> showEveningAdhkarAlertNow({
    bool showSystemNotif = true,
  }) async {
    if (!_initialized) await init();
    const String title = 'أذكار المساء';
    final List<String> pool = await _loadMyAdhkarPool();
    final String body = pool.length > 1
        ? pool[1]
        : 'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.';

    await triggerStyledAlert(
      ActiveDhikrAlert(
        id: 'evening_alert',
        routeTarget: '/evening',
        categoryTitle: 'أذكار المساء',
        title: title,
        body: body,
        allowLater: false,
        dismissOnTap: true,
      ),
    );

    if (showSystemNotif) {
      final AndroidNotificationDetails details = AndroidNotificationDetails(
        _periodChannelId,
        'أذكار الصباح والمساء',
        channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
        importance: Importance.max,
        priority: Priority.max,
        autoCancel: true,
        styleInformation: BigTextStyleInformation(body),
      );
      await _plugin.show(
        _eveningId,
        title,
        body,
        NotificationDetails(android: details),
        payload: 'dismiss_route:/evening',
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
    final List<String> pool = <String>[];

    try {
      for (final item in myNotificationAdhkarList) {
        final t = item.text.trim();
        if (t.isNotEmpty && !pool.contains(t)) {
          pool.add(t);
        }
      }
    } catch (_) {}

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

    if (pool.isEmpty) {
      pool.addAll(const [
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ.',
        'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ.',
        'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
        'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ.',
        'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ.',
      ]);
    }

    return pool;
  }

  static Future<void> showImmediateTestNotification({
    String title = 'تذكير من أذكاري',
    String body = '',
    String routeTarget = '/my_adhkar',
  }) async {
    final List<String> pool = await _loadMyAdhkarPool();
    final String resolvedBody = body.trim().isNotEmpty
        ? body.trim()
        : pool[Random().nextInt(pool.length)];
    await showDismissibleRegularNotification(
      id: _testNotifId,
      title: title,
      body: resolvedBody,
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
      'إشعار دائم لأذكاري',
      channelDescription: 'إشعار دائم لفتح تطبيق أذكاري والوصول السريع للأذكار',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
    );

    await _plugin.show(
      _persistentLauncherId,
      'إشعار دائم • أذكاري',
      'اضغط لفتح أذكاري والوصول إلى الأذكار والورد والصلوات',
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
    int minutesBefore = 0,
  }) async {
    if (!_initialized) await init();
    for (int i = 0; i < 12; i++) {
      await _plugin.cancel(_prayerBaseId + i);
    }

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List> nativePrayers = >[];

    for (final entry in prayerTimes.entries) {
      nativePrayers.add({
        'name': entry.key,
        'hour': entry.value.hour,
        'minute': entry.value.minute,
      });
    }
    await prefs.setString(_prayersStorageKey, json.encode(nativePrayers));

    final AzkariSettingsConfig cfg = await getSettingsConfig();
    if (!cfg.generalNotifications || !cfg.prayerTimesReminderEnabled) {
      try {
        await _adhanChannel.invokeMethod<void>('cancelPrayerTimes');
      } catch (_) {}
      return;
    }

    int idx = 0;
    for (final entry in prayerTimes.entries) {
      final String prayerName = entry.key;
      final TimeOfDay tod = entry.value;
      final tz.TZDateTime atTime = _nextInstanceOfTime(tod.hour, tod.minute);

      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _prayerChannelId,
        'تذكير أوقات الصلوات',
        channelDescription: 'تنبيهات أوقات الصلوات الخمس والأذان',
        importance: Importance.max,
        priority: Priority.max,
        autoCancel: true,
        playSound: true,
      );

      try {
        await _plugin.zonedSchedule(
          _prayerBaseId + (idx++),
          'الأذان • صلاة $prayerName',
          'حان الآن موعد أذان $prayerName — اضغط لفتح التطبيق',
          atTime,
          const NotificationDetails(android: details),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'dismiss_route:/qibla',
        );
      } catch (_) {}
    }

    if (nativePrayers.length == 5) {
      try {
        await _adhanChannel.invokeMethod<void>('schedulePrayerTimes', {
          'prayers': nativePrayers,
          'soundEnabled': cfg.soundEnabled,
        });
      } catch (_) {}
    }
  }

  static Future<void> rescheduleAll() async {
    if (_isRescheduling) return;
    _isRescheduling = true;
    try {
      final AzkariSettingsConfig cfg = await getSettingsConfig();
      await _syncPersistentLauncherNotification(
        generalEnabled: cfg.generalNotifications,
        backgroundEnabled: cfg.backgroundWorkEnabled,
      );

      await _plugin.cancel(_morningId);
      await _plugin.cancel(_eveningId);
      await _plugin.cancel(_wirdScheduledId);
      for (int i = 0; i < 16; i++) {
        await _plugin.cancel(_periodicBaseId + i);
      }

      if (!cfg.generalNotifications) return;

      if (cfg.morningNotifications) {
        final tz.TZDateTime morningTime =
            _nextInstanceOfTime(cfg.morningHour, cfg.morningMinute);
        const AndroidNotificationDetails morningDetails =
            AndroidNotificationDetails(
          _periodChannelId,
          'أذكار الصباح والمساء',
          channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
          importance: Importance.max,
          priority: Priority.max,
          autoCancel: true,
        );
        try {
          await _plugin.zonedSchedule(
            _morningId,
            'أذكار الصباح',
            'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ',
            morningTime,
            const NotificationDetails(android: morningDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'dismiss_route:/morning',
          );
        } catch (_) {}
      }

      if (cfg.eveningNotifications) {
        final tz.TZDateTime eveningTime =
            _nextInstanceOfTime(cfg.eveningHour, cfg.eveningMinute);
        const AndroidNotificationDetails eveningDetails =
            AndroidNotificationDetails(
          _periodChannelId,
          'أذكار الصباح والمساء',
          channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
          importance: Importance.max,
          priority: Priority.max,
          autoCancel: true,
        );
        try {
          await _plugin.zonedSchedule(
            _eveningId,
            'أذكار المساء',
            'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ',
            eveningTime,
            const NotificationDetails(android: eveningDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'dismiss_route:/evening',
          );
        } catch (_) {}
      }

      if (cfg.wirdNotifications) {
        final WirdCountdownState wird = await ensureWirdCountdownInitialized();
        final tz.TZDateTime wirdTime =
            _nextInstanceOfTime(cfg.wirdHour, cfg.wirdMinute);
        const AndroidNotificationDetails wirdDetails =
            AndroidNotificationDetails(
          _wirdChannelId,
          'الورد اليومي والعد التنازلي',
          channelDescription: 'إشعارات الورد اليومي والعد التنازلي مع خيار لاحقاً',
          importance: Importance.high,
          priority: Priority.high,
          actions: <AndroidNotificationAction>[
            AndroidNotificationAction('later_wird', 'لاحقاً (بعد ساعة)'),
          ],
        );
        try {
          await _plugin.zonedSchedule(
            _wirdScheduledId,
            '${wird.title} • متبقي ${wird.remainingCount}',
            wird.text,
            wirdTime,
            const NotificationDetails(android: wirdDetails),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
            payload: 'wird_tap',
          );
        } catch (_) {}
      }

      if (cfg.periodicNotifications && cfg.backgroundWorkEnabled) {
        final List<String> pool = await _loadMyAdhkarPool();
        final int stepMins = cfg.intervalMinutes.clamp(1, 240);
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
          final tz.TZDateTime nextAt =
              tz.TZDateTime.now(tz.local).add(Duration(minutes: stepMins * i));
          final String dhikrText = pool[(i - 1) % pool.length];
          try {
            await _plugin.zonedSchedule(
              _periodicBaseId + i,
              'تذكير من أذكاري',
              dhikrText,
              nextAt,
              const NotificationDetails(android: periodicDetails),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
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
