import 'dart:async';
import 'dart:convert';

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

double _safeDouble(dynamic value, double fallback, double min, double max) {
  if (value is num && value.isFinite) {
    return value.toDouble().clamp(min, max);
  }
  final parsed = double.tryParse(value?.toString() ?? '');
  if (parsed != null && parsed.isFinite) {
    return parsed.clamp(min, max);
  }
  return fallback.clamp(min, max);
}

int _safeInt(dynamic value, int fallback, int min, int max) {
  if (value is int) {
    return value.clamp(min, max);
  }
  if (value is num && value.isFinite) {
    return value.round().clamp(min, max);
  }
  final parsed = int.tryParse(value?.toString() ?? '');
  if (parsed != null) {
    return parsed.clamp(min, max);
  }
  return fallback.clamp(min, max);
}

double computeBalancedAlertScale(double rawScale) {
  final double safeRaw = _safeDouble(rawScale, 0.72, 0.1, 100.0);
  final double percent = safeRaw > 2.0 ? safeRaw : safeRaw * 100.0;
  final double clampedPercent = percent.clamp(55.0, 100.0);
  final double ratio = (clampedPercent - 55.0) / (100.0 - 55.0);
  return (0.82 + ratio * (1.28 - 0.82)).clamp(0.80, 1.32);
}

