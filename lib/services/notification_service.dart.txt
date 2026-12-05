import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../data/adhkar/adhkar_my_notifications.dart';
import '../data/adhkar/wird_items.dart';

/// نوع قالب الإشعار والبطاقة العلوية (إزالة النمط الأسود القديم)
enum NotificationStylePreset {
  feminineFloral, // بناتي: وردي ناعم / لافندر / زخارف أزهار وهلال
  masculineRoyal, // رجالي: زمرّدي داكن / ذهبي ملكي / زخارف هندسية إسلامية
}

/// موضع ظهور بطاقة الإشعار / التنبيه فوق التطبيقات
enum OverlayAnchorPosition {
  top,
  center,
  bottom,
}

/// المحاذاة الجانبية للبطاقة
enum OverlaySideAlignment {
  right,
  center,
  left,
}

/// حجم بطاقة الإشعار / التنبيه
enum OverlayCardSize {
  compact,
  standard,
  large,
}

/// حالة عداد الورد التنازلي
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
    final int rem = (int.tryParse((json['remainingCount'] ?? target).toString()) ??
            target)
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

/// إعدادات الشكل واللون والزخارف والمكان والحجم
class NotificationAppearanceConfig {
  final NotificationStylePreset stylePreset;
  final OverlayAnchorPosition anchorPosition;
  final OverlaySideAlignment sideAlignment;
  final OverlayCardSize cardSize;
  final bool showOrnaments;
  final bool showAboveApps;

  const NotificationAppearanceConfig({
    this.stylePreset = NotificationStylePreset.masculineRoyal,
    this.anchorPosition = OverlayAnchorPosition.top,
    this.sideAlignment = OverlaySideAlignment.center,
    this.cardSize = OverlayCardSize.standard,
    this.showOrnaments = true,
    this.showAboveApps = true,
  });

  NotificationAppearanceConfig copyWith({
    NotificationStylePreset? stylePreset,
    OverlayAnchorPosition? anchorPosition,
    OverlaySideAlignment? sideAlignment,
    OverlayCardSize? cardSize,
    bool? showOrnaments,
    bool? showAboveApps,
  }) {
    return NotificationAppearanceConfig(
      stylePreset: stylePreset ?? this.stylePreset,
      anchorPosition: anchorPosition ?? this.anchorPosition,
      sideAlignment: sideAlignment ?? this.sideAlignment,
      cardSize: cardSize ?? this.cardSize,
      showOrnaments: showOrnaments ?? this.showOrnaments,
      showAboveApps: showAboveApps ?? this.showAboveApps,
    );
  }
}

/// لوحة الألوان والزخارف المستمدة من القالب المختار (بدون اللون الأسود القاتم)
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

  static NotificationPalette fromPreset(NotificationStylePreset preset) {
    switch (preset) {
      case NotificationStylePreset.feminineFloral:
        return const NotificationPalette(
          primaryColor: Color(0xFFD85A8A), // وردي ناعم أنثوي
          secondaryColor: Color(0xFF9D72C8), // لافندر هادئ
          surfaceStart: Color(0xFFFFF5F8), // أبيض وردي دافئ (ليس أسود)
          surfaceEnd: Color(0xFFF7EEFF), // بنفسجي فاتح جداً
          borderColor: Color(0xFFE9A8C2),
          textColor: Color(0xFF3B1E2E),
          mutedTextColor: Color(0xFF7A4B63),
          badgeBg: Color(0xFFFCE4EE),
          badgeText: Color(0xFFB83B6B),
          ornamentGlyph: '✿ ❀ ✿',
          styleLabel: 'بناتي — ألوان وردية وزخارف ناعمة',
        );
      case NotificationStylePreset.masculineRoyal:
        return const NotificationPalette(
          primaryColor: Color(0xFF1B5E4A), // أخضر زمرّدي وقور
          secondaryColor: Color(0xFFC59B27), // ذهبي دافئ
          surfaceStart: Color(0xFFF4F9F6), // كريمي زمردي فاتح (ليس أسود)
          surfaceEnd: Color(0xFFFAF5E6), // ذهبي عاجي ناعم
          borderColor: Color(0xFFD5BE78),
          textColor: Color(0xFF132A22),
          mutedTextColor: Color(0xFF426356),
          badgeBg: Color(0xFFE3F1EB),
          badgeText: Color(0xFF144E3D),
          ornamentGlyph: '❖ ✦ ❖',
          styleLabel: 'رجالي — ألوان زمردية وذهبية وزخارف هندسية',
        );
    }
  }
}

