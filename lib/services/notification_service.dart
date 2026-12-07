import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/adhkar/adhkar_bundle.dart';

class NotificationSettingsConfig {
  final String fontFamily;
  final double appFontScale;
  final double cardScaleFactor;
  final bool showOrnaments;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final int morningHour;
  final int morningMinute;
  final int eveningHour;
  final int eveningMinute;
  final int wirdHour;
  final int wirdMinute;
  final int intervalMinutes;
  final bool prayerTimesReminderEnabled;

  // إعدادات قادمة من NotificationTab
  final bool notifEnabled;
  final int shapeIndex;
  final String placement;
  final String colorName;
  final String iconShapeName;
  final String alertFontFamily;
  final bool wirdAlertEnabled;
  final int wirdStartHour;
  final int wirdStartMinute;
  final int wirdEndHour;
  final int wirdEndMinute;
  final int wirdDisplaySeconds;
  final String selectedWirdText;

  const NotificationSettingsConfig({
    this.fontFamily = 'Amiri',
    this.appFontScale = 1.0,
    this.cardScaleFactor = 0.85,
    this.showOrnaments = true,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.morningHour = 6,
    this.morningMinute = 0,
    this.eveningHour = 16,
    this.eveningMinute = 30,
    this.wirdHour = 9,
    this.wirdMinute = 0,
    this.intervalMinutes = 15,
    this.prayerTimesReminderEnabled = true,
    this.notifEnabled = true,
    this.shapeIndex = 0,
    this.placement = 'وسط الشاشة',
    this.colorName = 'ذهبي',
    this.iconShapeName = 'هلال',
    this.alertFontFamily = 'Amiri',
    this.wirdAlertEnabled = true,
    this.wirdStartHour = 6,
    this.wirdStartMinute = 0,
    this.wirdEndHour = 23,
    this.wirdEndMinute = 0,
    this.wirdDisplaySeconds = 12,
    this.selectedWirdText =
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
  });

  NotificationSettingsConfig copyWith({
    String? fontFamily,
    double? appFontScale,
    double? cardScaleFactor,
    bool? showOrnaments,
    bool? soundEnabled,
    bool? vibrationEnabled,
    int? morningHour,
    int? morningMinute,
    int? eveningHour,
    int? eveningMinute,
    int? wirdHour,
    int? wirdMinute,
    int? intervalMinutes,
    bool? prayerTimesReminderEnabled,
    bool? notifEnabled,
    int? shapeIndex,
    String? placement,
    String? colorName,
    String? iconShapeName,
    String? alertFontFamily,
    bool? wirdAlertEnabled,
    int? wirdStartHour,
    int? wirdStartMinute,
    int? wirdEndHour,
    int? wirdEndMinute,
    int? wirdDisplaySeconds,
    String? selectedWirdText,
  }) {
    return NotificationSettingsConfig(
      fontFamily: fontFamily ?? this.fontFamily,
      appFontScale: appFontScale ?? this.appFontScale,
      cardScaleFactor:
          (cardScaleFactor ?? this.cardScaleFactor).clamp(0.55, 1.0),
      showOrnaments: showOrnaments ?? this.showOrnaments,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      morningHour: morningHour ?? this.morningHour,
      morningMinute: morningMinute ?? this.morningMinute,
      eveningHour: eveningHour ?? this.eveningHour,
      eveningMinute: eveningMinute ?? this.eveningMinute,
      wirdHour: wirdHour ?? this.wirdHour,
      wirdMinute: wirdMinute ?? this.wirdMinute,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      prayerTimesReminderEnabled:
          prayerTimesReminderEnabled ?? this.prayerTimesReminderEnabled,
      notifEnabled: notifEnabled ?? this.notifEnabled,
      shapeIndex: ((shapeIndex ?? this.shapeIndex)).clamp(0, 4),
      placement: placement ?? this.placement,
      colorName: colorName ?? this.colorName,
      iconShapeName: iconShapeName ?? this.iconShapeName,
      alertFontFamily: alertFontFamily ?? this.alertFontFamily,
      wirdAlertEnabled: wirdAlertEnabled ?? this.wirdAlertEnabled,
      wirdStartHour: wirdStartHour ?? this.wirdStartHour,
      wirdStartMinute: wirdStartMinute ?? this.wirdStartMinute,
      wirdEndHour: wirdEndHour ?? this.wirdEndHour,
      wirdEndMinute: wirdEndMinute ?? this.wirdEndMinute,
      wirdDisplaySeconds: wirdDisplaySeconds ?? this.wirdDisplaySeconds,
      selectedWirdText: selectedWirdText ?? this.selectedWirdText,
    );
  }