double computeBalancedAlertFontSize({
  required double baseSize,
  required double alertScale,
  double appFontScale = 1.0,
}) {
  final double scale = computeBalancedAlertScale(alertScale);
  final double safeAppScale = _safeDouble(appFontScale, 1.0, 0.85, 1.35);
  return (baseSize * scale * safeAppScale).clamp(12.0, 26.0);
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
    this.anchorPosition = OverlayAnchorPosition.top,
    this.sideAlignment = OverlaySideAlignment.center,
    this.cardSize = OverlayCardSize.standard,
    this.cardScaleFactor = 0.72,
    this.colorName = 'ذهبي',
    this.iconShapeName = 'هلال',
    this.showOrnaments = false,
    this.showAboveApps = false,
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
    this.fontFamily = 'Arial',
    this.alertFontFamily = 'Arial',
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
    this.wirdTargetCount = 100,
    this.intervalMinutes = 5,
  });

  double get effectiveScale => computeBalancedAlertScale(cardScaleFactor);

  double get safeFontScale {
    return _safeDouble(appFontScale, 1.0, 0.85, 1.35);
  }

  TextStyle buildTextStyle({
    double baseFontSize = 13.0,
    double extraScale = 1.0,
    FontWeight? fontWeight,
    Color? color,
    double? height,
  }) {
    final resolvedSize = computeBalancedAlertFontSize(
      baseSize: baseFontSize,
      alertScale: cardScaleFactor * _safeDouble(extraScale, 1.0, 0.5, 2.0),
      appFontScale: safeFontScale,
    );
    return TextStyle(
      fontFamily: 'Arial',
      fontSize: resolvedSize,
      fontWeight: fontWeight,
      color: color,
      height: height ?? 1.3,
    );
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
    final nextScale =
        _safeDouble(cardScaleFactor ?? this.cardScaleFactor, 0.72, 0.1, 100.0);
    return AzkariSettingsConfig(
      stylePreset: stylePreset ?? this.stylePreset,
      anchorPosition: anchorPosition ?? this.anchorPosition,
      sideAlignment: sideAlignment ?? this.sideAlignment,
      cardSize: cardSize ?? this.cardSize,
      cardScaleFactor: computeBalancedAlertScale(nextScale),
      colorName: (colorName ?? this.colorName).isNotEmpty
          ? (colorName ?? this.colorName)
          : 'ذهبي',
      iconShapeName: (iconShapeName ?? this.iconShapeName).isNotEmpty
          ? (iconShapeName ?? this.iconShapeName)
          : 'هلال',
      showOrnaments: showOrnaments ?? this.showOrnaments,
      showAboveApps: showAboveApps ?? this.showAboveApps,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      customPrimaryColor: customPrimaryColor ?? this.customPrimaryColor,
      customSecondaryColor: customSecondaryColor ?? this.customSecondaryColor,
      customSurfaceStartColor:
          customSurfaceStartColor ?? this.customSurfaceStartColor,
      customSurfaceEndColor:
          customSurfaceEndColor ?? this.customSurfaceEndColor,
      customBorderColor: customBorderColor ?? this.customBorderColor,
      customTextColor: customTextColor ?? this.customTextColor,
      customAlignmentX: _safeDouble(
          customAlignmentX ?? this.customAlignmentX, 0.0, -1.0, 1.0),
      customAlignmentY: _safeDouble(
          customAlignmentY ?? this.customAlignmentY, -0.75, -1.0, 1.0),
      useCustomAlignment: useCustomAlignment ?? this.useCustomAlignment,
      fontFamily: 'Arial',
      alertFontFamily: 'Arial',
      appFontScale:
          _safeDouble(appFontScale ?? this.appFontScale, 1.0, 0.85, 1.35),
      compassAutoCalibrate: compassAutoCalibrate ?? this.compassAutoCalibrate,
      prayerTimesReminderEnabled:
          prayerTimesReminderEnabled ?? this.prayerTimesReminderEnabled,
      prayerReminderMinutesBefore: _safeInt(
          prayerReminderMinutesBefore ?? this.prayerReminderMinutesBefore,
          10,
          0,
          60),
      tasbihHapticEnabled: tasbihHapticEnabled ?? this.tasbihHapticEnabled,
      tasbihDefaultTarget: _safeInt(
          tasbihDefaultTarget ?? this.tasbihDefaultTarget, 33, 1, 10000),
      generalNotifications: generalNotifications ?? this.generalNotifications,
      morningNotifications: morningNotifications ?? this.morningNotifications,
      eveningNotifications: eveningNotifications ?? this.eveningNotifications,
      wirdNotifications: wirdNotifications ?? this.wirdNotifications,
      periodicNotifications:
          periodicNotifications ?? this.periodicNotifications,
      backgroundWorkEnabled:
          backgroundWorkEnabled ?? this.backgroundWorkEnabled,
      morningHour: _safeInt(morningHour ?? this.morningHour, 8, 0, 23),
      morningMinute: _safeInt(morningMinute ?? this.morningMinute, 0, 0, 59),
      eveningHour: _safeInt(eveningHour ?? this.eveningHour, 17, 0, 23),
      eveningMinute: _safeInt(eveningMinute ?? this.eveningMinute, 0, 0, 59),
      wirdHour: _safeInt(wirdHour ?? this.wirdHour, 20, 0, 23),
      wirdMinute: _safeInt(wirdMinute ?? this.wirdMinute, 0, 0, 59),
      wirdTargetCount:
          _safeInt(wirdTargetCount ?? this.wirdTargetCount, 100, 1, 10000),
      intervalMinutes:
          _safeInt(intervalMinutes ?? this.intervalMinutes, 5, 1, 240),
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
          ornamentGlyph: '',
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
          ornamentGlyph: '',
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
          ornamentGlyph: '',
          styleLabel: 'فيروزي مضيء',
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
          mutedTextColor: tx.withOpacity(0.75),
          badgeBg: p.withOpacity(0.12),
          badgeText: p,
          ornamentGlyph: '',
          styleLabel: 'مخصص',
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
          ornamentGlyph: '',
          styleLabel: 'زمردي وذهبي',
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
    final nextTarget = _safeInt(targetCount ?? this.targetCount, 100, 1, 10000);
    final nextRem = _safeInt(
        remainingCount ?? this.remainingCount, nextTarget, 0, nextTarget);
    return WirdCountdownState(
      itemId: itemId ?? this.itemId,
      title: title ?? this.title,
      text: text ?? this.text,
      remainingCount: nextRem,
      targetCount: nextTarget,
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
    final int target = _safeInt(json['targetCount'], 100, 1, 10000);
    final int rem = _safeInt(json['remainingCount'], target, 0, target);
    return WirdCountdownState(
      itemId: (json['itemId'] ?? 'w_default').toString(),
      title: (json['title'] ?? '').toString(),
      text: (json['text'] ?? 'سبحان الله').toString(),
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
  final bool isWirdReminder;
  final bool allowLater;
  final bool dismissOnTap;
  final bool isMorningEveningCircle;
  final bool isEvening;
  final String circleLabel;

  const ActiveDhikrAlert({
    required this.id,
    required this.routeTarget,
    required this.categoryTitle,
    required this.title,
    required this.body,
    this.remainingWird,
    this.targetWird,
    this.isWirdReminder = false,
    this.allowLater = false,
    this.dismissOnTap = true,
    this.isMorningEveningCircle = false,
    this.isEvening = false,
    this.circleLabel = '',
  });

  ActiveDhikrAlert copyWith({
    String? id,
    String? routeTarget,
    String? categoryTitle,
    String? title,
    String? body,
    int? remainingWird,
    int? targetWird,
    bool? isWirdReminder,
    bool? allowLater,
    bool? dismissOnTap,
    bool? isMorningEveningCircle,
    bool? isEvening,
    String? circleLabel,
  }) {
    return ActiveDhikrAlert(
      id: id ?? this.id,
      routeTarget: routeTarget ?? this.routeTarget,
      categoryTitle: categoryTitle ?? this.categoryTitle,
      title: title ?? this.title,
      body: body ?? this.body,
      remainingWird: remainingWird ?? this.remainingWird,
      targetWird: targetWird ?? this.targetWird,
      isWirdReminder: isWirdReminder ?? this.isWirdReminder,
      allowLater: allowLater ?? this.allowLater,
      dismissOnTap: dismissOnTap ?? this.dismissOnTap,
      isMorningEveningCircle:
          isMorningEveningCircle ?? this.isMorningEveningCircle,
      isEvening: isEvening ?? this.isEvening,
      circleLabel: circleLabel ?? this.circleLabel,
    );
  }
}

class WirdAlertCardWidget extends StatefulWidget {
  final String wirdText;
  final int remainingCount;
  final int targetCount;
  final String fontFamily;
  final double fontScale;
  final Color accentColor;
  final VoidCallback onDecrement;
  final VoidCallback? onClose;
  final AzkariSettingsConfig? config;

  const WirdAlertCardWidget({
    super.key,
    required this.wirdText,
    required this.remainingCount,
    required this.targetCount,
    required this.fontFamily,
    required this.fontScale,
    required this.accentColor,
    required this.onDecrement,
    this.onClose,
    this.config,
  });

  @override
  State<WirdAlertCardWidget> createState() => _WirdAlertCardWidgetState();
}

class _WirdAlertCardWidgetState extends State<WirdAlertCardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmerCtrl;
  late final Animation<double> _shimmerOpacity;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _shimmerOpacity = Tween<double>(begin: 0.0, end: 0.22).animate(
      CurvedAnimation(parent: _shimmerCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void didUpdateWidget(covariant WirdAlertCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.remainingCount != widget.remainingCount) {
      _shimmerCtrl.forward(from: 0.0).then((_) {
        if (mounted) _shimmerCtrl.reverse();
      });
    }
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config ?? const AzkariSettingsConfig();
    final palette = NotificationPalette.fromConfig(cfg);
    final double scale = cfg.effectiveScale;

    final int safeTarget = widget.targetCount <= 0 ? 100 : widget.targetCount;
    final int safeRem = widget.remainingCount.clamp(0, safeTarget);
    final double ratio = safeRem / safeTarget;
    final double circleSize =
        ((42.0 * ratio) + 18.0).clamp(18.0, 46.0) * scale.clamp(0.85, 1.2);
    final double numberFontSize =
        ((13.5 * ratio) + 9.5).clamp(9.5, 15.0) * scale.clamp(0.85, 1.2);

    final double dhikrFontSize = computeBalancedAlertFontSize(
      baseSize: 13.5,
      alertScale: cfg.cardScaleFactor,
      appFontScale: widget.fontScale,
    );

    return GestureDetector(
      onTap: () async {
        _shimmerCtrl.forward(from: 0.0).then((_) {
          if (mounted) _shimmerCtrl.reverse();
        });
        await NotificationService.decrementWirdOnTap(
          openAlertCard: false,
          updateActiveAlert: true,
        );
        widget.onDecrement();
      },
      child: AnimatedBuilder(
        animation: _shimmerOpacity,
        builder: (context, child) {
          return Container(
            constraints: BoxConstraints(
              minWidth: 180,
              maxWidth: (350.0 * scale).clamp(240.0, 420.0),
            ),
            padding: EdgeInsets.symmetric(
              horizontal: (14.0 * scale).clamp(10.0, 18.0),
              vertical: (10.0 * scale).clamp(8.0, 14.0),
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [palette.surfaceStart, palette.surfaceEnd],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: palette.borderColor,
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: palette.primaryColor.withOpacity(0.16),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
                BoxShadow(
                  color:
                      palette.secondaryColor.withOpacity(_shimmerOpacity.value),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          );
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: palette.badgeBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'ورد اليوم',
                    style: TextStyle(
                      fontFamily: 'Arial',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: palette.badgeText,
                    ),
                  ),
                ),
                const Spacer(),
                if (widget.onClose != null)
                  InkWell(
                    onTap: () {
                      NotificationService.dismissCurrentAlert();
                      widget.onClose?.call();
                    },
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: palette.mutedTextColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.wirdText.trim(),
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Arial',
                      fontSize: dhikrFontSize,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                      color: palette.textColor,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: circleSize,
                  height: circleSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.primaryColor.withOpacity(0.14),
                    border: Border.all(
                      color: palette.primaryColor,
                      width: 1.6,
                    ),
                  ),
                  child: Text(
                    '$safeRem',
                    style: TextStyle(
                      fontFamily: 'Arial',
                      fontSize: numberFontSize,
                      fontWeight: FontWeight.bold,
                      color: palette.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
  static bool _isSchedulingPrayers = false;

  static const String _audioChannelId = 'azkari_audio_player_channel_v1';
  static const int _audioPlayerNotifId = 777;
  static const String _actionToggleAudio = 'audio_toggle_pause_resume';
  static const String _actionStopAudio = 'audio_stop_dismiss';

  static const String _adhkarDataAssetPath = 'assets/data/adhkar.json';
  static const String _myNotificationsCursorKey =
      'azkari_my_notifications_cycle_cursor_v1';
  static const String _tabCustomEntriesKey = 'azkari_custom_adhkar_entries_v1';
  static const String _tabReplacedEntriesKey =
      'azkari_replaced_adhkar_entries_v1';
  static List<String>? _cachedDataPool;
  static int _myNotificationsCursor = 0;
  static Timer? _autoHideAlertTimer;
  static Timer? _reappearTimer;

  static const String _notifTabStateKey = 'azkari_notif_tab_state_v1';
  static const List<String> _displayDurationSecondsKeys = [
    'wirdDisplaySeconds',
    'overlayDisplaySeconds',
    'alertDisplaySeconds',
    'notificationDisplaySeconds',
    'displayDurationSeconds',
    'alertDurationSeconds',
    'notificationDurationSeconds',
  ];

  static Future<int> getNotificationDisplayDurationSeconds({
    int fallbackSeconds = 10,
  }) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final String? tabRaw = prefs.getString(_notifTabStateKey);
    if (tabRaw != null && tabRaw.isNotEmpty) {
      try {
        final decoded = json.decode(tabRaw);
        if (decoded is Map<String, dynamic>) {
          final dynamic rawSec = decoded['wirdDisplaySeconds'];
          if (rawSec is int && rawSec > 0) {
            return rawSec.clamp(4, 60);
          }
          if (rawSec is num && rawSec.isFinite && rawSec > 0) {
            return rawSec.round().clamp(4, 60);
          }
        }
      } catch (_) {}
    }

    for (final key in _displayDurationSecondsKeys) {
      if (!prefs.containsKey(key)) continue;
      final dynamic raw = prefs.get(key);
      if (raw is int && raw > 0) {
        return raw.clamp(4, 60);
      }
      if (raw is double && raw.isFinite && raw > 0) {
        return raw.round().clamp(4, 60);
      }
      if (raw is String) {
        final parsed =
            int.tryParse(raw.trim()) ?? double.tryParse(raw.trim())?.round();
        if (parsed != null && parsed > 0) {
          return parsed.clamp(4, 60);
        }
      }
    }

    return fallbackSeconds.clamp(4, 60);
  }

  static Future<Duration> getReappearDelayDuration() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? tabRaw = prefs.getString(_notifTabStateKey);
    if (tabRaw != null && tabRaw.isNotEmpty) {
      try {
        final decoded = json.decode(tabRaw);
        if (decoded is Map<String, dynamic>) {
          final int mins = _safeInt(decoded['intervalMinutes'], 5, 1, 240);
          return Duration(minutes: mins);
        }
      } catch (_) {}
    }

    final int cfgMins = _safeInt(prefs.get('intervalMinutes'), 5, 1, 240);
    return Duration(minutes: cfgMins);
  }

  static void dismissAlertOnTapAndReschedule({Duration? customDelay}) {
    dismissCurrentAlert();
    _reappearTimer?.cancel();

    unawaited(() async {
      final Duration delay = customDelay ?? await getReappearDelayDuration();
      _reappearTimer?.cancel();
      _reappearTimer = Timer(delay, () {
        unawaited(showPeriodicDhikrAlertNow(showSystemNotif: false));
      });
    }());
  }

  static Future<List<String>> _loadAdhkarFromDataFile() async {
    if (_cachedDataPool != null && _cachedDataPool!.isNotEmpty) {
      return _cachedDataPool!;
    }
    final List<String> items = [];
    final Set<String> seen = {};

    void addItem(dynamic raw) {
      final String cleaned = (raw ?? '').toString().trim();
      if (cleaned.isEmpty || cleaned.length > 260) return;
      if (seen.add(cleaned)) {
        items.add(cleaned);
      }
    }

    try {
      final String jsonStr = await rootBundle.loadString(_adhkarDataAssetPath);
      final decoded = json.decode(jsonStr);
      void walk(dynamic node) {
        if (node is String) {
          addItem(node);
        } else if (node is List) {
          for (final element in node) {
            walk(element);
          }
        } else if (node is Map) {
          for (final key in const [
            'text',
            'dhikr',
            'content',
            'arabic',
            'title'
          ]) {
            if (node[key] is String) {
              addItem(node[key]);
            }
          }
          for (final value in node.values) {
            if (value is List || value is Map) {
              walk(value);
            }
          }
        }
      }

      walk(decoded);
    } catch (_) {}

    if (items.isNotEmpty) {
      _cachedDataPool = items;
    }
    return items;
  }

  static Future<String> getNextMyNotificationDhikr() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> pool = [];
    final Set<String> seen = {};

    void addText(String raw) {
      final String cleaned = raw.trim();
      if (cleaned.isEmpty) return;
      if (seen.add(cleaned)) {
        pool.add(cleaned);
      }
    }

    final Set<String> hiddenIds = <String>{};
    final String? replacedRaw = prefs.getString(_tabReplacedEntriesKey);
    if (replacedRaw != null && replacedRaw.isNotEmpty) {
      try {
        final decoded = json.decode(replacedRaw);
        if (decoded is Map && decoded['my_notifications'] is List) {
          for (final id in decoded['my_notifications'] as List) {
            hiddenIds.add(id.toString());
          }
        }
      } catch (_) {}
    }

    for (final item in myNotificationAdhkarList) {
      if (hiddenIds.contains(item.id) && !item.id.startsWith('custom_')) {
        continue;
      }
      addText(item.text);
    }

    final String? customRaw = prefs.getString(_tabCustomEntriesKey);
    if (customRaw != null && customRaw.isNotEmpty) {
      try {
        final decoded = json.decode(customRaw);
        if (decoded is Map && decoded['my_notifications'] is List) {
          for (final entry in decoded['my_notifications'] as List) {
            if (entry is Map) {
              addText((entry['text'] ?? '').toString());
            }
          }
        }
      } catch (_) {}
    }

    if (pool.isEmpty) {
      final fromData = await _loadAdhkarFromDataFile();
      for (final item in fromData) {
        addText(item);
      }
    }

    if (pool.isEmpty) {
      return 'سبحان الله وبحمده، سبحان الله العظيم';
    }

    final int savedCursor =
        prefs.getInt(_myNotificationsCursorKey) ?? _myNotificationsCursor;
    final int currentIdx =
        ((savedCursor % pool.length) + pool.length) % pool.length;
    final String chosen = pool[currentIdx];
    final int nextIdx = (currentIdx + 1) % pool.length;
    _myNotificationsCursor = nextIdx;
    await prefs.setInt(_myNotificationsCursorKey, nextIdx);
    return chosen;
  }

  static void _scheduleAutoDismissAfterConfiguredDuration() {
    _autoHideAlertTimer?.cancel();
    unawaited(() async {
      final seconds = await getNotificationDisplayDurationSeconds(
        fallbackSeconds: 10,
      );
      _autoHideAlertTimer?.cancel();
      _autoHideAlertTimer = Timer(Duration(seconds: seconds), () {
        dismissCurrentAlert();
      });
    }());
  }

  static ExternalAudioSession? _currentAudioSession;
  static ExternalAudioSession? get currentAudioSession => _currentAudioSession;
  static bool _nativeAudioSession = false;

  static final StreamController<ExternalAudioSession?> _audioSessionController =
      StreamController<ExternalAudioSession?>.broadcast();
  static Stream<ExternalAudioSession?> get audioSessionStream =>
      _audioSessionController.stream;

  static Future<void> _showOrUpdateAudioShadeNotification({
    required String title,
    required bool isPlaying,
  }) async {
    try {
      if (!_initialized) {
        await init();
      }
      final AndroidNotificationDetails details = AndroidNotificationDetails(
        _audioChannelId,
        'مشغل الصوت الخارجي',
        channelDescription:
            'التحكم بتشغيل وايقاف صوت الاذكار من شريط الاشعارات',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        showWhen: false,
        playSound: false,
        enableVibration: false,
        category: AndroidNotificationCategory.transport,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            _actionToggleAudio,
            isPlaying ? 'ايقاف مؤقت' : 'استئناف',
            showsUserInterface: false,
            cancelNotification: false,
          ),
          const AndroidNotificationAction(
            _actionStopAudio,
            'ايقاف والغاء',
            showsUserInterface: false,
            cancelNotification: true,
          ),
        ],
      );

      await _plugin.show(
        _audioPlayerNotifId,
        title,
        isPlaying ? 'جاري التشغيل' : 'متوقف مؤقتا',
        NotificationDetails(android: details),
        payload: 'audio_session',
      );
    } catch (_) {}
  }

  static Future<void> _hideAudioShadeNotification() async {
    try {
      await _plugin.cancel(_audioPlayerNotifId);
    } catch (_) {}
  }

  static Future<void> playAudioTrack({
    String id = 'dhikr_audio',
    String title = 'تلاوة وذكر',
    String assetPath = '',
    String url = '',
  }) async {
    try {
      await _audioPlayer.stop();
      final String resolvedSource =
          url.trim().isNotEmpty ? url.trim() : assetPath.trim();
      if (resolvedSource.isNotEmpty) {
        if (resolvedSource.startsWith('http://') ||
            resolvedSource.startsWith('https://')) {
          _nativeAudioSession = false;
          await _audioPlayer.play(UrlSource(resolvedSource));
        } else {
          final cleanPath =
              resolvedSource.replaceFirst(RegExp(r'^assets/'), '');
          try {
            await _overlayChannel.invokeMethod<void>('playDhikrAudio', {
              'assetPath': cleanPath,
              'title': title,
            });
            _nativeAudioSession = true;
          } on PlatformException {
            _nativeAudioSession = false;
            await _audioPlayer.play(AssetSource(cleanPath));
          } on MissingPluginException {
            _nativeAudioSession = false;
            await _audioPlayer.play(AssetSource(cleanPath));
          }
        }
      }
      _currentAudioSession = ExternalAudioSession(
        id: id,
        title: title,
        assetOrUrl: resolvedSource,
        isPlaying: true,
      );
      _audioSessionController.add(_currentAudioSession);
      if (!_nativeAudioSession) {
        await _showOrUpdateAudioShadeNotification(
            title: title, isPlaying: true);
      }
    } catch (_) {}
  }

  static Future<void> pauseOrResumeAudioTrack() async {
    try {
      if (_currentAudioSession?.isPlaying == true) {
        if (_nativeAudioSession) {
          await _overlayChannel.invokeMethod<void>('toggleDhikrAudio');
        } else {
          await _audioPlayer.pause();
        }
        _currentAudioSession = _currentAudioSession!.copyWith(isPlaying: false);
        _audioSessionController.add(_currentAudioSession);
        if (!_nativeAudioSession) {
          await _showOrUpdateAudioShadeNotification(
            title: _currentAudioSession!.title,
            isPlaying: false,
          );
        }
      } else if (_currentAudioSession != null) {
        if (_nativeAudioSession) {
          await _overlayChannel.invokeMethod<void>('toggleDhikrAudio');
        } else {
          await _audioPlayer.resume();
        }
        _currentAudioSession = _currentAudioSession!.copyWith(isPlaying: true);
        _audioSessionController.add(_currentAudioSession);
        if (!_nativeAudioSession) {
          await _showOrUpdateAudioShadeNotification(
            title: _currentAudioSession!.title,
            isPlaying: true,
          );
        }
      }
    } catch (_) {}
  }

  static Future<void> stopAudioTrack() async {
    if (_nativeAudioSession) {
      try {
        await _overlayChannel.invokeMethod<void>('stopDhikrAudio');
      } catch (_) {}
    }
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    _nativeAudioSession = false;
    _currentAudioSession = null;
    _audioSessionController.add(null);
    await _hideAudioShadeNotification();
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
  static Stream<String> get navigationStream =>
      _navigationStreamController.stream;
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
  static final List<void Function(WirdCountdownState state)> _wirdListeners =
      [];
  static final List<void Function(ActiveDhikrAlert? alert)> _alertListeners =
      [];
  static final List<void Function(AzkariSettingsConfig config)>
      _settingsListeners = [];

  static void addRouteListener(void Function(String routeName) listener) {
    if (!_routeListeners.contains(listener)) _routeListeners.add(listener);
  }

  static void removeRouteListener(void Function(String routeName) listener) {
    _routeListeners.remove(listener);
  }

  static void addWirdListener(
      void Function(WirdCountdownState state) listener) {
    if (!_wirdListeners.contains(listener)) _wirdListeners.add(listener);
  }

  static void removeWirdListener(
      void Function(WirdCountdownState state) listener) {
    _wirdListeners.remove(listener);
  }

  static void addAlertListener(
      void Function(ActiveDhikrAlert? alert) listener) {
    if (!_alertListeners.contains(listener)) _alertListeners.add(listener);
  }

  static void removeAlertListener(
      void Function(ActiveDhikrAlert? alert) listener) {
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
      'stopAdhanAudio',
      'dismissAllAdhan',
    ]) {
      try {
        await _overlayChannel.invokeMethod<void>(method);
      } catch (_) {}
    }
    try {
      await _adhanChannel.invokeMethod<void>('stopAdhanAudio');
    } catch (_) {}
  }

  static Future<void> hideOverlayCard() => dismissAllAlertsAndAudioNow();

  static Future<void> dismissAllAlertsAndAudioNow() async {
    _reappearTimer?.cancel();
    _reappearTimer = null;
    dismissCurrentAlert();
    await stopAudioTrack();
    await hideBlackOverlayCompletely();
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }

  static Future<void> requestOverlayPermission() async {
    await hideBlackOverlayCompletely();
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

  static Future<void> pushNativeFloatingOverlay(
    ActiveDhikrAlert alert,
    AzkariSettingsConfig config,
  ) async {
    await hideBlackOverlayCompletely();
  }

  static Future<void> init({
    void Function(String routeName)? onNavigate,
  }) async {
    if (onNavigate != null) {
      onNavigateToRoute = onNavigate;
    }

    await hideBlackOverlayCompletely();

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
            _audioChannelId,
            'مشغل الصوت الخارجي',
            description:
                'التحكم بتشغيل وايقاف صوت الاذكار من شريط الاشعارات',
            importance: Importance.low,
            playSound: false,
            enableVibration: false,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _periodChannelId,
            'اذكار الصباح والمساء',
            description: 'تنبيهات اذكار الصباح والمساء في وقتها',
            importance: Importance.max,
            playSound: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _wirdChannelId,
            'الورد اليومي',
            description: 'اشعارات الورد اليومي',
            importance: Importance.high,
            playSound: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _periodicChannelId,
            'الاشعارات',
            description: 'اشعارات الاذكار',
            importance: Importance.high,
            playSound: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _prayerChannelId,
            'اوقات الصلوات',
            description: 'تنبيهات اوقات الصلوات',
            importance: Importance.high,
            playSound: false,
            enableVibration: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _launcherChannelId,
            'تشغيل اذكارى',
            description: 'اشعار سريع لفتح التطبيق',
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
      NotificationResponse response) {
    if (response.actionId == _actionToggleAudio) {
      unawaited(pauseOrResumeAudioTrack());
    } else if (response.actionId == _actionStopAudio) {
      unawaited(dismissAllAlertsAndAudioNow());
    }
  }

  static void _handleNotificationResponse(NotificationResponse response) {
    if (response.actionId == _actionToggleAudio) {
      unawaited(pauseOrResumeAudioTrack());
      return;
    }
    if (response.actionId == _actionStopAudio) {
      unawaited(dismissAllAlertsAndAudioNow());
      return;
    }

    final String payload = response.payload ?? '';
    if (payload.startsWith('dismiss_route:')) {
      final String targetRoute = payload.replaceFirst('dismiss_route:', '');
      unawaited(dismissAllAlertsAndAudioNow());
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
    _autoHideAlertTimer?.cancel();
    _autoHideAlertTimer = null;
    _currentAlert = null;
    _alertStreamController.add(null);
    for (final listener in List.of(_alertListeners)) {
      listener(null);
    }
  }

  static Future<void> triggerPeriodicDhikrAlert() async {
    _reappearTimer?.cancel();
    _reappearTimer = null;
    await hideBlackOverlayCompletely();
    final cfg = await getSettingsConfig();
    if (cfg.vibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
    if (cfg.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }

    final String nextDhikr = await getNextMyNotificationDhikr();
    final alert = ActiveDhikrAlert(
      id: 'periodic_${DateTime.now().millisecondsSinceEpoch}',
      routeTarget: '/my_adhkar',
      categoryTitle: '',
      title: '',
      body: nextDhikr,
      isWirdReminder: false,
      allowLater: false,
      dismissOnTap: true,
      isMorningEveningCircle: false,
      circleLabel: '',
    );

    _currentAlert = alert;
    _alertStreamController.add(alert);
    for (final listener in List.of(_alertListeners)) {
      listener(alert);
    }
    _scheduleAutoDismissAfterConfiguredDuration();
  }

  static Future<void> triggerWirdReminderAlert({
    String? customWirdText,
    int? customTargetCount,
  }) async {
    _reappearTimer?.cancel();
    _reappearTimer = null;
    await hideBlackOverlayCompletely();
    final cfg = await getSettingsConfig();
    if (cfg.vibrationEnabled) {
      HapticFeedback.mediumImpact();
    }
    if (cfg.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }

    WirdCountdownState state = await ensureWirdCountdownInitialized();
    if (customWirdText != null && customWirdText.trim().isNotEmpty) {
      final int target = _safeInt(
        customTargetCount ?? state.targetCount,
        state.targetCount,
        1,
        10000,
      );
      state = state.copyWith(
        text: customWirdText.trim(),
        targetCount: target,
        remainingCount:
            state.remainingCount > target ? target : state.remainingCount,
        updatedAt: DateTime.now(),
      );
      await _persistAndPublishWirdState(state, showCountdownNotif: false);
    }

    final alert = ActiveDhikrAlert(
      id: 'wird_${DateTime.now().millisecondsSinceEpoch}',
      routeTarget: '/wird',
      categoryTitle: 'ورد اليوم',
      title: 'ورد اليوم',
      body: state.text,
      remainingWird: state.remainingCount,
      targetWird: state.targetCount,
      isWirdReminder: true,
      allowLater: false,
      dismissOnTap: false,
      isMorningEveningCircle: false,
      circleLabel: '',
    );

    _currentAlert = alert;
    _alertStreamController.add(alert);
    for (final listener in List.of(_alertListeners)) {
      listener(alert);
    }
    _scheduleAutoDismissAfterConfiguredDuration();
  }

  static Future<void> triggerStyledAlert(ActiveDhikrAlert alert) async {
    if (alert.isWirdReminder || alert.remainingWird != null) {
      await triggerWirdReminderAlert(
        customWirdText: alert.body,
        customTargetCount: alert.targetWird,
      );
    } else {
      await triggerPeriodicDhikrAlert();
    }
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

    final rawScale = _safeDouble(prefs.get(_cardScaleKey), 0.72, 0.1, 100.0);
    final balancedScale = computeBalancedAlertScale(rawScale);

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
      cardScaleFactor: balancedScale,
      colorName: (prefs.getString(_colorNameKey) ?? 'ذهبي').isNotEmpty
          ? (prefs.getString(_colorNameKey) ?? 'ذهبي')
          : 'ذهبي',
      iconShapeName: (prefs.getString(_iconShapeKey) ?? 'هلال').isNotEmpty
          ? (prefs.getString(_iconShapeKey) ?? 'هلال')
          : 'هلال',
      showOrnaments: prefs.getBool(_showOrnamentsKey) ?? false,
      showAboveApps: prefs.getBool(_showAboveAppsKey) ?? false,
      soundEnabled: prefs.getBool(_soundEnabledKey) ?? true,
      vibrationEnabled: prefs.getBool(_vibrationEnabledKey) ?? true,
      customPrimaryColor: prefs.getInt(_customPrimaryKey) ?? 0xFF0F766E,
      customSecondaryColor: prefs.getInt(_customSecondaryKey) ?? 0xFFD97706,
      customSurfaceStartColor: prefs.getInt(_customSurfStartKey) ?? 0xFFFFFFFF,
      customSurfaceEndColor: prefs.getInt(_customSurfEndKey) ?? 0xFFF0FDFA,
      customBorderColor: prefs.getInt(_customBorderKey) ?? 0xFF2DD4BF,
      customTextColor: prefs.getInt(_customTextKey) ?? 0xFF102A27,
      customAlignmentX:
          _safeDouble(prefs.get(_customAlignXKey), 0.0, -1.0, 1.0),
      customAlignmentY:
          _safeDouble(prefs.get(_customAlignYKey), -0.75, -1.0, 1.0),
      useCustomAlignment: prefs.getBool(_useCustomAlignKey) ?? false,
      fontFamily: 'Arial',
      alertFontFamily: 'Arial',
      appFontScale: _safeDouble(prefs.get(_appFontScaleKey), 1.0, 0.85, 1.35),
      compassAutoCalibrate: prefs.getBool(_compassCalibrateKey) ?? true,
      prayerTimesReminderEnabled: prefs.getBool(_prayerReminderKey) ?? true,
      prayerReminderMinutesBefore:
          _safeInt(prefs.get(_prayerBeforeMinKey), 10, 0, 60),
      tasbihHapticEnabled: prefs.getBool(_tasbihHapticKey) ?? true,
      tasbihDefaultTarget: _safeInt(prefs.get(_tasbihTargetKey), 33, 1, 10000),
      generalNotifications: prefs.getBool('generalNotifications') ?? true,
      morningNotifications: prefs.getBool('morningNotifications') ?? true,
      eveningNotifications: prefs.getBool('eveningNotifications') ?? true,
      wirdNotifications: prefs.getBool(_wirdEnabledKey) ?? true,
      periodicNotifications: prefs.getBool('periodicNotifications') ?? true,
      backgroundWorkEnabled: prefs.getBool('backgroundWorkEnabled') ?? true,
      morningHour: _safeInt(prefs.get('morningHour'), 8, 0, 23),
      morningMinute: _safeInt(prefs.get('morningMinute'), 0, 0, 59),
      eveningHour: _safeInt(prefs.get('eveningHour'), 17, 0, 23),
      eveningMinute: _safeInt(prefs.get('eveningMinute'), 0, 0, 59),
      wirdHour: _safeInt(prefs.get(_wirdHourKey), 20, 0, 23),
      wirdMinute: _safeInt(prefs.get(_wirdMinuteKey), 0, 0, 59),
      wirdTargetCount: _safeInt(prefs.get('wirdTargetCount'), 100, 1, 10000),
      intervalMinutes: _safeInt(prefs.get('intervalMinutes'), 5, 1, 240),
    );
  }

  static Future<AzkariSettingsConfig> getAppearanceConfig() =>
      getSettingsConfig();

  static Future<void> saveSettingsConfig(AzkariSettingsConfig config) async {
    final safeConfig = config.copyWith(
      cardScaleFactor: computeBalancedAlertScale(config.cardScaleFactor),
    );
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_stylePresetKey, safeConfig.stylePreset.name);
    await prefs.setString(_anchorPosKey, safeConfig.anchorPosition.name);
    await prefs.setString(_sideAlignKey, safeConfig.sideAlignment.name);
    await prefs.setString(_cardSizeKey, safeConfig.cardSize.name);
    await prefs.setDouble(_cardScaleKey, safeConfig.effectiveScale);
    await prefs.setString(_colorNameKey, safeConfig.colorName);
    await prefs.setString(_iconShapeKey, safeConfig.iconShapeName);
    await prefs.setBool(_showOrnamentsKey, safeConfig.showOrnaments);
    await prefs.setBool(_showAboveAppsKey, safeConfig.showAboveApps);
    await prefs.setBool(_soundEnabledKey, safeConfig.soundEnabled);
    await prefs.setBool(_vibrationEnabledKey, safeConfig.vibrationEnabled);
    await prefs.setInt(_customPrimaryKey, safeConfig.customPrimaryColor);
    await prefs.setInt(_customSecondaryKey, safeConfig.customSecondaryColor);
    await prefs.setInt(_customSurfStartKey, safeConfig.customSurfaceStartColor);
    await prefs.setInt(_customSurfEndKey, safeConfig.customSurfaceEndColor);
    await prefs.setInt(_customBorderKey, safeConfig.customBorderColor);
    await prefs.setInt(_customTextKey, safeConfig.customTextColor);
    await prefs.setDouble(_customAlignXKey, safeConfig.customAlignmentX);
    await prefs.setDouble(_customAlignYKey, safeConfig.customAlignmentY);
    await prefs.setBool(_useCustomAlignKey, safeConfig.useCustomAlignment);
    await prefs.setString(_fontFamilyKey, 'Arial');
    await prefs.setString(_alertFontFamilyKey, 'Arial');
    await prefs.setDouble(_appFontScaleKey, safeConfig.safeFontScale);
    await prefs.setBool(_compassCalibrateKey, safeConfig.compassAutoCalibrate);
    await prefs.setBool(
        _prayerReminderKey, safeConfig.prayerTimesReminderEnabled);
    await prefs.setInt(
        _prayerBeforeMinKey, safeConfig.prayerReminderMinutesBefore);
    await prefs.setBool(_tasbihHapticKey, safeConfig.tasbihHapticEnabled);
    await prefs.setInt(_tasbihTargetKey, safeConfig.tasbihDefaultTarget);

    await prefs.setBool(
        'generalNotifications', safeConfig.generalNotifications);
    await prefs.setBool(
        'morningNotifications', safeConfig.morningNotifications);
    await prefs.setBool(
        'eveningNotifications', safeConfig.eveningNotifications);
    await prefs.setBool(_wirdEnabledKey, safeConfig.wirdNotifications);
    await prefs.setBool(
        'periodicNotifications', safeConfig.periodicNotifications);
    await prefs.setBool(
        'backgroundWorkEnabled', safeConfig.backgroundWorkEnabled);
    await prefs.setInt('morningHour', safeConfig.morningHour);
    await prefs.setInt('morningMinute', safeConfig.morningMinute);
    await prefs.setInt('eveningHour', safeConfig.eveningHour);
    await prefs.setInt('eveningMinute', safeConfig.eveningMinute);
    await prefs.setInt(_wirdHourKey, safeConfig.wirdHour);
    await prefs.setInt(_wirdMinuteKey, safeConfig.wirdMinute);
    await prefs.setInt('wirdTargetCount', safeConfig.wirdTargetCount);
    await prefs.setInt('intervalMinutes', safeConfig.intervalMinutes);

    await hideBlackOverlayCompletely();
    _settingsStreamController.add(safeConfig);
    for (final listener in List.of(_settingsListeners)) {
      listener(safeConfig);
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
                  title: 'ورد اليوم',
                  text: (item['text'] ?? 'سبحان الله').toString(),
                  targetCount: _safeInt(item['targetCount'], 100, 1, 10000),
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
      title: 'ورد اليوم',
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
    final safeState = state.copyWith(title: 'ورد اليوم');
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_wirdStateKey, json.encode(safeState.toJson()));
    _wirdStreamController.add(safeState);
    for (final listener in List.of(_wirdListeners)) {
      listener(safeState);
    }

    if (showCountdownNotif && _initialized) {
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _wirdChannelId,
        'الورد اليومي',
        channelDescription: 'اشعارات الورد اليومي',
        importance: Importance.high,
        priority: Priority.high,
        onlyAlertOnce: true,
      );

      try {
        await _plugin.show(
          _wirdCountdownNotifId,
          'ورد اليوم • ${safeState.text}',
          'المتبقي: ${safeState.remainingCount}',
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
    WirdCountdownState updated;

    if (current.remainingCount > 1) {
      updated = current.copyWith(
        title: 'ورد اليوم',
        remainingCount: current.remainingCount - 1,
        updatedAt: DateTime.now(),
      );
    } else {
      final List<WirdItem> items = await _loadCombinedWirdList();
      if (items.isNotEmpty) {
        final int currentIdx = items.indexWhere((w) => w.id == current.itemId);
        final int nextIdx =
            currentIdx >= 0 ? (currentIdx + 1) % items.length : 0;
        final WirdItem nextItem = items[nextIdx];
        final int nextTarget = _safeInt(nextItem.targetCount, 100, 1, 10000);
        updated = WirdCountdownState(
          itemId: nextItem.id,
          title: 'ورد اليوم',
          text: nextItem.text,
          remainingCount: nextTarget,
          targetCount: nextTarget,
          updatedAt: DateTime.now(),
        );
      } else {
        updated = current.copyWith(
          title: 'ورد اليوم',
          remainingCount: 0,
          updatedAt: DateTime.now(),
        );
      }
    }

    await _persistAndPublishWirdState(updated, showCountdownNotif: false);

    if (openAlertCard) {
      await triggerWirdReminderAlert(
        customWirdText: updated.text,
        customTargetCount: updated.targetCount,
      );
    } else if (updateActiveAlert && _currentAlert != null) {
      final refreshed = _currentAlert!.copyWith(
        title: 'ورد اليوم',
        categoryTitle: 'ورد اليوم',
        body: updated.text,
        remainingWird: updated.remainingCount,
        targetWird: updated.targetCount,
        isWirdReminder: true,
        allowLater: false,
        dismissOnTap: false,
      );
      _currentAlert = refreshed;
      _alertStreamController.add(refreshed);
      for (final listener in List.of(_alertListeners)) {
        listener(refreshed);
      }
      _scheduleAutoDismissAfterConfiguredDuration();
    }

    return updated;
  }

  static Future<WirdCountdownState> resetWirdCountdown() async {
    final WirdCountdownState current = await ensureWirdCountdownInitialized();
    final WirdCountdownState resetState = current.copyWith(
      title: 'ورد اليوم',
      remainingCount: current.targetCount,
      updatedAt: DateTime.now(),
    );
    await _persistAndPublishWirdState(resetState, showCountdownNotif: false);
    return resetState;
  }

  static Future<WirdCountdownState> selectWirdItem(WirdItem item) async {
    final WirdCountdownState state = WirdCountdownState(
      itemId: item.id,
      title: 'ورد اليوم',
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
      'الورد اليومي',
      channelDescription: 'اشعارات الورد اليومي',
      importance: Importance.high,
      priority: Priority.high,
    );

    try {
      await _plugin.zonedSchedule(
        _wirdScheduledId,
        'ورد اليوم • ${state.text}',
        'المتبقي: ${state.remainingCount}',
        snoozeTime,
        const NotificationDetails(android: details),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'route:/wird',
      );
    } catch (_) {}

    _reappearTimer?.cancel();
    _reappearTimer = Timer(Duration(minutes: minutes), () {
      unawaited(triggerWirdReminderAlert());
    });
  }

  static Future<void> laterWirdReminder({int minutes = 15}) async {
    await snoozeWirdReminder(minutes: minutes);
  }

  static Future<void> showPeriodicDhikrAlertNow({
    bool showSystemNotif = true,
  }) async {
    if (!_initialized) await init();
    await triggerPeriodicDhikrAlert();

    if (showSystemNotif) {
      final String rotatedDhikr = await getNextMyNotificationDhikr();
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _periodicChannelId,
        'الاشعارات',
        channelDescription: 'اشعارات الاذكار',
        importance: Importance.high,
        priority: Priority.high,
        autoCancel: true,
      );
      await _plugin.show(
        _periodicBaseId,
        rotatedDhikr,
        '',
        const NotificationDetails(android: details),
        payload: 'dismiss_route:/my_adhkar',
      );
    }
  }

  static Future<void> showWirdAlertNow({bool showSystemNotif = true}) async {
    if (!_initialized) await init();
    final WirdCountdownState state = await ensureWirdCountdownInitialized();
    await triggerWirdReminderAlert(
      customWirdText: state.text,
      customTargetCount: state.targetCount,
    );

    if (showSystemNotif) {
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _wirdChannelId,
        'الورد اليومي',
        channelDescription: 'اشعارات الورد اليومي',
        importance: Importance.high,
        priority: Priority.high,
      );
      await _plugin.show(
        _wirdCountdownNotifId,
        'ورد اليوم • ${state.text}',
        'المتبقي: ${state.remainingCount}',
        const NotificationDetails(android: details),
        payload: 'route:/wird',
      );
    }
  }

  static Future<void> showMorningAdhkarCircleAlertNow({
    bool showSystemNotif = true,
  }) async {
    if (!_initialized) await init();
    final String rotatedDhikr = await getNextMyNotificationDhikr();
    final alert = ActiveDhikrAlert(
      id: 'morning_circle_alert',
      routeTarget: '/morning',
      categoryTitle: 'أذكار الصباح',
      title: 'أذكار الصباح',
      body: rotatedDhikr,
      allowLater: false,
      dismissOnTap: true,
      isMorningEveningCircle: true,
      isEvening: false,
      circleLabel: 'أذكار الصباح',
    );
    _currentAlert = alert;
    _alertStreamController.add(alert);
    for (final listener in List.of(_alertListeners)) {
      listener(alert);
    }
    _scheduleAutoDismissAfterConfiguredDuration();

    if (showSystemNotif) {
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _periodChannelId,
        'اذكار الصباح والمساء',
        channelDescription: 'تنبيهات اذكار الصباح والمساء في وقتها',
        importance: Importance.max,
        priority: Priority.max,
        autoCancel: true,
        category: AndroidNotificationCategory.reminder,
      );
      await _plugin.show(
        _morningId,
        rotatedDhikr,
        '',
        const NotificationDetails(android: details),
        payload: 'dismiss_route:/morning',
      );
    }
  }

  static Future<void> showEveningAdhkarCircleAlertNow({
    bool showSystemNotif = true,
  }) async {
    if (!_initialized) await init();
    final String rotatedDhikr = await getNextMyNotificationDhikr();
    final alert = ActiveDhikrAlert(
      id: 'evening_circle_alert',
      routeTarget: '/evening',
      categoryTitle: 'أذكار المساء',
      title: 'أذكار المساء',
      body: rotatedDhikr,
      allowLater: false,
      dismissOnTap: true,
      isMorningEveningCircle: true,
      isEvening: true,
      circleLabel: 'أذكار المساء',
    );
    _currentAlert = alert;
    _alertStreamController.add(alert);
    for (final listener in List.of(_alertListeners)) {
      listener(alert);
    }
    _scheduleAutoDismissAfterConfiguredDuration();

    if (showSystemNotif) {
      const AndroidNotificationDetails details = AndroidNotificationDetails(
        _periodChannelId,
        'اذكار الصباح والمساء',
        channelDescription: 'تنبيهات اذكار الصباح والمساء في وقتها',
        importance: Importance.max,
        priority: Priority.max,
        autoCancel: true,
        category: AndroidNotificationCategory.reminder,
      );
      await _plugin.show(
        _eveningId,
        rotatedDhikr,
        '',
        const NotificationDetails(android: details),
        payload: 'dismiss_route:/evening',
      );
    }
  }

  static Future<void> showMorningAdhkarAlertNow({
    bool showSystemNotif = true,
  }) async {
    await showMorningAdhkarCircleAlertNow(showSystemNotif: showSystemNotif);
  }

  static Future<void> showEveningAdhkarAlertNow({
    bool showSystemNotif = true,
  }) async {
    await showEveningAdhkarCircleAlertNow(showSystemNotif: showSystemNotif);
  }

  static Future<void> showDismissibleRegularNotification({
    int id = _testNotifId,
    required String title,
    required String body,
    String routeTarget = '/my_adhkar',
  }) async {
    if (!_initialized) await init();
    await triggerPeriodicDhikrAlert();

    final String rotatedDhikr = await getNextMyNotificationDhikr();
    const AndroidNotificationDetails details = AndroidNotificationDetails(
      _periodicChannelId,
      'الاشعارات',
      channelDescription: 'اشعارات الاذكار',
      importance: Importance.high,
      priority: Priority.high,
      autoCancel: true,
    );

    await _plugin.show(
      id,
      rotatedDhikr,
      '',
      const NotificationDetails(android: details),
      payload: 'dismiss_route:$routeTarget',
    );
  }

  static Future<void> showImmediateTestNotification({
    String title = '',
    String body = '',
    String routeTarget = '/my_adhkar',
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
      'تشغيل اذكارى',
      channelDescription: 'اشعار سريع لفتح التطبيق',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
    );

    await _plugin.show(
      _persistentLauncherId,
      'اذكارى',
      '',
      const NotificationDetails(android: details),
      payload: 'route:/home',
    );
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final safeH = _safeInt(hour, 8, 0, 23);
    final safeM = _safeInt(minute, 0, 0, 59);
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      safeH,
      safeM,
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
    if (_isSchedulingPrayers) return;
    _isSchedulingPrayers = true;
    try {
      if (!_initialized) await init();
      for (int i = 0; i < 12; i++) {
        await _plugin.cancel(_prayerBaseId + i);
      }

      final AzkariSettingsConfig cfg = await getSettingsConfig();
      if (!cfg.generalNotifications || !cfg.prayerTimesReminderEnabled) {
        try {
          await _adhanChannel.invokeMethod<void>('cancelPrayerTimes');
        } catch (_) {}
        return;
      }

      int idx = 0;
      final List nativePrayers = List.empty(growable: true);
      final Set<String> seenPrayers = {};

      for (final entry in prayerTimes.entries) {
        final String prayerName = entry.key.trim();
        if (prayerName.isEmpty || !seenPrayers.add(prayerName)) continue;
        final TimeOfDay tod = entry.value;
        final tz.TZDateTime atTime = _nextInstanceOfTime(tod.hour, tod.minute);

        nativePrayers.add({
          'name': prayerName,
          'hour': tod.hour,
          'minute': tod.minute,
        });

        const AndroidNotificationDetails details = AndroidNotificationDetails(
          _prayerChannelId,
          'اوقات الصلوات',
          channelDescription: 'تنبيهات اوقات الصلوات',
          importance: Importance.high,
          priority: Priority.high,
          playSound: false,
          autoCancel: true,
        );

        try {
          await _plugin.zonedSchedule(
            _prayerBaseId + (idx++),
            prayerName,
            '',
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

      if (nativePrayers.isNotEmpty) {
        try {
          await _adhanChannel.invokeMethod<void>('cancelPrayerTimes');
          await _adhanChannel.invokeMethod<void>('schedulePrayerTimes', {
            'prayers': nativePrayers,
          });
        } catch (_) {}
      }
    } finally {
      _isSchedulingPrayers = false;
    }
  }

  static Future> _loadNotificationTabOptions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('azkari_notif_tab_state_v1');
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final decoded = json.decode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return <String, dynamic>{};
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
      try {
        await _overlayChannel.invokeMethod<void>('cancelDailyWirdOverlay');
      } catch (_) {}
      for (final id in const [8151, 8152, 8153]) {
        try {
          await _overlayChannel.invokeMethod<void>(
            'cancelCircularOverlay',
            <String, dynamic>{'id': id},
          );
        } catch (_) {}
      }
      for (int i = 0; i < 16; i++) {
        await _plugin.cancel(_periodicBaseId + i);
      }

      if (!cfg.generalNotifications) return;

      if (cfg.morningNotifications) {
        final String morningText = await getNextMyNotificationDhikr();
        final tz.TZDateTime morningTime =
            _nextInstanceOfTime(cfg.morningHour, cfg.morningMinute);
        bool circleScheduled = false;
        try {
          circleScheduled = await _overlayChannel.invokeMethod<bool>(
                'scheduleCircularOverlay',
                <String, dynamic>{
                  'id': 8151,
                  'hour': cfg.morningHour,
                  'minute': cfg.morningMinute,
                  'title': 'أذكار الصباح',
                  'body': morningText,
                  'overlayType': 'circle',
                  'sectionKey': 'morning',
                  'audioAsset': 'audio/morning_adhkar.mp3',
                  'durationSeconds': 45,
                  'colorName': 'فيروزي',
                },
              ) ==
              true;
        } catch (_) {}
        const AndroidNotificationDetails morningDetails =
            AndroidNotificationDetails(
          _periodChannelId,
          'اذكار الصباح والمساء',
          channelDescription: 'تنبيهات اذكار الصباح والمساء في وقتها',
          importance: Importance.max,
          priority: Priority.max,
          autoCancel: true,
        );
        try {
          if (!circleScheduled) {
            await _plugin.zonedSchedule(
              _morningId,
              morningText,
              '',
              morningTime,
              const NotificationDetails(android: morningDetails),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              matchDateTimeComponents: DateTimeComponents.time,
              payload: 'dismiss_route:/morning',
            );
          }
        } catch (_) {}
      }

      if (cfg.eveningNotifications) {
        final String eveningText = await getNextMyNotificationDhikr();
        final tz.TZDateTime eveningTime =
            _nextInstanceOfTime(cfg.eveningHour, cfg.eveningMinute);
        bool circleScheduled = false;
        try {
          circleScheduled = await _overlayChannel.invokeMethod<bool>(
                'scheduleCircularOverlay',
                <String, dynamic>{
                  'id': 8152,
                  'hour': cfg.eveningHour,
                  'minute': cfg.eveningMinute,
                  'title': 'أذكار المساء',
                  'body': eveningText,
                  'overlayType': 'circle',
                  'sectionKey': 'evening',
                  'audioAsset': 'audio/evening_adhkar.mp3',
                  'durationSeconds': 45,
                  'colorName': 'زمردي',
                },
              ) ==
              true;
        } catch (_) {}
        const AndroidNotificationDetails eveningDetails =
            AndroidNotificationDetails(
          _periodChannelId,
          'اذكار الصباح والمساء',
          channelDescription: 'تنبيهات اذكار الصباح والمساء في وقتها',
          importance: Importance.max,
          priority: Priority.max,
          autoCancel: true,
        );
        try {
          if (!circleScheduled) {
            await _plugin.zonedSchedule(
              _eveningId,
              eveningText,
              '',
              eveningTime,
              const NotificationDetails(android: eveningDetails),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              matchDateTimeComponents: DateTimeComponents.time,
              payload: 'dismiss_route:/evening',
            );
          }
        } catch (_) {}
      }

      final tz.TZDateTime fridayTime = _nextInstanceOfTime(8, 0);
      bool fridayCircleScheduled = false;
      try {
        fridayCircleScheduled = await _overlayChannel.invokeMethod<bool>(
              'scheduleCircularOverlay',
              <String, dynamic>{
                'id': 8153,
                'hour': 8,
                'minute': 0,
                'dayOfWeek': 6,
                'title': 'يوم الجمعة',
                'body': 'اقرأ سورة الكهف، وصلِّ على النبي ﷺ',
                'overlayType': 'circle',
                'sectionKey': 'friday',
                'audioAsset': 'audio/kahf_dibrov.mp3',
                'durationSeconds': 60,
                'colorName': 'ذهبي',
              },
            ) ==
            true;
      } catch (_) {}
      if (!fridayCircleScheduled) {
        try {
          await _plugin.zonedSchedule(
            8153,
            'يوم الجمعة',
            'اقرأ سورة الكهف، وصلِّ على النبي ﷺ',
            fridayTime,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                _periodChannelId,
                'الجمعة وسورة الكهف',
                channelDescription: 'تذكير أسبوعي بسورة الكهف',
                importance: Importance.high,
                priority: Priority.high,
                autoCancel: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            payload: 'route:/friday',
          );
        } catch (_) {}
      }

      if (cfg.wirdNotifications) {
        final tabOptions = await _loadNotificationTabOptions();
        final configuredText =
            (tabOptions['selectedWirdText'] ?? '').toString().trim();
        final target = _safeInt(
          tabOptions['wirdTargetCount'],
          cfg.wirdTargetCount,
          1,
          10000,
        );
        final existingState = await ensureWirdCountdownInitialized();
        final remaining = _safeInt(
          tabOptions['wirdRemainingCount'],
          existingState.remainingCount,
          0,
          target,
        );
        final selectedText =
            configuredText.isNotEmpty ? configuredText : existingState.text;
        final wirdState = existingState.copyWith(
          text: selectedText,
          targetCount: target,
          remainingCount:
              selectedText == existingState.text ? remaining : target,
          updatedAt: DateTime.now(),
        );
        if (wirdState.text != existingState.text ||
            wirdState.targetCount != existingState.targetCount ||
            wirdState.remainingCount != existingState.remainingCount) {
          await _persistAndPublishWirdState(
            wirdState,
            showCountdownNotif: false,
          );
        }
        final tz.TZDateTime wirdTime =
            _nextInstanceOfTime(cfg.wirdHour, cfg.wirdMinute);
        final body =
            '${wirdState.text}\nالمتبقي: ${wirdState.remainingCount} من ${wirdState.targetCount}';
        bool floatingScheduled = false;
        try {
          floatingScheduled = await _overlayChannel.invokeMethod<bool>(
                'scheduleDailyWirdOverlay',
                <String, dynamic>{
                  'hour': cfg.wirdHour,
                  'minute': cfg.wirdMinute,
                  'body': body,
                  'shapeIndex': _safeInt(tabOptions['shapeIndex'], 0, 0, 4),
                  'placement':
                      (tabOptions['placement'] ?? 'أعلى الشاشة').toString(),
                  'colorName': (tabOptions['colorName'] ?? 'ذهبي').toString(),
                  'iconShapeName':
                      (tabOptions['iconShapeName'] ?? 'هلال').toString(),
                  'decoration': tabOptions['notifDecoration'] == true,
                  'scale': computeBalancedAlertScale(
                    _safeDouble(tabOptions['notifSizeScale'], 0.72, 0.1, 1.0),
                  ),
                  'durationSeconds': _safeInt(
                    tabOptions['wirdDisplaySeconds'],
                    12,
                    3,
                    300,
                  ),
                },
              ) ==
              true;
        } catch (_) {}

        if (!floatingScheduled) {
          const AndroidNotificationDetails wirdDetails =
              AndroidNotificationDetails(
            _wirdChannelId,
            'الورد اليومي',
            channelDescription: 'اشعارات الورد اليومي',
            importance: Importance.high,
            priority: Priority.high,
            autoCancel: true,
          );
          try {
            await _plugin.zonedSchedule(
              _wirdScheduledId,
              'ورد اليوم',
              body,
              wirdTime,
              const NotificationDetails(android: wirdDetails),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
              matchDateTimeComponents: DateTimeComponents.time,
              payload: 'route:/wird',
            );
          } catch (_) {}
        }
      }

      if (cfg.periodicNotifications) {
        final int stepMinutes = cfg.intervalMinutes.clamp(1, 240);
        final tz.TZDateTime baseNow = tz.TZDateTime.now(tz.local);
        const AndroidNotificationDetails periodicDetails =
            AndroidNotificationDetails(
          _periodicChannelId,
          'الاشعارات',
          channelDescription: 'اشعارات الاذكار',
          importance: Importance.high,
          priority: Priority.high,
          autoCancel: true,
        );
        for (int i = 0; i < 16; i++) {
          final String periodicText = await getNextMyNotificationDhikr();
          final tz.TZDateTime scheduledAt =
              baseNow.add(Duration(minutes: stepMinutes * (i + 1)));
          try {
            await _plugin.zonedSchedule(
              _periodicBaseId + i,
              periodicText,
              '',
              scheduledAt,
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
