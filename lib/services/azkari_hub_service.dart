import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    final rawTasbih = map['tasbihCount'];
    final rawStories = map['storiesRead'];
    final rawAdhkar = map['adhkarCompleted'];
    final rawWird = map['wirdCompleted'];
    return DailyActivityRecord(
      dateKey: (map['dateKey'] ?? '').toString(),
      tasbihCount: rawTasbih is num ? rawTasbih.toInt() : 0,
      storiesRead: rawStories is num ? rawStories.toInt() : 0,
      adhkarCompleted: rawAdhkar is num ? rawAdhkar.toInt() : 0,
      wirdCompleted: rawWird is num ? rawWird.toInt() : 0,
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
  static const String _locationKey = 'azkari_user_location_v1';

  static const MethodChannel _adhanChannel =
      MethodChannel('muslim_adhkar/adhan_channel');

  static const List<String> _fivePrayerNames = <String>[
    'الفجر',
    'الظهر',
    'العصر',
    'المغرب',
    'العشاء',
  ];

  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  static double _userLat = 13.9667;
  static double _userLng = 44.1833;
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

  static double get userLatitude => _userLat;

  static double get userLongitude => _userLng;

  static String _todayKey() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static Future<void> setUserLocation({
    required double latitude,
    required double longitude,
  }) async {
    _userLat = latitude;
    _userLng = longitude;
    _hasRealLocation = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _locationKey,
        jsonEncode(<String, double>{
          'lat': latitude,
          'lng': longitude,
        }),
      );
    } catch (_) {}

    updateCompassWithPhoneMotion(
      headingDegrees: _latestCompassState.rawHeadingDeg,
      accelX: _lastAccelX,
      accelY: _lastAccelY,
      accelZ: _lastAccelZ,
    );
  }

  static Future<void> loadSavedLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_locationKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final lat = decoded['lat'];
        final lng = decoded['lng'];
        if (lat is num && lng is num) {
          _userLat = lat.toDouble();
          _userLng = lng.toDouble();
          _hasRealLocation = true;
        }
      }
    } catch (_) {}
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

    return (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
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
      final double cosTilt = (accelZ.abs() / gNorm).clamp(0.0, 1.0);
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

    final int next = (prefs.getInt(_tasbihCountKey) ?? 0) + 1;
    await prefs.setInt(_tasbihCountKey, next);
    await recordDailyActivity(tasbihDelta: 1);
    return next;
  }

  static Future<void> resetTasbih() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_tasbihCountKey, 0);
  }

  static Future<List<DailyActivityRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    final List<DailyActivityRecord> records = <DailyActivityRecord>[];

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              records.add(DailyActivityRecord.fromMap(item));
            }
          }
        }
      } catch (_) {}
    }

    if (records.isEmpty) {
      final initial = <DailyActivityRecord>[
        DailyActivityRecord(dateKey: _todayKey()),
      ];
      await _saveHistory(initial, prefs: prefs);
      return initial;
    }

    return records;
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
    for (final r in list) {
      if (r.dateKey == today) {
        return r;
      }
    }
    return DailyActivityRecord(dateKey: today);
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
    int foundIndex = -1;
    for (int i = 0; i < list.length; i++) {
      if (list[i].dateKey == today) {
        foundIndex = i;
        break;
      }
    }

    if (foundIndex >= 0) {
      final existing = list[foundIndex];
      list[foundIndex] = existing.copyWith(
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

    for (final rec in list) {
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

  static Map<String, TimeOfDay> calculatePrayerTimesForDate({
    required double latitude,
    required double longitude,
    DateTime? date,
    double? timeZoneOffsetHours,
  }) {
    final targetDate = date ?? DateTime.now();
    final double tzHours = timeZoneOffsetHours ??
        (targetDate.timeZoneOffset.inMinutes / 60.0);

    final startOfYear = DateTime(targetDate.year, 1, 1);
    final int dayOfYear = targetDate.difference(startOfYear).inDays + 1;

    double deg2rad(double deg) => deg * math.pi / 180.0;
    double rad2deg(double rad) => rad * 180.0 / math.pi;

    final double g = (2.0 * math.pi / 365.0) * (dayOfYear - 1);
    final double eqTime = 229.18 *
        (0.000075 +
            0.001868 * math.cos(g) -
            0.032077 * math.sin(g) -
            0.014615 * math.cos(2 * g) -
            0.040849 * math.sin(2 * g));

    final double decl = 0.006918 -
        0.399912 * math.cos(g) +
        0.070257 * math.sin(g) -
        0.006758 * math.cos(2 * g) +
        0.000907 * math.sin(2 * g) -
        0.002697 * math.cos(3 * g) +
        0.00148 * math.sin(3 * g);

    final double solarNoonMin =
        720.0 - 4.0 * longitude - eqTime + (tzHours * 60.0);

    double hourAngleMinutes(double zenithDeg) {
      final double latRad = deg2rad(latitude);
      final double cosH = (math.cos(deg2rad(zenithDeg)) -
              math.sin(latRad) * math.sin(decl)) /
          (math.cos(latRad) * math.cos(decl));
      final double clamped = cosH.clamp(-1.0, 1.0);
      return rad2deg(math.acos(clamped)) * 4.0;
    }

    final int fajrMin = (solarNoonMin - hourAngleMinutes(90.0 + 18.5)).round();
    final int dhuhrMin = solarNoonMin.round();

    final double latRad = deg2rad(latitude);
    final double tanAsr = 1.0 / (1.0 + math.tan((latRad - decl).abs()));
    final double asrAltRad = math.atan(tanAsr);
    final double cosAsrH = (math.sin(asrAltRad) -
            math.sin(latRad) * math.sin(decl)) /
        (math.cos(latRad) * math.cos(decl));
    final int asrMin =
        (solarNoonMin + rad2deg(math.acos(cosAsrH.clamp(-1.0, 1.0))) * 4.0)
            .round();

    final int maghribMin = (solarNoonMin + hourAngleMinutes(90.833)).round();
    final int ishaMin = maghribMin + 90;

    TimeOfDay toTimeOfDay(int mins) {
      final int normalized = ((mins % 1440) + 1440) % 1440;
      return TimeOfDay(hour: normalized ~/ 60, minute: normalized % 60);
    }

    return <String, TimeOfDay>{
      'الفجر': toTimeOfDay(fajrMin),
      'الظهر': toTimeOfDay(dhuhrMin),
      'العصر': toTimeOfDay(asrMin),
      'المغرب': toTimeOfDay(maghribMin),
      'العشاء': toTimeOfDay(ishaMin),
    };
  }

  static Map<String, TimeOfDay> defaultPrayerTimesForToday() {
    return calculatePrayerTimesForDate(
      latitude: _userLat,
      longitude: _userLng,
      date: DateTime.now(),
    );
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

  static Future<bool> scheduleNativeAdhan(
    Map<String, TimeOfDay> times,
  ) async {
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
          'latitude': _userLat,
          'longitude': _userLng,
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

  static Future<void> syncPrayerReminders({
    Map<String, TimeOfDay>? customTimes,
  }) async {
    final times = customTimes ?? await loadPrayerTimes();
    await savePrayerTimes(times);
    await scheduleNativeAdhan(times);
  }
}
