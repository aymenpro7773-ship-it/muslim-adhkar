
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';

class DailyActivityRecord {
  final String dateKey;
  final int tasbihCount;
  final int storiesRead;
  final int adhkarCompleted;
  final int wirdCompleted;

  const DailyActivityRecord({
    required this.dateKey,
    this.tasbihCount = 0,
    this.storiesRead = 0,
    this.adhkarCompleted = 0,
    this.wirdCompleted = 0,
  });

  DailyActivityRecord copyWith({
    String? dateKey,
    int? tasbihCount,
    int? storiesRead,
    int? adhkarCompleted,
    int? wirdCompleted,
  }) {
    return DailyActivityRecord(
      dateKey: dateKey ?? this.dateKey,
      tasbihCount: tasbihCount ?? this.tasbihCount,
      storiesRead: storiesRead ?? this.storiesRead,
      adhkarCompleted: adhkarCompleted ?? this.adhkarCompleted,
      wirdCompleted: wirdCompleted ?? this.wirdCompleted,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'dateKey': dateKey,
      'tasbihCount': tasbihCount,
      'storiesRead': storiesRead,
      'adhkarCompleted': adhkarCompleted,
      'wirdCompleted': wirdCompleted,
    };
  }

  factory DailyActivityRecord.fromMap(Map<dynamic, dynamic> map) {
    return DailyActivityRecord(
      dateKey: (map['dateKey'] ?? '').toString(),
      tasbihCount: (map['tasbihCount'] as num?)?.toInt() ?? 0,
      storiesRead: (map['storiesRead'] as num?)?.toInt() ?? 0,
      adhkarCompleted: (map['adhkarCompleted'] as num?)?.toInt() ?? 0,
      wirdCompleted: (map['wirdCompleted'] as num?)?.toInt() ?? 0,
    );
  }
}

class CompassMotionState {
  final double rawHeadingDeg;
  final double qiblaBearingDeg;
  final double needleAngleDeg;
  final double tiltDeg;
  final String statusMessage;

  const CompassMotionState({
    required this.rawHeadingDeg,
    required this.qiblaBearingDeg,
    required this.needleAngleDeg,
    this.tiltDeg = 0.0,
    this.statusMessage = 'يتم تحديد اتجاه القبلة تلقائياً',
  });
}

class AzkariHubService {
  static const String _tasbihCountKey = 'azkari_tasbih_count_v1';
  static const String _tasbihPhraseKey = 'azkari_tasbih_phrase_v1';
  static const String _historyKey = 'azkari_daily_history_v1';
  static const String _prayerTimesKey = 'azkari_prayer_times_v1';

  // قناة الربط مع نظام الأذان في Android
  static const MethodChannel _adhanChannel =
      MethodChannel('muslim_adhkar/adhan_channel');

  // أسماء الصلوات المعتمدة في الجدولة
  static const List<String> _fivePrayerNames = <String>[
    'الفجر',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
  ];

  // إحداثيات الكعبة المشرفة
  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  // إحداثيات المستخدم
  static double _userLat = 21.4225;
  static double _userLng = 39.8262;
  static bool _hasRealLocation = false;

  static double _lastAccelX = 0.0;
  static double _lastAccelY = 0.0;
  static double _lastAccelZ = 9.8;

  static CompassMotionState _latestCompassState = const CompassMotionState(
    rawHeadingDeg: 0,
    qiblaBearingDeg: 0,
    needleAngleDeg: 0,
  );

  static final StreamController<CompassMotionState> _compassController =
      StreamController<CompassMotionState>.broadcast();

  static final StreamController<List<DailyActivityRecord>> _historyController =
      StreamController<List<DailyActivityRecord>>.broadcast();

  static Stream<CompassMotionState> get compassStream =>
      _compassController.stream;

  static Stream<List<DailyActivityRecord>> get historyStream =>
      _historyController.stream;

  static CompassMotionState get currentCompassState => _latestCompassState;