  Map<String, dynamic> toJson() => {
        'fontFamily': fontFamily,
        'appFontScale': appFontScale,
        'cardScaleFactor': cardScaleFactor.clamp(0.55, 1.0),
        'showOrnaments': showOrnaments,
        'soundEnabled': soundEnabled,
        'vibrationEnabled': vibrationEnabled,
        'morningHour': morningHour,
        'morningMinute': morningMinute,
        'eveningHour': eveningHour,
        'eveningMinute': eveningMinute,
        'wirdHour': wirdHour,
        'wirdMinute': wirdMinute,
        'intervalMinutes': intervalMinutes,
        'prayerTimesReminderEnabled': prayerTimesReminderEnabled,
        'notifEnabled': notifEnabled,
        'shapeIndex': shapeIndex.clamp(0, 4),
        'placement': placement,
        'colorName': colorName,
        'iconShapeName': iconShapeName,
        'alertFontFamily': alertFontFamily,
        'wirdAlertEnabled': wirdAlertEnabled,
        'wirdStartHour': wirdStartHour,
        'wirdStartMinute': wirdStartMinute,
        'wirdEndHour': wirdEndHour,
        'wirdEndMinute': wirdEndMinute,
        'wirdDisplaySeconds': wirdDisplaySeconds,
        'selectedWirdText': selectedWirdText,
      };

  factory NotificationSettingsConfig.fromJson(Map<String, dynamic> map) {
    return NotificationSettingsConfig(
      fontFamily: (map['fontFamily'] as String?) ?? 'Amiri',
      appFontScale: ((map['appFontScale'] as num?) ?? 1.0).toDouble(),
      cardScaleFactor:
          (((map['cardScaleFactor'] as num?) ?? 0.85).toDouble())
              .clamp(0.55, 1.0),
      showOrnaments: (map['showOrnaments'] as bool?) ?? true,
      soundEnabled: (map['soundEnabled'] as bool?) ?? true,
      vibrationEnabled: (map['vibrationEnabled'] as bool?) ?? true,
      morningHour: (map['morningHour'] as int?) ?? 6,
      morningMinute: (map['morningMinute'] as int?) ?? 0,
      eveningHour: (map['eveningHour'] as int?) ?? 16,
      eveningMinute: (map['eveningMinute'] as int?) ?? 30,
      wirdHour: (map['wirdHour'] as int?) ?? 9,
      wirdMinute: (map['wirdMinute'] as int?) ?? 0,
      intervalMinutes: (map['intervalMinutes'] as int?) ?? 15,
      prayerTimesReminderEnabled:
          (map['prayerTimesReminderEnabled'] as bool?) ?? true,
      notifEnabled: (map['notifEnabled'] as bool?) ?? true,
      shapeIndex: ((map['shapeIndex'] as int?) ?? 0).clamp(0, 4),
      placement: (map['placement'] as String?) ?? 'وسط الشاشة',
      colorName: (map['colorName'] as String?) ?? 'ذهبي',
      iconShapeName: (map['iconShapeName'] as String?) ?? 'هلال',
      alertFontFamily: (map['alertFontFamily'] as String?) ?? 'Amiri',
      wirdAlertEnabled: (map['wirdAlertEnabled'] as bool?) ?? true,
      wirdStartHour: (map['wirdStartHour'] as int?) ?? 6,
      wirdStartMinute: (map['wirdStartMinute'] as int?) ?? 0,
      wirdEndHour: (map['wirdEndHour'] as int?) ?? 23,
      wirdEndMinute: (map['wirdEndMinute'] as int?) ?? 0,
      wirdDisplaySeconds: (map['wirdDisplaySeconds'] as int?) ?? 12,
      selectedWirdText: (map['selectedWirdText'] as String?) ??
          'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    );
  }
}

class NotificationService {
  NotificationService._();

  static const String _configStorageKey = 'azkari_notification_service_cfg_v1';
  static const String _notifTabKey = 'azkari_notif_tab_state_v1';
  static const String _settingsTabKey = 'azkari_settings_tab_state_v1';
  static const String _prayersStorageKey =
      'azkari_notification_service_prayers_v1';

  static const MethodChannel _overlayChannel =
      MethodChannel('muslim_adhkar/overlay_channel');
  static const MethodChannel _adhanChannel =
      MethodChannel('muslim_adhkar/adhan_channel');

  static NotificationSettingsConfig _cachedConfig =
      const NotificationSettingsConfig();

  static Future<String> _pickDhikrFromBundle(String fallback) async {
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
    return fallback;
  }

  static Future<NotificationSettingsConfig> getSettingsConfig() async {
    final prefs = await SharedPreferences.getInstance();
    var cfg = _cachedConfig;

    final rawBase = prefs.getString(_configStorageKey);
    if (rawBase != null && rawBase.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawBase);
        if (decoded is Map<String, dynamic>) {
          cfg = NotificationSettingsConfig.fromJson(decoded);
        }
      } catch (_) {}
    }