/// بيانات التنبيه الفوري / العائم المعروض للمستخدم
class ActiveDhikrAlert {
  final String id;
  final String routeTarget; // '/morning' أو '/evening' أو '/wird' أو '/my_adhkar'
  final String categoryTitle;
  final String title;
  final String body;
  final int? remainingWird;
  final int? targetWird;
  final bool allowLater;

  const ActiveDhikrAlert({
    required this.id,
    required this.routeTarget,
    required this.categoryTitle,
    required this.title,
    required this.body,
    this.remainingWird,
    this.targetWird,
    this.allowLater = false,
  });
}

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  // معرفات القنوات والإشعارات
  static const String _periodChannelId = 'azkari_period_channel_v2';
  static const String _wirdChannelId = 'azkari_wird_channel_v2';
  static const String _periodicChannelId = 'azkari_periodic_channel_v2';
  static const String _launcherChannelId = 'azkari_launcher_channel_v2';

  static const int _morningId = 101;
  static const int _eveningId = 102;
  static const int _wirdScheduledId = 150;
  static const int _wirdCountdownNotifId = 151;
  static const int _persistentLauncherId = 200;
  static const int _periodicBaseId = 300;
  static const int _testNotifId = 999;

  // مفاتيح التخزين في SharedPreferences
  static const String _wirdStateKey = 'wird_countdown_state_v2';
  static const String _wirdHourKey = 'wirdReminderHour';
  static const String _wirdMinuteKey = 'wirdReminderMinute';
  static const String _wirdEnabledKey = 'wirdNotificationsEnabled';
  static const String _stylePresetKey = 'notificationStylePreset';
  static const String _anchorPosKey = 'overlayAnchorPosition';
  static const String _sideAlignKey = 'overlaySideAlignment';
  static const String _cardSizeKey = 'overlayCardSize';
  static const String _showOrnamentsKey = 'overlayShowOrnaments';
  static const String _showAboveAppsKey = 'overlayShowAboveApps';
  static const String _customAdhkarKey = 'modular_custom_adhkar_v2';
  static const String _customWirdKey = 'modular_custom_wird_v2';

  // مستمعو الواجهة التفاعلية للتنقل عند النقر والتحديث الفوري للورد والقالب
  static final StreamController<ActiveDhikrAlert?> _alertStreamController =
      StreamController<ActiveDhikrAlert?>.broadcast();
  static final StreamController<String> _navigationStreamController =
      StreamController<String>.broadcast();
  static final StreamController<WirdCountdownState> _wirdStreamController =
      StreamController<WirdCountdownState>.broadcast();
  static final StreamController<NotificationAppearanceConfig>
      _appearanceStreamController =
      StreamController<NotificationAppearanceConfig>.broadcast();

  static Stream<ActiveDhikrAlert?> get activeAlertStream =>
      _alertStreamController.stream;
  static Stream<String> get navigationStream => _navigationStreamController.stream;
  static Stream<WirdCountdownState> get wirdStateStream =>
      _wirdStreamController.stream;
  static Stream<NotificationAppearanceConfig> get appearanceStream =>
      _appearanceStreamController.stream;

  static void Function(String routeName)? onNavigateToRoute;
  static ActiveDhikrAlert? _currentAlert;
  static ActiveDhikrAlert? get currentAlert => _currentAlert;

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
            'أذكاري والإشعارات الدورية',
            description: 'تذكير دوري من قائمة أذكاري المخصصة',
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
      NotificationResponse response) {
    // يُعالج عند إعادة فتح التطبيق أو استلام التفاعل
  }

  static void _handleNotificationResponse(NotificationResponse response) {
    final String payload = response.payload ?? '';
    if (payload == 'later_wird') {
      snoozeWirdReminder(minutes: 15);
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
  }

  static void dismissCurrentAlert() {
    _currentAlert = null;
    _alertStreamController.add(null);
  }

  /// إظهار بطاقة تنبيه ملوّنة ومزخرفة (بدون اللون الأسود)
  static void triggerStyledAlert(ActiveDhikrAlert alert) {
    _currentAlert = alert;
    _alertStreamController.add(alert);
  }

  // ---------------------------------------------------------------------------
  // 1) إعدادات القالب واللون والزخارف والمكان والجانب والحجم
  // ---------------------------------------------------------------------------
  static Future<NotificationAppearanceConfig> getAppearanceConfig() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String presetStr =
        prefs.getString(_stylePresetKey) ?? NotificationStylePreset.masculineRoyal.name;
    final String anchorStr =
        prefs.getString(_anchorPosKey) ?? OverlayAnchorPosition.top.name;
    final String sideStr =
        prefs.getString(_sideAlignKey) ?? OverlaySideAlignment.center.name;
    final String sizeStr =
        prefs.getString(_cardSizeKey) ?? OverlayCardSize.standard.name;

    return NotificationAppearanceConfig(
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
      showOrnaments: prefs.getBool(_showOrnamentsKey) ?? true,
      showAboveApps: prefs.getBool(_showAboveAppsKey) ?? true,
    );
  }

  static Future<void> saveAppearanceConfig(
      NotificationAppearanceConfig config) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_stylePresetKey, config.stylePreset.name);
    await prefs.setString(_anchorPosKey, config.anchorPosition.name);
    await prefs.setString(_sideAlignKey, config.sideAlignment.name);
    await prefs.setString(_cardSizeKey, config.cardSize.name);
    await prefs.setBool(_showOrnamentsKey, config.showOrnaments);
    await prefs.setBool(_showAboveAppsKey, config.showAboveApps);
    _appearanceStreamController.add(config);
  }

  // ---------------------------------------------------------------------------
  // 2) إدارة الورد اليومي والعد التنازلي مع كل نقرة + وقت محدد + خيار «لاحقاً»
  // ---------------------------------------------------------------------------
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
          '${state.text}