  static bool get hasRealLocation => _hasRealLocation;

  static String _todayKey() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // ==================== الموقع والقبلة ====================

  static void setUserLocation({
    required double latitude,
    required double longitude,
  }) {
    _userLat = latitude;
    _userLng = longitude;
    _hasRealLocation = true;

    updateCompassWithPhoneMotion(
      headingDegrees: _latestCompassState.rawHeadingDeg,
      accelX: _lastAccelX,
      accelY: _lastAccelY,
      accelZ: _lastAccelZ,
    );
  }

  static double calculateQiblaBearing({
    required double latitude,
    required double longitude,
  }) {
    final double phi1 = latitude * math.pi / 180.0;
    final double phi2 = _kaabaLat * math.pi / 180.0;
    final double deltaLambda = (_kaabaLng - longitude) * math.pi / 180.0;

    final double y = math.sin(deltaLambda) * math.cos(phi2);
    final double x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);

    final double bearing = (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
    return bearing;
  }

  static CompassMotionState updateCompassWithPhoneMotion({
    required double headingDegrees,
    double accelX = 0.0,
    double accelY = 0.0,
    double accelZ = 9.8,
  }) {
    _lastAccelX = accelX;
    _lastAccelY = accelY;
    _lastAccelZ = accelZ;

    final double normalizedHeading = (headingDegrees % 360.0 + 360.0) % 360.0;
    final double qibla = calculateQiblaBearing(
      latitude: _userLat,
      longitude: _userLng,
    );

    final double gNorm = math.sqrt(
      accelX * accelX + accelY * accelY + accelZ * accelZ,
    );

    double tilt = 0.0;
    if (gNorm > 0.001) {
      final double cosTilt = (accelZ.abs() / gNorm).clamp(-1.0, 1.0);
      tilt = math.acos(cosTilt) * 180.0 / math.pi;
    }

    final double needle = (qibla - normalizedHeading + 360.0) % 360.0;
    final bool aligned = needle <= 5.0 || needle >= 355.0;

    String status;
    if (!_hasRealLocation) {
      status = 'جارٍ التقاط موقع الهاتف تلقائياً لتحديد القبلة...';
    } else if (aligned) {
      status = 'أنت الآن باتجاه القبلة مباشرة بإذن الله';
    } else {
      status = 'حرّك الهاتف حتى يشير السهم إلى الأعلى نحو القبلة';
    }

    _latestCompassState = CompassMotionState(
      rawHeadingDeg: normalizedHeading,
      qiblaBearingDeg: qibla,
      needleAngleDeg: needle,
      tiltDeg: tilt,
      statusMessage: status,
    );

    if (!_compassController.isClosed) {
      _compassController.add(_latestCompassState);
    }

    return _latestCompassState;
  }

  // ==================== المسبحة الإلكترونية ====================