    // دمج إعدادات SettingsTab المحفوظة
    final rawSettings = prefs.getString(_settingsTabKey);
    if (rawSettings != null && rawSettings.isNotEmpty) {
      try {
        final sMap = jsonDecode(rawSettings);
        if (sMap is Map<String, dynamic>) {
          cfg = cfg.copyWith(
            fontFamily: (sMap['fontFamily'] as String?) ?? cfg.fontFamily,
            appFontScale:
                ((sMap['appFontScale'] as num?) ?? cfg.appFontScale).toDouble(),
            showOrnaments:
                (sMap['showOrnamentation'] as bool?) ?? cfg.showOrnaments,
            morningHour: (sMap['morningHour'] as int?) ?? cfg.morningHour,
            morningMinute: (sMap['morningMinute'] as int?) ?? cfg.morningMinute,
            eveningHour: (sMap['eveningHour'] as int?) ?? cfg.eveningHour,
            eveningMinute: (sMap['eveningMinute'] as int?) ?? cfg.eveningMinute,
            wirdHour: (sMap['wirdHour'] as int?) ?? cfg.wirdHour,
            wirdMinute: (sMap['wirdMinute'] as int?) ?? cfg.wirdMinute,
            intervalMinutes:
                (sMap['repeatIntervalMinutes'] as int?) ?? cfg.intervalMinutes,
            soundEnabled:
                (sMap['notifSoundEnabled'] as bool?) ?? cfg.soundEnabled,
            vibrationEnabled: (sMap['notifVibrationEnabled'] as bool?) ??
                cfg.vibrationEnabled,
            prayerTimesReminderEnabled:
                (sMap['adhanNotificationEnabled'] as bool?) ??
                    cfg.prayerTimesReminderEnabled,
          );
        }
      } catch (_) {}
    }

    // دمج إعدادات NotificationTab المحفوظة
    final rawNotif = prefs.getString(_notifTabKey);
    if (rawNotif != null && rawNotif.isNotEmpty) {
      try {
        final nMap = jsonDecode(rawNotif);
        if (nMap is Map<String, dynamic>) {
          cfg = cfg.copyWith(
            notifEnabled: (nMap['notifEnabled'] as bool?) ?? cfg.notifEnabled,
            intervalMinutes:
                (nMap['intervalMinutes'] as int?) ?? cfg.intervalMinutes,
            shapeIndex:
                ((nMap['shapeIndex'] as int?) ?? cfg.shapeIndex).clamp(0, 4),
            placement: (nMap['placement'] as String?) ?? cfg.placement,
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
            wirdAlertEnabled:
                (nMap['wirdAlertEnabled'] as bool?) ?? cfg.wirdAlertEnabled,
            wirdStartHour:
                (nMap['wirdStartHour'] as int?) ?? cfg.wirdStartHour,
            wirdStartMinute:
                (nMap['wirdStartMinute'] as int?) ?? cfg.wirdStartMinute,
            wirdEndHour: (nMap['wirdEndHour'] as int?) ?? cfg.wirdEndHour,
            wirdEndMinute: (nMap['wirdEndMinute'] as int?) ?? cfg.wirdEndMinute,
            wirdDisplaySeconds: (nMap['wirdDisplaySeconds'] as int?) ??
                cfg.wirdDisplaySeconds,
            selectedWirdText:
                (nMap['selectedWirdText'] as String?) ?? cfg.selectedWirdText,
          );
        }
      } catch (_) {}
    }

    _cachedConfig = cfg;
    return cfg;
  }

  static Future<void> saveSettingsConfig(
      NotificationSettingsConfig config) async {
    final normalized = config.copyWith(
      cardScaleFactor: config.cardScaleFactor.clamp(0.55, 1.0),
      shapeIndex: config.shapeIndex.clamp(0, 4),
    );
    _cachedConfig = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_configStorageKey, jsonEncode(normalized.toJson()));
  }

  static Future<void> scheduleDailyPrayers({
    required Map<String, TimeOfDay> prayerTimes,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final serialized = prayerTimes.entries
        .map(
          (e) => {
            'name': e.key,
            'hour': e.value.hour,
            'minute': e.value.minute,
          },
        )
        .toList();
    await prefs.setString(_prayersStorageKey, jsonEncode(serialized));

    if (serialized.length == 5) {
      try {
        await _adhanChannel.invokeMethod('schedulePrayerTimes', {
          'prayers': serialized,
        });
      } catch (_) {}
    }
  }

  static Future<void> showOverlayNotification({
    required String title,
    String body = '',
    bool isWird = false,
  }) async {
    final cfg = await getSettingsConfig();
    if (!cfg.notifEnabled && !isWird) return;
    if (isWird && !cfg.wirdAlertEnabled) return;

    final resolvedBody = body.trim().isNotEmpty
        ? body.trim()
        : (isWird
            ? cfg.selectedWirdText
            : await _pickDhikrFromBundle(cfg.selectedWirdText));

    try {
      await _overlayChannel.invokeMethod('showPrimaryNotification', {
        'title': title,
        'body': resolvedBody,
        'shapeIndex': cfg.shapeIndex.clamp(0, 4),
        'placement': cfg.placement,
        'colorName': cfg.colorName,
        'iconShapeName': cfg.iconShapeName,
        'fontFamily': cfg.alertFontFamily,
        'sizeScale': cfg.cardScaleFactor.clamp(0.55, 1.0),
        'decoration': cfg.showOrnaments,
        'isWird': isWird,
        'durationSeconds': cfg.wirdDisplaySeconds,
        'soundEnabled': cfg.soundEnabled,
        'vibrationEnabled': cfg.vibrationEnabled,
      });
    } catch (_) {}
  }

  static Future<void> hideOverlayNotification() async {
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
}