$statusLine',
          const NotificationDetails(android: details),
          payload: 'route:/wird',
        );
      } catch (_) {}
    }
  }

  /// نقرة واحدة على الورد -> ينقص العداد تنازلياً بمقدار 1 ويحدّث الإشعار والبطاقة
  static Future<WirdCountdownState> decrementWirdOnTap({
    bool openAlertCard = false,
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
      triggerStyledAlert(
        ActiveDhikrAlert(
          id: 'wird_tap_${DateTime.now().millisecondsSinceEpoch}',
          routeTarget: '/wird',
          categoryTitle: 'وِرْدِي الْيَوْمِي',
          title: updated.title,
          body: updated.text,
          remainingWird: updated.remainingCount,
          targetWird: updated.targetCount,
          allowLater: true,
        ),
      );
    }

    return updated;
  }

  /// إعادة ضبط عداد الورد التنازلي إلى العدد الكامل
  static Future<WirdCountdownState> resetWirdCountdown() async {
    final WirdCountdownState current = await ensureWirdCountdownInitialized();
    final WirdCountdownState resetState = current.copyWith(
      remainingCount: current.targetCount,
      updatedAt: DateTime.now(),
    );
    await _persistAndPublishWirdState(resetState, showCountdownNotif: true);
    return resetState;
  }

  /// اختيار ورد محدد من القائمة أو المضاف يدوياً ليكون الورد النشط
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

  /// تأجيل إشعار الورد عند اختيار «لاحقاً»
  static Future<void> snoozeWirdReminder({int minutes = 15}) async {
    if (!_initialized) {
      await init();
    }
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
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'route:/wird',
      );
    } catch (_) {}
  }

  /// عرض تنبيه الورد فوراً مع رقم العد التنازلي وخيار «لاحقاً» وفتح شاشة الورد عند النقر
  static Future<void> showWirdAlertNow({bool showSystemNotif = true}) async {
    if (!_initialized) {
      await init();
    }
    final WirdCountdownState state = await ensureWirdCountdownInitialized();

    triggerStyledAlert(
      ActiveDhikrAlert(
        id: 'wird_alert_${DateTime.now().millisecondsSinceEpoch}',
        routeTarget: '/wird',
        categoryTitle: 'وِرْدِي الْيَوْمِي',
        title: '${state.title} • متبقي ${state.remainingCount}',
        body: state.text,
        remainingWird: state.remainingCount,
        targetWird: state.targetCount,
        allowLater: true,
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
        '${state.text}
(المتبقي: ${state.remainingCount} — اختر «لاحقاً» للتأجيل)',
        const NotificationDetails(android: details),
        payload: 'route:/wird',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 3) أذكار الصباح والمساء في وقتها + فتح الشاشة الخاصة بها عند النقر
  // ---------------------------------------------------------------------------
  static Future<void> showMorningAdhkarAlertNow({
    bool showSystemNotif = true,
  }) async {
    if (!_initialized) {
      await init();
    }
    const String title = 'أذكار الصباح';
    const String body =
        'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.';

    triggerStyledAlert(
      const ActiveDhikrAlert(
        id: 'morning_alert',
        routeTarget: '/morning',
        categoryTitle: 'أذكار الصباح',
        title: title,
        body: body,
        allowLater: true,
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
    if (!_initialized) {
      await init();
    }
    const String title = 'أذكار المساء';
    const String body =
        'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.';

    triggerStyledAlert(
      const ActiveDhikrAlert(
        id: 'evening_alert',
        routeTarget: '/evening',
        categoryTitle: 'أذكار المساء',
        title: title,
        body: body,
        allowLater: true,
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

  // ---------------------------------------------------------------------------
  // 4) مجمع الأذكار الدورية من قائمة «أذكاري» (بما فيها المضافة يدوياً)
  // ---------------------------------------------------------------------------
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
        : [
            'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ.',
            'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ.',
          ];
  }

  static Future<void> showImmediateTestNotification({
    String title = 'أذكار الصباح',
    String body = 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ',
    String routeTarget = '/morning',
  }) async {
    if (!_initialized) {
      await init();
    }

    triggerStyledAlert(
      ActiveDhikrAlert(
        id: 'test_alert',
        routeTarget: routeTarget,
        categoryTitle: title,
        title: title,
        body: body,
        allowLater: true,
      ),
    );

    const AndroidNotificationDetails details = AndroidNotificationDetails(
      _periodChannelId,
      'أذكار الصباح والمساء',
      channelDescription: 'تنبيهات أذكار الصباح والمساء في وقتها وفتحها مباشرة',
      importance: Importance.max,
      priority: Priority.max,
      styleInformation: BigTextStyleInformation(''),
    );

    await _plugin.show(
      _testNotifId,
      title,
      body,
      const NotificationDetails(android: details),
      payload: 'route:$routeTarget',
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

  static Future<void> rescheduleAll() async {
    if (!_initialized) {
      await init();
      return;
    }

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final bool generalEnabled = prefs.getBool('generalNotifications') ?? true;
    final bool morningEnabled = prefs.getBool('morningNotifications') ?? true;
    final bool eveningEnabled = prefs.getBool('eveningNotifications') ?? true;
    final bool wirdEnabled = prefs.getBool(_wirdEnabledKey) ?? true;
    final bool periodicEnabled = prefs.getBool('periodicNotifications') ?? true;
    final bool backgroundEnabled = prefs.getBool('backgroundWorkEnabled') ?? true;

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

    // جدولة أذكار الصباح في وقتها المحدد مع فتح شاشتها عند النقر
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

    // جدولة أذكار المساء في وقتها المحدد مع فتح شاشتها عند النقر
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

    // جدولة إشعار الورد اليومي في الوقت المحدد مع خيار «لاحقاً»
    if (wirdEnabled) {
      final WirdCountdownState wirdState = await ensureWirdCountdownInitialized();
      final tz.TZDateTime wirdDate = _nextInstanceOfTime(wirdHour, wirdMinute);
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

    // جدولة الأذكار الدورية من قائمة «أذكاري» والمضاف يدوياً
    if (periodicEnabled) {
      final List<String> pool = await _loadMyAdhkarPool();
      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      const AndroidNotificationDetails periodicDetails =
          AndroidNotificationDetails(
        _periodicChannelId,
        'أذكاري والإشعارات الدورية',
        channelDescription: 'تذكير دوري من قائمة أذكاري المخصصة',
        importance: Importance.high,
        priority: Priority.high,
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
            payload: 'route:/my_adhkar',
          );
        } catch (_) {}
      }
    }
  }
}

/// ويدجت بطاقة التنبيه العلوية / العائمة الملوّنة والمزخرفة (بديل البانر الأسود القديم)
class StyledDhikrOverlayBanner extends StatelessWidget {
  final ActiveDhikrAlert alert;
  final NotificationAppearanceConfig config;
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
    final palette = NotificationPalette.fromPreset(config.stylePreset);

    final AlignmentGeometry alignment = switch ((config.anchorPosition, config.sideAlignment)) {
      (OverlayAnchorPosition.top, OverlaySideAlignment.right) => Alignment.topRight,
      (OverlayAnchorPosition.top, OverlaySideAlignment.left) => Alignment.topLeft,
      (OverlayAnchorPosition.top, OverlaySideAlignment.center) => Alignment.topCenter,
      (OverlayAnchorPosition.center, OverlaySideAlignment.right) => Alignment.centerRight,
      (OverlayAnchorPosition.center, OverlaySideAlignment.left) => Alignment.centerLeft,
      (OverlayAnchorPosition.center, OverlaySideAlignment.center) => Alignment.center,
      (OverlayAnchorPosition.bottom, OverlaySideAlignment.right) => Alignment.bottomRight,
      (OverlayAnchorPosition.bottom, OverlaySideAlignment.left) => Alignment.bottomLeft,
      (OverlayAnchorPosition.bottom, OverlaySideAlignment.center) => Alignment.bottomCenter,
    };

    final double maxWidth = switch (config.cardSize) {
      OverlayCardSize.compact => 310,
      OverlayCardSize.standard => 370,
      OverlayCardSize.large => 430,
    };

    final double paddingVal = switch (config.cardSize) {
      OverlayCardSize.compact => 12,
      OverlayCardSize.standard => 16,
      OverlayCardSize.large => 20,
    };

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
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: palette.borderColor, width: 1.6),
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
                              color: palette.secondaryColor,
                              fontSize: 13,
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
                                color: palette.badgeText,
                                fontSize: 11.5,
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
                      onTap: onOpenTarget,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.title,
                            style: TextStyle(
                              color: palette.primaryColor,
                              fontSize: config.cardSize == OverlayCardSize.large
                                  ? 17
                                  : 15,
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
                              color: palette.textColor,
                              fontSize: config.cardSize == OverlayCardSize.large
                                  ? 15
                                  : 13.5,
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
                                color: palette.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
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
                              label: const Text(
                                'تسبيحة (-1)',
                                style: TextStyle(fontSize: 12),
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
                                color: palette.secondaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        const SizedBox(width: 6),
                        FilledButton(
                          onPressed: onOpenTarget,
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
                          child: const Text(
                            'فتح الصفحة',
                            style: TextStyle(fontSize: 12.5),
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