  static Future<int> getTasbihCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_tasbihCountKey) ?? 0;
  }

  static Future<String> getTasbihPhrase() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tasbihPhraseKey) ?? 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';
  }

  static Future<void> setTasbihPhrase(String phrase) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tasbihPhraseKey, phrase);
  }

  static Future<int> incrementTasbih({String? phrase}) async {
    final prefs = await SharedPreferences.getInstance();

    if (phrase != null && phrase.trim().isNotEmpty) {
      await prefs.setString(_tasbihPhraseKey, phrase.trim());
    }

    final next = (prefs.getInt(_tasbihCountKey) ?? 0) + 1;
    await prefs.setInt(_tasbihCountKey, next);
    await recordDailyActivity(tasbihDelta: 1);
    return next;
  }

  static Future<void> resetTasbih() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_tasbihCountKey, 0);
  }

  // ==================== السجل اليومي والإحصائيات ====================

  static Future<List<DailyActivityRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);

    if (raw == null || raw.isEmpty) {
      final initial = <DailyActivityRecord>[
        DailyActivityRecord(dateKey: _todayKey()),
      ];
      await _saveHistory(initial, prefs: prefs);
      return initial;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final records = decoded
            .whereType()
            .map((item) => DailyActivityRecord.fromMap(item))
            .toList();

        if (records.isEmpty) {
          final fallback = <DailyActivityRecord>[
            DailyActivityRecord(dateKey: _todayKey()),
          ];
          await _saveHistory(fallback, prefs: prefs);
          return fallback;
        }

        return records;
      }
    } catch (_) {}

    final fallback = <DailyActivityRecord>[
      DailyActivityRecord(dateKey: _todayKey()),
    ];
    await _saveHistory(fallback, prefs: prefs);
    return fallback;
  }

  static Future<void> _saveHistory(
    List<DailyActivityRecord> list, {
    SharedPreferences? prefs,
  }) async {
    final sp = prefs ?? await SharedPreferences.getInstance();
    final encoded = jsonEncode(list.map((e) => e.toMap()).toList());
    await sp.setString(_historyKey, encoded);

    if (!_historyController.isClosed) {
      _historyController.add(List<DailyActivityRecord>.unmodifiable(list));
    }
  }

  static Future<DailyActivityRecord> getTodayRecord() async {
    final list = await loadHistory();
    final today = _todayKey();
    return list.firstWhere(
      (r) => r.dateKey == today,
      orElse: () => DailyActivityRecord(dateKey: today),
    );
  }

  static Future<void> recordDailyActivity({
    int tasbihDelta = 0,
    int storiesDelta = 0,
    int adhkarDelta = 0,
    int wirdDelta = 0,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final list = List<DailyActivityRecord>.from(await loadHistory());
    final today = _todayKey();
    final idx = list.indexWhere((r) => r.dateKey == today);

    if (idx >= 0) {
      final existing = list[idx];
      list[idx] = existing.copyWith(
        tasbihCount: math.max(0, existing.tasbihCount + tasbihDelta),
        storiesRead: math.max(0, existing.storiesRead + storiesDelta),
        adhkarCompleted: math.max(0, existing.adhkarCompleted + adhkarDelta),
        wirdCompleted: math.max(0, existing.wirdCompleted + wirdDelta),
      );
    } else {
      list.insert(
        0,
        DailyActivityRecord(
          dateKey: today,
          tasbihCount: math.max(0, tasbihDelta),
          storiesRead: math.max(0, storiesDelta),
          adhkarCompleted: math.max(0, adhkarDelta),
          wirdCompleted: math.max(0, wirdDelta),
        ),
      );
    }

    await _saveHistory(list, prefs: prefs);
  }

  static Future<void> recordStoryRead({int delta = 1}) async {
    await recordDailyActivity(storiesDelta: delta);
  }

  static Future<void> recordDhikrCompleted({int delta = 1}) async {
    await recordDailyActivity(adhkarDelta: delta);
  }

  static Future<void> recordWirdCompleted({int delta = 1}) async {
    await recordDailyActivity(wirdDelta: delta);
  }

  static Future> getTodayStats() async {
    final rec = await getTodayRecord();
    return <String, int>{
      'adhkarCompleted': rec.adhkarCompleted,
      'tasbihCount': rec.tasbihCount,
      'wirdCompleted': rec.wirdCompleted,
      'storiesRead': rec.storiesRead,
    };
  }

  static Future> getTotalStats() async {
    final list = await loadHistory();

    int totalTasbih = 0;
    int totalStories = 0;
    int totalAdhkar = 0;
    int totalWird = 0;

    for (final DailyActivityRecord rec in list) {
      totalTasbih += rec.tasbihCount;
      totalStories += rec.storiesRead;
      totalAdhkar += rec.adhkarCompleted;
      totalWird += rec.wirdCompleted;
    }

    return <String, int>{
      'adhkarCompleted': totalAdhkar,
      'tasbihCount': totalTasbih,
      'wirdCompleted': totalWird,
      'storiesRead': totalStories,
      'activeDays': list.isEmpty ? 1 : list.length,
    };
  }

  // ==================== أوقات الصلوات الخمس ====================

  static Map<String, TimeOfDay> defaultPrayerTimesForToday() {
    return const <String, TimeOfDay>{
      'الفجر': TimeOfDay(hour: 4, minute: 45),
      'الظهر': TimeOfDay(hour: 12, minute: 15),
      'العصر': TimeOfDay(hour: 15, minute: 35),
      'المغرب': TimeOfDay(hour: 18, minute: 10),
      'العشاء': TimeOfDay(hour: 19, minute: 35),
    };
  }

  static Future> loadPrayerTimes() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prayerTimesKey);
    final defaults = Map<String, TimeOfDay>.from(defaultPrayerTimesForToday());

    if (raw == null || raw.isEmpty) {
      return defaults;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        decoded.forEach((key, value) {
          if (value is String && value.contains(':')) {
            final parts = value.split(':');
            final h = int.tryParse(parts[0]);
            final m = int.tryParse(parts[1]);
            if (h != null &&
                m != null &&
                h >= 0 &&
                h <= 23 &&
                m >= 0 &&
                m <= 59) {
              defaults[key.toString()] = TimeOfDay(hour: h, minute: m);
            }
          }
        });
      }
    } catch (_) {}

    return defaults;
  }

  static Future<void> savePrayerTimes(Map<String, TimeOfDay> times) async {
    final prefs = await SharedPreferences.getInstance();
    final serialized = <String, String>{};
    times.forEach((name, tod) {
      serialized[name] =
          '${tod.hour.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')}';
    });
    await prefs.setString(_prayerTimesKey, jsonEncode(serialized));
  }

  // ==================== ربط جدولة الأذان مع Android ====================

  static Future<bool> scheduleNativeAdhan(
    Map<String, TimeOfDay> times,
  ) async {
    if (!_hasRealLocation) {
      debugPrint('Adhan: لم يتم تحديد موقع حقيقي، لم تتم الجدولة.');
      return false;
    }

    final prayers = >[];

    for (final name in _fivePrayerNames) {
      final time = times[name];
      if (time == null) {
        debugPrint('Adhan: وقت صلاة $name غير موجود.');
        return false;
      }

      prayers.add(<String, dynamic>{
        'name': name,
        'hour': time.hour,
        'minute': time.minute,
      });
    }

    try {
      final result = await _adhanChannel.invokeMethod<bool>(
        'schedulePrayerTimes',
        <String, dynamic>{
          'prayers': prayers,
        },
      );

      debugPrint('Adhan: نتيجة جدولة الصلوات: $result');
      return result == true;
    } on PlatformException catch (e) {
      debugPrint('Adhan scheduling error: ${e.code} - ${e.message}');
      return false;
    } on MissingPluginException catch (e) {
      debugPrint('Adhan channel not found: $e');
      return false;
    } catch (e) {
      debugPrint('Adhan scheduling unexpected error: $e');
      return false;
    }
  }

  static Future<void> cancelNativeAdhan() async {
    try {
      await _adhanChannel.invokeMethod<void>('cancelPrayerTimes');
    } catch (e) {
      debugPrint('Adhan cancel error: $e');
    }
  }

  // ==================== مزامنة مواقيت الصلاة ====================

  static Future<void> syncPrayerReminders({
    Map<String, TimeOfDay>? customTimes,
  }) async {
    final times = customTimes ?? await loadPrayerTimes();
    await savePrayerTimes(times);

    if (customTimes != null && _hasRealLocation) {
      await scheduleNativeAdhan(times);
    }

    final cfg = await NotificationService.getSettingsConfig();
    if (!cfg.prayerTimesReminderEnabled) {
      return;
    }

    await NotificationService.scheduleDailyPrayers(
      prayerTimes: times,
      minutesBefore: cfg.prayerReminderMinutesBefore,
    );
  }
}
