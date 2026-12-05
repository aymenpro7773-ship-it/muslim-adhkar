import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';
import '../data/stories_data.dart';
import '../main.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

class CleanArabicTypography {
  static TextStyle heading({
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double height = 1.35,
  }) {
    return GoogleFonts.tajawal(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle body({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1.65,
  }) {
    return GoogleFonts.tajawal(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle dhikr({
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double height = 1.9,
  }) {
    return GoogleFonts.amiri(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }
}

class AlafasyOfflineCacheService {
  static const String urlFatiha = 'https://server8.mp3quran.net/afs/001.mp3';
  static const String urlBaqarah = 'https://server8.mp3quran.net/afs/002.mp3';
  static const String urlAliImran = 'https://server8.mp3quran.net/afs/003.mp3';
  static const String urlTawbah = 'https://server8.mp3quran.net/afs/009.mp3';
  static const String urlYunus = 'https://server8.mp3quran.net/afs/010.mp3';
  static const String urlIsra = 'https://server8.mp3quran.net/afs/017.mp3';
  static const String urlKahf = 'https://server8.mp3quran.net/afs/018.mp3';
  static const String urlTaha = 'https://server8.mp3quran.net/afs/020.mp3';
  static const String urlShuara = 'https://server8.mp3quran.net/afs/026.mp3';
  static const String urlSajdah = 'https://server8.mp3quran.net/afs/032.mp3';
  static const String urlAhzab = 'https://server8.mp3quran.net/afs/033.mp3';
  static const String urlDukhan = 'https://server8.mp3quran.net/afs/044.mp3';
  static const String urlMulk = 'https://server8.mp3quran.net/afs/067.mp3';
  static const String urlIkhlas = 'https://server8.mp3quran.net/afs/112.mp3';
  static const String urlFalaq = 'https://server8.mp3quran.net/afs/113.mp3';
  static const String urlNas = 'https://server8.mp3quran.net/afs/114.mp3';

  static List<String> buildFallbackUrls(String primaryUrl) {
    final String clean =
        primaryUrl.trim().isNotEmpty ? primaryUrl.trim() : urlIkhlas;
    final List<String> candidates = [
      clean,
      clean.replaceFirst(
          'https://server8.mp3quran.net/afs/', 'https://server12.mp3quran.net/afs/'),
      clean.replaceFirst(
          'https://server8.mp3quran.net/afs/', 'https://server6.mp3quran.net/afs/'),
      urlIkhlas,
      urlFatiha,
    ];
    return candidates.where((u) => u.isNotEmpty).toSet().toList();
  }

  static String resolveAccurateAlafasyUrl({
    required String category,
    required String text,
    String fallbackUrl = urlIkhlas,
  }) {
    final String t = text;
    if (t.contains('الفاتحة') ||
        t.contains('الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ') ||
        t.contains('الحمد لله رب العالمين')) {
      return urlFatiha;
    }
    if (t.contains('الكرسي') ||
        t.contains('لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ') ||
        t.contains('لا تأخذه سنة ولا نوم')) {
      return urlBaqarah;
    }
    if (t.contains('خواتيم سورة البقرة') ||
        t.contains('آمَنَ الرَّسُولُ') ||
        t.contains('آمن الرسول')) {
      return urlBaqarah;
    }
    if (t.contains('التوبة') ||
        t.contains('وَيَشْفِ صُدُورَ قَوْمٍ مُؤْمِنِينَ') ||
        t.contains('ويشف صدور قوم مؤمنين')) {
      return urlTawbah;
    }
    if (t.contains('يونس') ||
        t.contains('إِنَّ اللَّهَ سَيُبْطِلُهُ') ||
        t.contains('إن الله سيبطله')) {
      return urlYunus;
    }
    if (t.contains('الإسراء') ||
        t.contains('وَنُنَزِّلُ مِنَ الْقُرْآنِ مَا هُوَ شِفَاءٌ') ||
        t.contains('وننزل من القرآن ما هو شفاء')) {
      return urlIsra;
    }
    if (t.contains('الكهف')) {
      return urlKahf;
    }
    if (t.contains('طه') ||
        t.contains('وَلَا يُفْلِحُ السَّاحِرُ حَيْثُ أَتَى') ||
        t.contains('ولا يفلح الساحر حيث أتى')) {
      return urlTaha;
    }
    if (t.contains('الشعراء') ||
        t.contains('وَإِذَا مَرِضْتُ فَهُوَ يَشْفِينِ') ||
        t.contains('وإذا مرضت فهو يشفين')) {
      return urlShuara;
    }
    if (t.contains('السجدة')) {
      return urlSajdah;
    }
    if (t.contains('الدخان')) {
      return urlDukhan;
    }
    if (t.contains('الملك')) {
      return urlMulk;
    }
    if (t.contains('الإخلاص') ||
        t.contains('قُلْ هُوَ اللَّهُ أَحَدٌ') ||
        t.contains('قل هو الله أحد')) {
      return urlIkhlas;
    }
    if (t.contains('الفلق') ||
        t.contains('قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ') ||
        t.contains('قل أعوذ برب الفلق')) {
      return urlFalaq;
    }
    if (t.contains('الناس') ||
        t.contains('قُلْ أَعُوذُ بِرَبِّ النَّاسِ') ||
        t.contains('قل أعوذ برب الناس')) {
      return urlNas;
    }
    if (t.contains('اللهم صل') || t.contains('صلى الله عليه وسلم')) {
      return urlAhzab;
    }
    if (t.contains('أستغفر') || t.contains('استغفر')) {
      return urlTawbah;
    }
    if (t.contains('سبحان') || t.contains('الحمد') || t.contains('لا إله إلا الله')) {
      return urlIkhlas;
    }
    if (category == 'أذكار المساء') {
      return urlNas;
    }
    if (category == 'أذكار الصباح') {
      return urlFalaq;
    }
    if (category == 'الاستغفار والتسبيح') {
      return urlTawbah;
    }
    if (category == 'أذكار بعد الصلاة') {
      return urlFatiha;
    }
    return fallbackUrl.trim().isNotEmpty ? fallbackUrl.trim() : urlIkhlas;
  }

  static Future<Directory> _getAudioCacheDir() async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final Directory cacheDir = Directory('${dir.path}/alafasy_audio_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    return cacheDir;
  }

  static Future<File> _cacheFileForUrl(String url) async {
    final Directory cacheDir = await _getAudioCacheDir();
    final int hash = url.hashCode.abs();
    return File('${cacheDir.path}/afasy_$hash.mp3');
  }

  static Future<bool> isCached(String url) async {
    try {
      final File file = await _cacheFileForUrl(url);
      return await file.exists() && await file.length() > 2048;
    } catch (_) {
      return false;
    }
  }

  static Future<int> getTotalCachedBytes() async {
    try {
      final Directory cacheDir = await _getAudioCacheDir();
      if (!await cacheDir.exists()) return 0;
      int totalBytes = 0;
      await for (final FileSystemEntity entity in cacheDir.list()) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          totalBytes += await entity.length();
        }
      }
      return totalBytes;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> countCachedFiles() async {
    try {
      final Directory cacheDir = await _getAudioCacheDir();
      if (!await cacheDir.exists()) return 0;
      int count = 0;
      await for (final FileSystemEntity entity in cacheDir.list()) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          if (await entity.length() > 2048) count++;
        }
      }
      return count;
    } catch (_) {
      return 0;
    }
  }

  static Future<int> downloadAudioListForOffline(
    List<String> urls, {
    void Function(int completed, int total)? onProgress,
  }) async {
    final List<String> uniqueUrls =
        urls.map((u) => u.trim()).where((u) => u.isNotEmpty).toSet().toList();
    int cachedNow = 0;

    for (int i = 0; i < uniqueUrls.length; i++) {
      final String url = uniqueUrls[i];
      if (await isCached(url)) {
        cachedNow++;
      } else {
        final File localFile = await _cacheFileForUrl(url);
        final HttpClient client = HttpClient()
          ..connectionTimeout = const Duration(seconds: 6);
        try {
          final HttpClientRequest request =
              await client.getUrl(Uri.parse(url));
          request.headers.set(HttpHeaders.userAgentHeader, 'AzkariApp/1.0');
          final HttpClientResponse response =
              await request.close().timeout(const Duration(seconds: 10));
          if (response.statusCode >= 200 && response.statusCode < 300) {
            final File tempFile = File('${localFile.path}.tmp');
            final IOSink sink = tempFile.openWrite();
            await response.pipe(sink);
            await sink.flush();
            await sink.close();
            if (await tempFile.exists() && await tempFile.length() > 2048) {
              if (await localFile.exists()) await localFile.delete();
              await tempFile.rename(localFile.path);
              cachedNow++;
            } else if (await tempFile.exists()) {
              await tempFile.delete();
            }
          }
        } catch (_) {
        } finally {
          client.close(force: true);
        }
      }
      onProgress?.call(i + 1, uniqueUrls.length);
    }

    return cachedNow;
  }

  static Future<List<Source>> resolveCandidateAudioSources(
    String url, {
    int variantIndex = 0,
    void Function(String status)? onStatus,
  }) async {
    final List<String> urls = buildFallbackUrls(url);
    final List<Source> sources = [];

    for (final String candidate in urls) {
      final File localFile = await _cacheFileForUrl(candidate);
      if (await localFile.exists() && await localFile.length() > 2048) {
        sources.add(DeviceFileSource(localFile.path, mimeType: 'audio/mpeg'));
      }
    }
    if (sources.isNotEmpty) {
      onStatus?.call("صوت العفاسي (محفوظ بدون نت)");
      return sources;
    }

    for (final String candidate in urls) {
      final File localFile = await _cacheFileForUrl(candidate);
      final HttpClient client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 4);
      try {
        final HttpClientRequest request =
            await client.getUrl(Uri.parse(candidate));
        request.headers.set(HttpHeaders.userAgentHeader, 'AzkariApp/1.0');
        final HttpClientResponse response =
            await request.close().timeout(const Duration(seconds: 6));
        if (response.statusCode >= 200 && response.statusCode < 300) {
          final File tempFile = File('${localFile.path}.tmp');
          final IOSink sink = tempFile.openWrite();
          await response.pipe(sink);
          await sink.flush();
          await sink.close();
          if (await tempFile.exists() && await tempFile.length() > 2048) {
            if (await localFile.exists()) await localFile.delete();
            await tempFile.rename(localFile.path);
            sources.add(DeviceFileSource(localFile.path, mimeType: 'audio/mpeg'));
          } else if (await tempFile.exists()) {
            await tempFile.delete();
          }
        }
      } catch (_) {
      } finally {
        client.close(force: true);
      }
    }

    onStatus?.call("تشغيل صوت العفاسي");
    for (final String candidate in urls) {
      sources.add(UrlSource(candidate));
    }
    return sources;
  }
}

class PrayerAndHijriService {
  static const String _latKey = 'prayer_loc_lat_v1';
  static const String _lngKey = 'prayer_loc_lng_v1';
  static const String _cityKey = 'prayer_loc_city_v1';
  static const String _offsetKey = 'hijri_day_offset_v1';

  static const double defaultLat = 13.9667;
  static const double defaultLng = 44.1833;
  static const String defaultCity = 'إب — الظهار';

  static Future<Map<String, dynamic>> loadLocationConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'lat': prefs.getDouble(_latKey) ?? defaultLat,
      'lng': prefs.getDouble(_lngKey) ?? defaultLng,
      'city': prefs.getString(_cityKey) ?? defaultCity,
      'hijriOffset': prefs.getInt(_offsetKey) ?? 0,
    };
  }

  static Future<void> saveLocationConfig({
    required double lat,
    required double lng,
    required String city,
    int hijriOffset = 0,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_latKey, lat);
    await prefs.setDouble(_lngKey, lng);
    await prefs.setString(
        _cityKey, city.trim().isEmpty ? defaultCity : city.trim());
    await prefs.setInt(_offsetKey, hijriOffset);
  }

  static String formatHijriDate(DateTime date, {int dayOffset = 0}) {
    final DateTime adjusted = date.add(Duration(days: dayOffset));
    int day = adjusted.day;
    int month = adjusted.month;
    int year = adjusted.year;

    int jd;
    if ((year > 1582) ||
        (year == 1582 && month > 10) ||
        (year == 1582 && month == 10 && day > 15)) {
      jd = ((1461 * (year + 4800 + ((month - 14) ~/ 12))) ~/ 4) +
          ((367 * (month - 2 - 12 * (((month - 14) ~/ 12)))) ~/ 12) -
          ((3 * (((year + 4900 + ((month - 14) ~/ 12)) ~/ 100))) ~/ 4) +
          day -
          32075;
    } else {
      jd = 367 * year -
          ((7 * (year + 5001 + ((month - 9) ~/ 7))) ~/ 4) +
          ((275 * month) ~/ 9) +
          day +
          1729777;
    }

    int l = jd - 1948440 + 10632;
    final int n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final int j = (((10985 - l) ~/ 5316)) * (((50 * l) ~/ 17719)) +
        ((l ~/ 5670)) * (((43 * l) ~/ 15238));
    l = l -
        (((30 - j) ~/ 15)) * (((17719 * j) ~/ 50)) -
        ((j ~/ 16)) * (((15238 * j) ~/ 43)) +
        29;
    final int hMonth = (24 * l) ~/ 709;
    final int hDay = l - ((709 * hMonth) ~/ 24);
    final int hYear = 30 * n + j - 30;

    const List<String> hijriMonths = [
      'المحرم',
      'صفر',
      'ربيع الأول',
      'ربيع الآخر',
      'جمادى الأولى',
      'جمادى الآخرة',
      'رجب',
      'شعبان',
      'رمضان',
      'شوال',
      'ذو القعدة',
      'ذو الحجة',
    ];

    final String monthName =
        hijriMonths[(hMonth - 1).clamp(0, hijriMonths.length - 1)];
    return '$hDay $monthName $hYear هـ';
  }

  static String arabicWeekdayName(DateTime date) {
    const List<String> days = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    return days[(date.weekday - 1).clamp(0, 6)];
  }

  static double _degToRad(double deg) => deg * math.pi / 180.0;
  static double _radToDeg(double rad) => rad * 180.0 / math.pi;

  static double _normalizeHour(double h) {
    double r = h % 24.0;
    if (r < 0) r += 24.0;
    return r;
  }

  static int _dayOfYear(DateTime date) {
    final DateTime start = DateTime(date.year, 1, 1);
    return date.difference(start).inDays + 1;
  }

  static Map<String, DateTime> calculatePrayerTimes({
    required DateTime date,
    required double lat,
    required double lng,
  }) {
    final int doy = _dayOfYear(date);
    final double tzOffsetHours = date.timeZoneOffset.inMinutes / 60.0;

    final double b = (2 * math.pi / 365.0) * (doy - 81);
    final double eotMinutes =
        9.87 * math.sin(2 * b) - 7.53 * math.cos(b) - 1.5 * math.sin(b);
    final double declination =
        _degToRad(23.44) * math.sin((2 * math.pi / 365.0) * (doy - 81));
    final double latRad = _degToRad(lat);

    final double solarNoon =
        12.0 + tzOffsetHours - (lng / 15.0) - (eotMinutes / 60.0);

    double hourAngleForAltitude(double altDeg) {
      final double altRad = _degToRad(altDeg);
      final double cosH = (math.sin(altRad) -
              math.sin(latRad) * math.sin(declination)) /
          (math.cos(latRad) * math.cos(declination));
      final double clamped = cosH.clamp(-1.0, 1.0);
      return _radToDeg(math.acos(clamped)) / 15.0;
    }

    final double dawnAngle = hourAngleForAltitude(-18.0);
    final double horizonAngle = hourAngleForAltitude(-0.833);
    final double ishaAngle = hourAngleForAltitude(-17.0);

    final double shadowFactor = 1.0 + math.tan((latRad - declination).abs());
    final double asrAltRad = math.atan(1.0 / shadowFactor);
    final double cosAsrH = (math.sin(asrAltRad) -
            math.sin(latRad) * math.sin(declination)) /
        (math.cos(latRad) * math.cos(declination));
    final double asrAngle =
        _radToDeg(math.acos(cosAsrH.clamp(-1.0, 1.0))) / 15.0;

    DateTime hourToDateTime(double h) {
      final double norm = _normalizeHour(h);
      final int totalMinutes = (norm * 60.0).round();
      final int hr = (totalMinutes ~/ 60) % 24;
      final int mn = totalMinutes % 60;
      return DateTime(date.year, date.month, date.day, hr, mn);
    }

    return {
      'الفجر': hourToDateTime(solarNoon - dawnAngle),
      'الشروق': hourToDateTime(solarNoon - horizonAngle),
      'الظهر': hourToDateTime(solarNoon),
      'العصر': hourToDateTime(solarNoon + asrAngle),
      'المغرب': hourToDateTime(solarNoon + horizonAngle),
      'العشاء': hourToDateTime(solarNoon + ishaAngle),
    };
  }

  static String formatTime12h(DateTime dt) {
    final int hour24 = dt.hour;
    final String period = hour24 >= 12 ? 'م' : 'ص';
    int hour12 = hour24 % 12;
    if (hour12 == 0) hour12 = 12;
    final String minStr = dt.minute.toString().padLeft(2, '0');
    return '$hour12:$minStr $period';
  }

  static Map<String, dynamic> getNextPrayer(
    DateTime now,
    Map<String, DateTime> times,
  ) {
    const List<String> order = [
      'الفجر',
      'الشروق',
      'الظهر',
      'العصر',
      'المغرب',
      'العشاء'
    ];
    for (final String name in order) {
      final DateTime? t = times[name];
      if (t != null && t.isAfter(now)) {
        final Duration diff = t.difference(now);
        return {
          'name': name,
          'time': t,
          'remaining': diff,
        };
      }
    }
    final DateTime tomorrowFajr =
        (times['الفجر'] ?? DateTime(now.year, now.month, now.day, 5, 0))
            .add(const Duration(days: 1));
    return {
      'name': 'الفجر',
      'time': tomorrowFajr,
      'remaining': tomorrowFajr.difference(now),
    };
  }

  static double calculateQiblaBearing(double lat, double lng) {
    const double kaabaLat = 21.4225;
    const double kaabaLng = 39.8262;

    final double phi1 = _degToRad(lat);
    final double phi2 = _degToRad(kaabaLat);
    final double deltaLambda = _degToRad(kaabaLng - lng);

    final double y = math.sin(deltaLambda) * math.cos(phi2);
    final double x = math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);

    final double bearing = _radToDeg(math.atan2(y, x));
    return (bearing + 360.0) % 360.0;
  }
}

class SystemOverlayPermissionHelper {
  static const MethodChannel _channel =
      MethodChannel('azkari/system_overlay_settings');

  static Future<bool> isOverlayPermissionGranted() async {
    try {
      final bool? granted =
          await _channel.invokeMethod<bool>('isOverlayPermissionGranted');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> dismissSystemOverlayAdhkar() async {
    try {
      await _channel.invokeMethod('dismissOverlayAdhkar');
    } catch (_) {}
  }

  static Future<void> openDisplayOverAppsSettings() async {
    try {
      await _channel.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  static Future<bool> showSystemOverlayAdhkar({
    required String title,
    required String body,
    required String position,
    required bool noTimeLimit,
    bool isMorningEvening = false,
  }) async {
    try {
      final bool? shown = await _channel.invokeMethod<bool>(
        'showOverlayAdhkar',
        {
          'title': title,
          'body': body,
          'position': position,
          'noTimeLimit': noTimeLimit,
          'isMorningEvening': isMorningEvening,
          'style': 'elegant_white_card',
          'showCloseButton': true,
          'allowOverOtherApps': true,
        },
      );
      return shown ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> scheduleExactAdhkarTimes({
    required int morningHour,
    required int morningMinute,
    required int eveningHour,
    required int eveningMinute,
    required int intervalMinutes,
    required bool enabled,
    required bool noTimeLimit,
    required String position,
  }) async {
    try {
      await _channel.invokeMethod('scheduleExactAdhkarTimes', {
        'morningHour': morningHour,
        'morningMinute': morningMinute,
        'eveningHour': eveningHour,
        'eveningMinute': eveningMinute,
        'intervalMinutes': intervalMinutes,
        'enabled': enabled,
        'noTimeLimit': noTimeLimit,
        'position': position,
        'morningBody':
            'أذكار الصباح: أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له.',
        'eveningBody':
            'أذكار المساء: أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له.',
      });
    } catch (_) {}
  }

  static Future<void> promptOnFirstLaunchIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final bool alreadyAsked =
        prefs.getBool('overlay_permission_prompted_v1') ?? false;
    if (alreadyAsked) return;
    await prefs.setBool('overlay_permission_prompted_v1', true);
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text("الظهور فوق التطبيقات",
              style: CleanArabicTypography.heading()),
          content: Text(
            "لتظهر بطاقة الذكر البيضاء الأنيقة وأذكار الصباح والمساء فوق التطبيقات الأخرى، يُفضّل تفعيل صلاحية الظهور فوق التطبيقات.",
            style: CleanArabicTypography.body(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("لاحقاً"),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await openDisplayOverAppsSettings();
              },
              child: const Text("فتح الإعدادات"),
            ),
          ],
        );
      },
    );
  }
}

class ElegantWhiteDhikrBanner extends StatelessWidget {
  final String title;
  final String bodyText;
  final String badgeText;
  final String position;
  final VoidCallback onClose;
  final VoidCallback? onCyclePosition;

  const ElegantWhiteDhikrBanner({
    super.key,
    required this.title,
    required this.bodyText,
    required this.badgeText,
    required this.position,
    required this.onClose,
    this.onCyclePosition,
  });

  Alignment _alignment() {
    switch (position) {
      case 'center':
        return Alignment.center;
      case 'bottom':
        return Alignment.bottomCenter;
      case 'top':
      default:
        return Alignment.topCenter;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: _alignment(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 460),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: const Color(0xFF14B8A6).withOpacity(0.45),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F766E).withOpacity(0.14),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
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
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCCFBF1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Color(0xFF0F766E),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: CleanArabicTypography.heading(
                              fontSize: 14.5,
                              color: const Color(0xFF111827),
                            ),
                          ),
                          Text(
                            badgeText,
                            style: CleanArabicTypography.body(
                              fontSize: 11.5,
                              color: const Color(0xFF0F766E),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onCyclePosition != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: "تغيير الموضع",
                        onPressed: onCyclePosition,
                        icon: const Icon(
                          Icons.swap_vert_rounded,
                          color: Color(0xFF475569),
                          size: 20,
                        ),
                      ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: "إغلاق",
                      onPressed: onClose,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  height: 1,
                  color: const Color(0xFFE2E8F0),
                ),
                const SizedBox(height: 12),
                Text(
                  bodyText,
                  textAlign: TextAlign.center,
                  style: CleanArabicTypography.dhikr(
                    fontSize: 20.5,
                    color: const Color(0xFF0F172A),
                    fontWeight: FontWeight.w700,
                    height: 1.75,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AdhkarStandaloneWindow extends StatelessWidget {
  final int initialTabIndex;

  const AdhkarStandaloneWindow({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text("نافذة الأذكار", style: CleanArabicTypography.heading()),
      ),
      body: AdhkarLibraryTab(
        initialTabIndex: initialTabIndex,
        showOpenWindowButton: false,
      ),
    );
  }
}

class DailyWirdPlanScreen extends StatefulWidget {
  const DailyWirdPlanScreen({super.key});

  @override
  State<DailyWirdPlanScreen> createState() => _DailyWirdPlanScreenState();
}

class _DailyWirdPlanScreenState extends State<DailyWirdPlanScreen> {
  final TextEditingController _wirdController = TextEditingController();
  int _targetCount = 33;
  int _doneToday = 0;
  List<bool> _thirtyDaysPlan = List<bool>.filled(30, false);

  static const List<String> _presets = [
    "سبحان الله وبحمده",
    "أستغفر الله العظيم وأتوب إليه",
    "الحمد لله رب العالمين",
    "اللهم صل وسلم على نبينا محمد",
    "لا إله إلا الله وحده لا شريك له",
  ];

  @override
  void initState() {
    super.initState();
    _loadWirdSettings();
  }

  Future<void> _loadWirdSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final String savedText =
        prefs.getString('daily_wird_text') ?? _presets.first;
    final int savedTarget =
        (prefs.getInt('daily_wird_count') ?? 33).clamp(1, 10000);
    final int savedDone = prefs.getInt('daily_wird_done') ?? 0;
    final String? savedPlanJson = prefs.getString('daily_wird_30_plan_v1');

    List<bool> plan = List<bool>.filled(30, false);
    if (savedPlanJson != null) {
      try {
        final decoded = json.decode(savedPlanJson);
        if (decoded is List && decoded.length == 30) {
          plan = decoded.map((e) => e == true).toList();
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _wirdController.text = savedText;
        _targetCount = savedTarget;
        _doneToday = savedDone;
        _thirtyDaysPlan = plan;
      });
    }
  }

  Future<void> _saveWirdSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final String cleanText = _wirdController.text.trim().isEmpty
        ? _presets.first
        : _wirdController.text.trim();
    await prefs.setString('daily_wird_text', cleanText);
    await prefs.setInt('daily_wird_count', _targetCount);
    await prefs.setInt('daily_wird_done', _doneToday);
    await prefs.setString(
      'daily_wird_30_plan_v1',
      json.encode(_thirtyDaysPlan),
    );
  }

  @override
  void dispose() {
    _wirdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final int completedDaysCount =
        _thirtyDaysPlan.where((done) => done).length;

    return Scaffold(
      appBar: AppBar(
        title: Text("ورد اليوم وخطة 30 يوماً",
            style: CleanArabicTypography.heading()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("اختر ورداً جاهزاً أو عدّل نص الورد:",
                      style: CleanArabicTypography.body(
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _presets.map((p) {
                      return ChoiceChip(
                        label: Text(
                          p,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CleanArabicTypography.body(fontSize: 13),
                        ),
                        selected: _wirdController.text == p,
                        onSelected: (_) {
                          setState(() {
                            _wirdController.text = p;
                            _doneToday = 0;
                          });
                          _saveWirdSettings();
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _wirdController,
                    maxLines: 2,
                    style: CleanArabicTypography.dhikr(fontSize: 18),
                    decoration: const InputDecoration(
                      labelText: "نص الورد اليومي",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _saveWirdSettings(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("عدد التكرار المطلوب:",
                          style: CleanArabicTypography.body()),
                      DropdownButton<int>(
                        value: _targetCount,
                        items: const [10, 33, 50, 100, 300, 1000]
                            .map(
                              (n) => DropdownMenuItem(
                                value: n,
                                child: Text("$n مرة"),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _targetCount = val);
                            _saveWirdSettings();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "المنجز اليوم: $_doneToday / $_targetCount",
                        style: CleanArabicTypography.body(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () async {
                              setState(() => _doneToday++);
                              await AdhkarStatsService.recordDhikr(
                                _wirdController.text,
                              );
                              _saveWirdSettings();
                            },
                            icon: const Icon(Icons.add_rounded),
                            label: const Text("تسبيح"),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () {
                              setState(() => _doneToday = 0);
                              _saveWirdSettings();
                            },
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "خطة 30 يوماً ($completedDaysCount / 30 يوم)",
            style: CleanArabicTypography.heading(fontSize: 16),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: 30,
            itemBuilder: (context, index) {
              final bool done = _thirtyDaysPlan[index];
              return InkWell(
                onTap: () {
                  setState(() => _thirtyDaysPlan[index] = !done);
                  _saveWirdSettings();
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: done
                        ? colorScheme.primary
                        : colorScheme.primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.primary.withOpacity(0.35),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    "${index + 1}",
                    style: TextStyle(
                      color: done ? Colors.white : colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _initialLibraryTabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        SystemOverlayPermissionHelper.promptOnFirstLaunchIfNeeded(context);
      }
    });
  }

  void _openLibraryAt(int tabIndex) {
    setState(() {
      _initialLibraryTabIndex = tabIndex;
      _selectedIndex = 1;
    });
  }

  void _openStandaloneAdhkarWindow({int initialTabIndex = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            AdhkarStandaloneWindow(initialTabIndex: initialTabIndex),
      ),
    );
  }

  void _openWirdPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DailyWirdPlanScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Widget> pages = <Widget>[
      TodayTab(
        onOpenMorningAdhkar: () => _openLibraryAt(0),
        onOpenEveningAdhkar: () => _openLibraryAt(1),
        onOpenAfterPrayerAdhkar: () => _openLibraryAt(2),
        onOpenQiblaAndPrayers: () => setState(() => _selectedIndex = 3),
        onOpenTasbeeh: () => setState(() => _selectedIndex = 2),
        onOpenAdhkarWindow: (tab) =>
            _openStandaloneAdhkarWindow(initialTabIndex: tab),
        onOpenWirdPage: _openWirdPage,
      ),
      AdhkarLibraryTab(
        key: ValueKey('library_tab_$_initialLibraryTabIndex'),
        initialTabIndex: _initialLibraryTabIndex,
        onOpenStandaloneWindow: () =>
            _openStandaloneAdhkarWindow(initialTabIndex: _initialLibraryTabIndex),
      ),
      const CounterTab(),
      const QiblaAndPrayerTab(),
      const NotificationsTab(),
      SettingsTab(
        onOpenAdhkarWindow: () => _openStandaloneAdhkarWindow(initialTabIndex: 0),
        onOpenWirdPage: _openWirdPage,
      ),
    ];

    return Scaffold(
      body: pages[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: colorScheme.primary.withOpacity(0.12),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'اليوم',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_stories_outlined),
              activeIcon: Icon(Icons.auto_stories_rounded),
              label: 'الأذكار',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grain_outlined),
              activeIcon: Icon(Icons.grain_rounded),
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
              icon: Icon(Icons.tune_outlined),
              activeIcon: Icon(Icons.tune_rounded),
              label: 'الإعدادات',
            ),
          ],
          currentIndex: _selectedIndex,
          selectedItemColor: colorScheme.primary,
          unselectedItemColor: isDark ? Colors.grey[400] : Colors.grey[600],
          backgroundColor: Colors.transparent,
          type: BottomNavigationBarType.fixed,
          onTap: (int index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          elevation: 0,
          selectedLabelStyle: CleanArabicTypography.body(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: CleanArabicTypography.body(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _StatMiniBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatMiniBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.24)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: CleanArabicTypography.heading(
              color: color,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: CleanArabicTypography.body(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _StoriesReaderSheet extends StatefulWidget {
  final StoryItem initialStory;

  const _StoriesReaderSheet({required this.initialStory});

  @override
  State<_StoriesReaderSheet> createState() => _StoriesReaderSheetState();
}

class _StoriesReaderSheetState extends State<_StoriesReaderSheet> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    final idx =
        dailyStories.indexWhere((s) => s.title == widget.initialStory.title);
    _currentIndex = idx >= 0 ? idx : 0;
  }

  @override
  Widget build(BuildContext context) {
    final StoryItem story = dailyStories[_currentIndex];
    final colorScheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      story.category,
                      style: CleanArabicTypography.body(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    "${_currentIndex + 1} / ${dailyStories.length}",
                    style:
                        CleanArabicTypography.body(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                story.title,
                style: CleanArabicTypography.heading(
                  color: colorScheme.primary,
                  fontSize: 19,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    Text(
                      story.summary,
                      style: CleanArabicTypography.body(
                          fontSize: 15.5, height: 1.8),
                    ),
                    if (story.lesson.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.secondary.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          "الفائدة: ${story.lesson}",
                          style: CleanArabicTypography.body(
                            color: colorScheme.secondary,
                            fontWeight: FontWeight.w700,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    onPressed: _currentIndex > 0
                        ? () => setState(() => _currentIndex--)
                        : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text("السابقة"),
                  ),
                  ElevatedButton.icon(
                    onPressed: _currentIndex < dailyStories.length - 1
                        ? () => setState(() => _currentIndex++)
                        : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text("التالية"),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class AzkariMosqueEmblem extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? hijriBadge;

  const AzkariMosqueEmblem({
    super.key,
    this.title = "أذكاري",
    this.subtitle = "ألا بذكر الله تطمئن القلوب",
    this.hijriBadge,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF15262B), const Color(0xFF1B3336)]
              : [Colors.white, const Color(0xFFF0FDF9)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.all(
          color: colorScheme.primary.withOpacity(0.24),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              Icons.mosque_rounded,
              color: colorScheme.primary,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: CleanArabicTypography.heading(
                    fontSize: 22,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: CleanArabicTypography.body(
                    fontSize: 13.5,
                    color: isDark ? Colors.grey[300] : Colors.grey[700],
                  ),
                ),
                if (hijriBadge != null && hijriBadge!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    hijriBadge!,
                    style: CleanArabicTypography.body(
                      color: colorScheme.secondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DhikrRecord {
  String id;
  String category;
  String text;
  int count;
  String reward;
  String audioUrl;
  bool isCustom;

  DhikrRecord({
    required this.id,
    required this.category,
    required this.text,
    required this.count,
    required this.reward,
    required this.audioUrl,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'text': text,
        'count': count,
        'reward': reward,
        'audioUrl': audioUrl,
        'isCustom': isCustom,
      };

  factory DhikrRecord.fromJson(
    Map<String, dynamic> map,
    int index, {
    bool forceOfficial = false,
  }) {
    final String cat = (map['category'] ?? 'أدعية وأوراد').toString();
    final String textStr = (map['text'] ?? '').toString();
    final String rawAudio = (map['audioUrl'] ?? '').toString().trim();
    final String resolvedAudio = AlafasyOfflineCacheService.resolveAccurateAlafasyUrl(
      category: cat,
      text: textStr,
      fallbackUrl: rawAudio,
    );
    final String parsedId =
        (map['id'] ?? 'dhikr_${index}_${cat.hashCode}').toString();
    final bool parsedCustom = forceOfficial
        ? false
        : (map['isCustom'] == true || parsedId.startsWith('custom_'));

    return DhikrRecord(
      id: parsedId,
      category: cat,
      text: textStr,
      count: int.tryParse((map['count'] ?? 1).toString()) ?? 1,
      reward: (map['reward'] ?? '').toString(),
      audioUrl: resolvedAudio,
      isCustom: parsedCustom,
    );
  }
}

class AdhkarRepository {
  static const String _storageKey = 'custom_adhkar_list_v4';
  static const String _initializedKey = 'custom_adhkar_initialized_v4';

  static Future<List<DhikrRecord>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final bool initialized = prefs.getBool(_initializedKey) ?? false;
    final String? storedJson = prefs.getString(_storageKey);

    if (initialized && storedJson != null) {
      try {
        final decoded = json.decode(storedJson);
        if (decoded is List) {
          return List<DhikrRecord>.generate(
            decoded.length,
            (i) => DhikrRecord.fromJson(
              Map<String, dynamic>.from(decoded[i] as Map),
              i,
            ),
          );
        }
      } catch (_) {}
    }

    final List<DhikrRecord> seeded = await _loadDefaultSeed();
    await saveAll(seeded);
    await prefs.setBool(_initializedKey, true);
    return seeded;
  }

  static Future<void> saveAll(List<DhikrRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(items.map((e) => e.toJson()).toList()),
    );
    await prefs.setBool(_initializedKey, true);
  }

  static Future<List<DhikrRecord>> restoreDefaults() async {
    final List<DhikrRecord> seeded = await _loadDefaultSeed();
    await saveAll(seeded);
    return seeded;
  }

  static Future<List<DhikrRecord>> _loadDefaultSeed() async {
    final List<DhikrRecord> items = [
      // أذكار الصباح الكاملة (10 أذكار مأثورة)
      DhikrRecord(
        id: 'm_1',
        category: 'أذكار الصباح',
        text:
            '1. آية الكرسي: اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة البقرة)',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_2',
        category: 'أذكار الصباح',
        text:
            '2. سورة الإخلاص: قُلْ هُوَ اللَّهُ أَحَدٌ ۞ اللَّهُ الصَّمَدُ ۞ لَمْ يَلِدْ وَلَمْ يُولَدْ ۞ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة الإخلاص)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'm_3',
        category: 'أذكار الصباح',
        text:
            '3. سورة الفلق: قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۞ مِنْ شَرِّ مَا خَلَقَ ۞ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۞ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۞ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة الفلق)',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'm_4',
        category: 'أذكار الصباح',
        text:
            '4. سورة الناس: قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۞ مَلِكِ النَّاسِ ۞ إِلَٰهِ النَّاسِ ۞ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۞ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۞ مِنَ الْجِنَّةِ وَالنَّاسِ.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة الناس)',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'm_5',
        category: 'أذكار الصباح',
        text:
            '5. أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، رب أسألك خير ما في هذا اليوم وخير ما بعده، وأعوذ بك من شر ما في هذا اليوم وشر ما بعده، رب أعوذ بك من الكسل وسوء الكبر، رب أعوذ بك من عذاب في النار وعذاب في القبر.',
        count: 1,
        reward: 'من أذكار الصباح المأثورة',
        audioUrl: AlafasyOfflineCacheService.urlFatiha,
      ),
      DhikrRecord(
        id: 'm_6',
        category: 'أذكار الصباح',
        text:
            '6. اللهم بك أصبحنا، وبك أمسينا، وبك نحيا، وبك نموت، وإليك النشور.',
        count: 1,
        reward: 'ذكر الصباح الثابت في السنة',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'm_7',
        category: 'أذكار الصباح',
        text:
            '7. سيد الاستغفار: اللهم أنت ربي لا إله إلا أنت، خلقتني وأنا عبدك، وأنا على عهدك ووعدك ما استطعت، أعوذ بك من شر ما صنعت، أبوء لك بنعمتك علي، وأبوء بذنبي فاغفر لي، فإنه لا يغفر الذنوب إلا أنت.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة التوبة)',
        audioUrl: AlafasyOfflineCacheService.urlTawbah,
      ),
      DhikrRecord(
        id: 'm_8',
        category: 'أذكار الصباح',
        text: '8. رضيت بالله ربا، وبالإسلام دينا، وبمحمد صلى الله عليه وسلم نبيا.',
        count: 3,
        reward: 'كان حقاً على الله أن يرضيه يوم القيامة',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'm_9',
        category: 'أذكار الصباح',
        text:
            '9. بسم الله الذي لا يضر مع اسمه شيء في الأرض ولا في السماء وهو السميع العليم.',
        count: 3,
        reward: 'لم يضره شيء بإذن الله حتى يمسي',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'm_10',
        category: 'أذكار الصباح',
        text:
            '10. اللهم إني أسألك العافية في الدنيا والآخرة، اللهم إني أسألك العفو والعافية في ديني ودنياي وأهلي ومالي، اللهم استر عوراتي وآمن روعاتي.',
        count: 1,
        reward: 'دعاء العافية وحفظ الأهل والمال',
        audioUrl: AlafasyOfflineCacheService.urlFatiha,
      ),

      // أذكار المساء الكاملة (9 أذكار مأثورة)
      DhikrRecord(
        id: 'e_1',
        category: 'أذكار المساء',
        text:
            '1. آية الكرسي: اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة البقرة)',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'e_2',
        category: 'أذكار المساء',
        text:
            '2. سورة الإخلاص: قُلْ هُوَ اللَّهُ أَحَدٌ ۞ اللَّهُ الصَّمَدُ ۞ لَمْ يَلِدْ وَلَمْ يُولَدْ ۞ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة الإخلاص)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'e_3',
        category: 'أذكار المساء',
        text:
            '3. سورة الفلق: قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۞ مِنْ شَرِّ مَا خَلَقَ ۞ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۞ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۞ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة الفلق)',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'e_4',
        category: 'أذكار المساء',
        text:
            '4. سورة الناس: قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۞ مَلِكِ النَّاسِ ۞ إِلَٰهِ النَّاسِ ۞ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۞ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۞ مِنَ الْجِنَّةِ وَالنَّاسِ.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة الناس)',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_5',
        category: 'أذكار المساء',
        text:
            '5. أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير، رب أسألك خير ما في هذه الليلة وخير ما بعدها، وأعوذ بك من شر ما في هذه الليلة وشر ما بعدها.',
        count: 1,
        reward: 'من أذكار المساء المأثورة',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_6',
        category: 'أذكار المساء',
        text:
            '6. اللهم بك أمسينا، وبك أصبحنا، وبك نحيا، وبك نموت، وإليك المصير.',
        count: 1,
        reward: 'ذكر المساء الثابت في السنة',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'e_7',
        category: 'أذكار المساء',
        text: '7. أعوذ بكلمات الله التامات من شر ما خلق.',
        count: 3,
        reward: 'تحصين بكلمات الله التامات',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'e_8',
        category: 'أذكار المساء',
        text:
            '8. اللهم إني أمسيت أشهدك وأشهد حملة عرشك، وملائكتك وجميع خلقك، أنك أنت الله لا إله إلا أنت وحدك لا شريك لك، وأن محمدا عبدك ورسولك.',
        count: 4,
        reward: 'أعتقه الله من النار في يومه وليلته',
        audioUrl: AlafasyOfflineCacheService.urlTawbah,
      ),
      DhikrRecord(
        id: 'e_9',
        category: 'أذكار المساء',
        text:
            '9. ختام الأذكار: اللهم إنا نسألك العفو والعافية في الدنيا والآخرة، واحفظنا واحفظ أهلنا وأولادنا من كل سوء، وصل وسلم على نبينا محمد.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة الأحزاب)',
        audioUrl: AlafasyOfflineCacheService.urlAhzab,
      ),

      // أذكار بعد الصلاة
      DhikrRecord(
        id: 'ap_1',
        category: 'أذكار بعد الصلاة',
        text:
            'أستغفر الله (ثلاثا). اللهم أنت السلام ومنك السلام، تباركت يا ذا الجلال والإكرام.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة التوبة)',
        audioUrl: AlafasyOfflineCacheService.urlTawbah,
      ),
      DhikrRecord(
        id: 'ap_2',
        category: 'أذكار بعد الصلاة',
        text:
            'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير. اللهم لا مانع لما أعطيت، ولا معطي لما منعت، ولا ينفع ذا الجد منك الجد.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة الإخلاص)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'ap_3',
        category: 'أذكار بعد الصلاة',
        text:
            'سبحان الله (33) • الحمد لله (33) • الله أكبر (33). ثم تمام المائة: لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة الإخلاص)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'ap_4',
        category: 'أذكار بعد الصلاة',
        text: 'اللهم أعني على ذكرك وشكرك وحسن عبادتك.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة الفاتحة)',
        audioUrl: AlafasyOfflineCacheService.urlFatiha,
      ),

      // الاستغفار والتسبيح
      DhikrRecord(
        id: 'ts_1',
        category: 'الاستغفار والتسبيح',
        text: 'سبحان الله وبحمده، سبحان الله العظيم.',
        count: 100,
        reward: 'تلاوة مشاري العفاسي (سورة الإخلاص)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'ts_2',
        category: 'الاستغفار والتسبيح',
        text: 'أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه.',
        count: 100,
        reward: 'تلاوة مشاري العفاسي (سورة التوبة)',
        audioUrl: AlafasyOfflineCacheService.urlTawbah,
      ),
      DhikrRecord(
        id: 'ts_3',
        category: 'الاستغفار والتسبيح',
        text: 'أستغفر الله وأتوب إليه.',
        count: 100,
        reward: 'تلاوة مشاري العفاسي (سورة التوبة)',
        audioUrl: AlafasyOfflineCacheService.urlTawbah,
      ),
      DhikrRecord(
        id: 'ts_4',
        category: 'الاستغفار والتسبيح',
        text: 'لا إله إلا أنت سبحانك إني كنت من الظالمين.',
        count: 33,
        reward: 'تلاوة مشاري العفاسي (سورة يونس)',
        audioUrl: AlafasyOfflineCacheService.urlYunus,
      ),
      DhikrRecord(
        id: 'ts_5',
        category: 'الاستغفار والتسبيح',
        text:
            'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
        count: 100,
        reward: 'تلاوة مشاري العفاسي (سورة الإخلاص)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'ts_6',
        category: 'الاستغفار والتسبيح',
        text:
            'اللهم صل وسلم وبارك على نبينا محمد وعلى آله وصحبه أجمعين.',
        count: 100,
        reward: 'تلاوة مشاري العفاسي (سورة الأحزاب)',
        audioUrl: AlafasyOfflineCacheService.urlAhzab,
      ),

      // أدعية وأوراد
      DhikrRecord(
        id: 'g_1',
        category: 'أدعية وأوراد',
        text: 'ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة البقرة)',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'g_2',
        category: 'أدعية وأوراد',
        text:
            'ربنا لا تزغ قلوبنا بعد إذ هديتنا وهب لنا من لدنك رحمة إنك أنت الوهاب.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (آل عمران)',
        audioUrl: AlafasyOfflineCacheService.urlAliImran,
      ),
      DhikrRecord(
        id: 'g_3',
        category: 'أدعية وأوراد',
        text:
            'رب اشرح لي صدري ويسر لي أمري واحلل عقدة من لساني يفقهوا قولي.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة طه)',
        audioUrl: AlafasyOfflineCacheService.urlTaha,
      ),
      DhikrRecord(
        id: 'g_4',
        category: 'أدعية وأوراد',
        text:
            'رب أوزعني أن أشكر نعمتك التي أنعمت علي وعلى والدي وأن أعمل صالحا ترضاه.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة الفاتحة)',
        audioUrl: AlafasyOfflineCacheService.urlFatiha,
      ),

      // الرقية الشرعية
      DhikrRecord(
        id: 'ruq_1',
        category: 'الرقية الشرعية',
        text:
            '1- سورة الفاتحة: بسم الله الرحمن الرحيم، الحمد لله رب العالمين، الرحمن الرحيم، مالك يوم الدين، إياك نعبد وإياك نستعين، اهدنا الصراط المستقيم، صراط الذين أنعمت عليهم غير المغضوب عليهم ولا الضالين.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (001)',
        audioUrl: AlafasyOfflineCacheService.urlFatiha,
      ),
      DhikrRecord(
        id: 'ruq_2',
        category: 'الرقية الشرعية',
        text:
            '2- آيات الشفاء: ويشف صدور قوم مؤمنين، وشفاء لما في الصدور وهدى ورحمة للمؤمنين، وننزل من القرآن ما هو شفاء ورحمة للمؤمنين، وإذا مرضت فهو يشفين.',
        count: 1,
        reward: 'تلاوة مشاري العفاسي (سورة الإسراء 017)',
        audioUrl: AlafasyOfflineCacheService.urlIsra,
      ),
      DhikrRecord(
        id: 'ruq_3',
        category: 'الرقية الشرعية',
        text:
            '3- المعوذات: سورة الإخلاص، وسورة الفلق، وسورة الناس.',
        count: 3,
        reward: 'تلاوة مشاري العفاسي (سورة الإخلاص 112)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),

      // الجمعة
      DhikrRecord(
        id: 'j_kahf',
        category: 'الجمعة',
        text: 'سورة الكهف كاملة — تلاوة الشيخ مشاري راشد العفاسي (018)',
        count: 1,
        reward: 'نور ما بين الجمعتين — مشاري العفاسي (018)',
        audioUrl: AlafasyOfflineCacheService.urlKahf,
      ),
      DhikrRecord(
        id: 'j_mulk',
        category: 'الجمعة',
        text: 'سورة الملك كاملة — تلاوة الشيخ مشاري راشد العفاسي (067)',
        count: 1,
        reward: 'تلاوة سورة الملك — مشاري العفاسي (067)',
        audioUrl: AlafasyOfflineCacheService.urlMulk,
      ),
      DhikrRecord(
        id: 'j_salawat',
        category: 'الجمعة',
        text:
            'اللهم صل وسلم وبارك على نبينا محمد وعلى آله وصحبه أجمعين.',
        count: 100,
        reward: 'فضل الصلاة على النبي ﷺ يوم الجمعة — مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlAhzab,
      ),
    ];

    await saveAll(items);
    return items;
  }
}

class AdhkarStatsService {
  static const String _tasbeehKey = 'stats_tasbeeh_count_v1';
  static const String _istighfarKey = 'stats_istighfar_count_v1';
  static const String _otherDhikrKey = 'stats_other_dhikr_count_v1';

  static Future<Map<String, int>> loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'tasbeeh': prefs.getInt(_tasbeehKey) ?? 0,
      'istighfar': prefs.getInt(_istighfarKey) ?? 0,
      'other': prefs.getInt(_otherDhikrKey) ?? 0,
    };
  }

  static Future<Map<String, int>> recordDhikr(String dhikrText) async {
    final prefs = await SharedPreferences.getInstance();
    int tasbeeh = prefs.getInt(_tasbeehKey) ?? 0;
    int istighfar = prefs.getInt(_istighfarKey) ?? 0;
    int other = prefs.getInt(_otherDhikrKey) ?? 0;

    if (dhikrText.contains('أستغفر') || dhikrText.contains('استغفر')) {
      istighfar++;
    } else if (dhikrText.contains('سبحان') ||
        dhikrText.contains('الحمد') ||
        dhikrText.contains('الله أكبر') ||
        dhikrText.contains('لا إله إلا الله') ||
        dhikrText.contains('صلى الله')) {
      tasbeeh++;
    } else {
      other++;
    }

    await prefs.setInt(_tasbeehKey, tasbeeh);
    await prefs.setInt(_istighfarKey, istighfar);
    await prefs.setInt(_otherDhikrKey, other);

    return {
      'tasbeeh': tasbeeh,
      'istighfar': istighfar,
      'other': other,
    };
  }
}

class TodayTab extends StatefulWidget {
  final VoidCallback onOpenMorningAdhkar;
  final VoidCallback onOpenEveningAdhkar;
  final VoidCallback onOpenAfterPrayerAdhkar;
  final VoidCallback onOpenQiblaAndPrayers;
  final VoidCallback onOpenTasbeeh;
  final void Function(int tabIndex) onOpenAdhkarWindow;
  final VoidCallback onOpenWirdPage;

  const TodayTab({
    super.key,
    required this.onOpenMorningAdhkar,
    required this.onOpenEveningAdhkar,
    required this.onOpenAfterPrayerAdhkar,
    required this.onOpenQiblaAndPrayers,
    required this.onOpenTasbeeh,
    required this.onOpenAdhkarWindow,
    required this.onOpenWirdPage,
  });

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  Timer? _schedulerTimer;

  bool _showWhiteBanner = false;
  String _activeBannerTitle = 'ذكر الله';
  String _activeBannerText = 'سبحان الله وبحمده، سبحان الله العظيم';
  String _activeBannerBadge = 'تذكير يومي أنيق';

  bool _noTimeLimitMode = true;
  int _intervalMinutes = 15;
  bool _periodicEnabled = true;
  bool _overlayEnabled = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  String _overlayPosition = 'top';
  int _morningHour = 7;
  int _morningMinute = 0;
  int _eveningHour = 17;
  int _eveningMinute = 0;
  DateTime? _lastShownAt;
  String? _lastScheduledSlotKey;

  double _lat = PrayerAndHijriService.defaultLat;
  double _lng = PrayerAndHijriService.defaultLng;
  String _cityName = PrayerAndHijriService.defaultCity;
  int _hijriOffset = 0;

  static const List<String> _adhkarPool = [
    'سبحان الله وبحمده، سبحان الله العظيم',
    'أستغفر الله العظيم وأتوب إليه',
    'لا إله إلا الله وحده لا شريك له',
    'اللهم صل وسلم على نبينا محمد',
    'الحمد لله رب العالمين',
  ];

  Map<String, int> _stats = {'tasbeeh': 0, 'istighfar': 0, 'other': 0};

  @override
  void initState() {
    super.initState();
    _loadNotificationConfig();
    _loadLocationAndHijri();
    _refreshStats();
    _lastShownAt = DateTime.now();
    _schedulerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _evaluateScheduleTick();
    });
  }

  Future<void> _loadLocationAndHijri() async {
    final cfg = await PrayerAndHijriService.loadLocationConfig();
    if (!mounted) return;
    setState(() {
      _lat = cfg['lat'] as double;
      _lng = cfg['lng'] as double;
      _cityName = cfg['city'] as String;
      _hijriOffset = cfg['hijriOffset'] as int;
    });
  }

  Future<void> _refreshStats() async {
    final loaded = await AdhkarStatsService.loadStats();
    if (mounted) {
      setState(() => _stats = loaded);
    }
  }

  Future<void> _loadNotificationConfig() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _noTimeLimitMode = prefs.getBool('notificationNoTimeLimit') ?? true;
      _intervalMinutes = (prefs.getInt('intervalMinutes') ?? 15).clamp(1, 240);
      _periodicEnabled = prefs.getBool('periodicNotifications') ?? true;
      _overlayEnabled = prefs.getBool('overlayNotificationsEnabled') ?? true;
      _soundEnabled = prefs.getBool('notificationSoundEnabled') ?? true;
      _vibrationEnabled = prefs.getBool('notificationVibrationEnabled') ?? true;
      _overlayPosition = prefs.getString('overlayPosition') ?? 'top';
      _morningHour = prefs.getInt('morningHour') ?? 7;
      _morningMinute = prefs.getInt('morningMinute') ?? 0;
      _eveningHour = prefs.getInt('eveningHour') ?? 17;
      _eveningMinute = prefs.getInt('eveningMinute') ?? 0;
    });
  }

  Future<void> _triggerWhiteBanner({
    String? customTitle,
    String? customText,
    String? customBadge,
    bool isMorningEvening = false,
  }) async {
    await _loadNotificationConfig();
    final DateTime now = DateTime.now();
    final String picked = customText ??
        _adhkarPool[(now.minute + now.second) % _adhkarPool.length];
    final String title = customTitle ?? "ذكر الله";
    final String badge = customBadge ??
        (_noTimeLimitMode
            ? "إشعار الأذكار الأبيض"
            : "إشعار الأذكار (كل $_intervalMinutes د)");

    if (_overlayEnabled) {
      await SystemOverlayPermissionHelper.showSystemOverlayAdhkar(
        title: title,
        body: picked,
        position: _overlayPosition,
        noTimeLimit: _noTimeLimitMode,
        isMorningEvening: isMorningEvening,
      );
    }

    if (_vibrationEnabled) {
      try {
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(duration: 140);
        }
      } catch (_) {}
    }

    if (_soundEnabled) {
      try {
        SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _activeBannerTitle = title;
        _activeBannerText = picked;
        _activeBannerBadge = badge;
        _showWhiteBanner = true;
      });
    }
  }

  Future<void> _dismissWhiteBanner() async {
    if (mounted) {
      setState(() => _showWhiteBanner = false);
    }
    await SystemOverlayPermissionHelper.dismissSystemOverlayAdhkar();
  }

  Future<void> _evaluateScheduleTick() async {
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final bool generalEnabled = prefs.getBool('generalNotifications') ?? true;
    final bool periodicEnabled = prefs.getBool('periodicNotifications') ?? true;
    final bool overlayEnabled = prefs.getBool('overlayNotificationsEnabled') ?? true;
    final bool noTime = prefs.getBool('notificationNoTimeLimit') ?? true;
    final int intervalMins =
        (prefs.getInt('intervalMinutes') ?? 15).clamp(1, 240);
    final int mHour = prefs.getInt('morningHour') ?? 7;
    final int mMin = prefs.getInt('morningMinute') ?? 0;
    final int eHour = prefs.getInt('eveningHour') ?? 17;
    final int eMin = prefs.getInt('eveningMinute') ?? 0;

    if (!generalEnabled || !overlayEnabled) return;

    final DateTime now = DateTime.now();
    final String dayStamp = '${now.year}-${now.month}-${now.day}';

    if (now.hour == mHour && now.minute == mMin) {
      final String mKey = 'morning_$dayStamp';
      if (_lastScheduledSlotKey != mKey) {
        _lastScheduledSlotKey = mKey;
        await _triggerWhiteBanner(
          customTitle: "أذكار الصباح",
          customText:
              "أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.",
          customBadge: "إشعار أذكار الصباح اليومي",
          isMorningEvening: true,
        );
        return;
      }
    }

    if (now.hour == eHour && now.minute == eMin) {
      final String eKey = 'evening_$dayStamp';
      if (_lastScheduledSlotKey != eKey) {
        _lastScheduledSlotKey = eKey;
        await _triggerWhiteBanner(
          customTitle: "أذكار المساء",
          customText:
              "أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.",
          customBadge: "إشعار أذكار المساء اليومي",
          isMorningEvening: true,
        );
        return;
      }
    }

    if (!periodicEnabled || noTime) return;
    _lastShownAt ??= now;
    final Duration elapsed = now.difference(_lastShownAt!);
    if (elapsed.inSeconds >= intervalMins * 60 && !_showWhiteBanner) {
      _lastShownAt = now;
      await _triggerWhiteBanner();
    }
  }

  @override
  void dispose() {
    _schedulerTimer?.cancel();
    super.dispose();
  }

  void _openStorySheet(BuildContext context, StoryItem initialStory) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _StoriesReaderSheet(initialStory: initialStory),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final DateTime now = DateTime.now();
    final bool isMorning = now.hour < 12;
    final String mainAdhkar = isMorning ? "أذكار الصباح" : "أذكار المساء";
    final VoidCallback openMainAdhkar =
        isMorning ? widget.onOpenMorningAdhkar : widget.onOpenEveningAdhkar;

    final String hijriDateStr =
        PrayerAndHijriService.formatHijriDate(now, dayOffset: _hijriOffset);
    final String weekdayStr = PrayerAndHijriService.arabicWeekdayName(now);

    final Map<String, DateTime> prayerTimes =
        PrayerAndHijriService.calculatePrayerTimes(
      date: now,
      lat: _lat,
      lng: _lng,
    );
    final Map<String, dynamic> nextPrayerInfo =
        PrayerAndHijriService.getNextPrayer(now, prayerTimes);
    final String nextPrayerName = nextPrayerInfo['name'] as String;
    final DateTime nextPrayerTime = nextPrayerInfo['time'] as DateTime;
    final Duration remainingToPrayer = nextPrayerInfo['remaining'] as Duration;
    final int remHours = remainingToPrayer.inHours;
    final int remMins = remainingToPrayer.inMinutes.remainder(60);

    final StoryItem storyOfDay =
        dailyStories[DateTime.now().day % dailyStories.length];

    final int tasbeeh = _stats['tasbeeh'] ?? 0;
    final int istighfar = _stats['istighfar'] ?? 0;
    final int other = _stats['other'] ?? 0;
    final int totalAll = tasbeeh + istighfar + other;

    return SafeArea(
      child: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AzkariMosqueEmblem(
                  title: "أذكاري",
                  subtitle: "ألا بذكر الله تطمئن القلوب",
                  hijriBadge: "$weekdayStr • $hijriDateStr",
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colorScheme.primary.withOpacity(0.18),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    hijriDateStr,
                                    style: CleanArabicTypography.heading(
                                      fontSize: 17,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "الموقع: $_cityName",
                                    style: CleanArabicTypography.body(
                                      fontSize: 12.5,
                                      color: isDark
                                          ? Colors.grey[400]
                                          : AppColors.lightSubtext,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              onPressed: widget.onOpenQiblaAndPrayers,
                              icon: const Icon(Icons.explore_rounded, size: 18),
                              label: const Text("البوصلة والمواقيت"),
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "الصلاة القادمة: $nextPrayerName (${PrayerAndHijriService.formatTime12h(nextPrayerTime)})",
                              style: CleanArabicTypography.body(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              "متبقي $remHours س و $remMins د",
                              style: CleanArabicTypography.body(
                                color: colorScheme.secondary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colorScheme.primary.withOpacity(0.18),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "إحصائيات الأذكار",
                              style: CleanArabicTypography.heading(
                                color: colorScheme.primary,
                                fontSize: 15.5,
                              ),
                            ),
                            Text(
                              "المجموع: $totalAll",
                              style: CleanArabicTypography.body(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _StatMiniBox(
                                label: "التسبيحات",
                                value: "$tasbeeh",
                                color: colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatMiniBox(
                                label: "الاستغفارات",
                                value: "$istighfar",
                                color: colorScheme.secondary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _StatMiniBox(
                                label: "أذكار أخرى",
                                value: "$other",
                                color: const Color(0xFFD97706),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colorScheme.primary.withOpacity(0.20),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isMorning
                                  ? Icons.wb_sunny_rounded
                                  : Icons.nights_stay_rounded,
                              color: isMorning
                                  ? const Color(0xFFD97706)
                                  : const Color(0xFF0284C7),
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mainAdhkar,
                                    style: CleanArabicTypography.heading(
                                      fontSize: 17.5,
                                    ),
                                  ),
                                  Text(
                                    "قراءة واستماع بيسر وطمأنينة",
                                    style: CleanArabicTypography.body(
                                      fontSize: 12.5,
                                      color: isDark
                                          ? Colors.grey[400]
                                          : AppColors.lightSubtext,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton(
                              onPressed: openMainAdhkar,
                              child: const Text("فتح"),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _triggerWhiteBanner(),
                            icon: const Icon(Icons.notifications_active_rounded,
                                size: 18),
                            label: const Text(
                              "إظهار الإشعار الأبيض الأنيق الآن",
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.35,
                  children: [
                    _CleanSectionTile(
                      icon: Icons.wb_sunny_outlined,
                      label: "أذكار الصباح",
                      color: const Color(0xFFD97706),
                      onTap: widget.onOpenMorningAdhkar,
                    ),
                    _CleanSectionTile(
                      icon: Icons.nights_stay_outlined,
                      label: "أذكار المساء",
                      color: const Color(0xFF0284C7),
                      onTap: widget.onOpenEveningAdhkar,
                    ),
                    _CleanSectionTile(
                      icon: Icons.mosque_outlined,
                      label: "أذكار بعد الصلاة",
                      color: colorScheme.primary,
                      onTap: widget.onOpenAfterPrayerAdhkar,
                    ),
                    _CleanSectionTile(
                      icon: Icons.explore_outlined,
                      label: "بوصلة القبلة",
                      color: const Color(0xFF059669),
                      onTap: widget.onOpenQiblaAndPrayers,
                    ),
                    _CleanSectionTile(
                      icon: Icons.grain_rounded,
                      label: "المسبحة والاستغفار",
                      color: colorScheme.secondary,
                      onTap: widget.onOpenTasbeeh,
                    ),
                    _CleanSectionTile(
                      icon: Icons.calendar_today_rounded,
                      label: "ورد اليوم (30 يوماً)",
                      color: const Color(0xFF4F46E5),
                      onTap: widget.onOpenWirdPage,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "قصة وفائدة اليوم",
                      style: CleanArabicTypography.heading(fontSize: 16.5),
                    ),
                    TextButton(
                      onPressed: () => _openStorySheet(context, storyOfDay),
                      child: const Text("عرض الكل"),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colorScheme.primary.withOpacity(0.14),
                    ),
                  ),
                  child: InkWell(
                    onTap: () => _openStorySheet(context, storyOfDay),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            storyOfDay.title,
                            style: CleanArabicTypography.heading(
                              color: colorScheme.primary,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            storyOfDay.summary,
                            style: CleanArabicTypography.body(
                              fontSize: 14,
                              height: 1.7,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showWhiteBanner)
            ElegantWhiteDhikrBanner(
              title: _activeBannerTitle,
              bodyText: _activeBannerText,
              badgeText: _activeBannerBadge,
              position: _overlayPosition,
              onClose: _dismissWhiteBanner,
              onCyclePosition: () async {
                final nextPos = _overlayPosition == 'top'
                    ? 'center'
                    : (_overlayPosition == 'center' ? 'bottom' : 'top');
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('overlayPosition', nextPos);
                if (mounted) {
                  setState(() => _overlayPosition = nextPos);
                }
              },
            ),
        ],
      ),
    );
  }
}

class _CleanSectionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _CleanSectionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? const Color(0xFF162024) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: CleanArabicTypography.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdhkarLibraryTab extends StatefulWidget {
  final int initialTabIndex;
  final bool showOpenWindowButton;
  final VoidCallback? onOpenStandaloneWindow;

  const AdhkarLibraryTab({
    super.key,
    this.initialTabIndex = 0,
    this.showOpenWindowButton = true,
    this.onOpenStandaloneWindow,
  });

  @override
  State<AdhkarLibraryTab> createState() => _AdhkarLibraryTabState();
}

class _AdhkarLibraryTabState extends State<AdhkarLibraryTab> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  List<DhikrRecord> _allAdhkar = [];
  bool _isLoading = true;
  String? _playingId;
  bool _isPlaying = false;
  bool _isSequencePlaying = false;
  String? _sequenceLabel;
  String _audioStatusText = "تلاوات العفاسي المتوافقة • جاهز بدون نت";
  int _sequenceIndex = 0;
  int _sequenceTotal = 0;
  bool _isDownloadingOffline = false;
  String _offlineDownloadStatus = "";
  StreamSubscription<void>? _completeSub;

  static const List<String> _categories = [
    'أذكار الصباح',
    'أذكار المساء',
    'أذكار بعد الصلاة',
    'الاستغفار والتسبيح',
    'أدعية وأوراد',
    'الرقية الشرعية',
    'الجمعة',
  ];

  @override
  void initState() {
    super.initState();
    _configureAudioPlayer();
    _loadAdhkar();
  }

  Future<void> _configureAudioPlayer() async {
    try {
      await _audioPlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const <AVAudioSessionOptions>{},
          ),
        ),
      );
    } catch (_) {}
  }

  Future<void> _loadAdhkar() async {
    try {
      final items = await AdhkarRepository.loadAll();
      final int cachedCount =
          await AlafasyOfflineCacheService.countCachedFiles();
      final int cachedBytes =
          await AlafasyOfflineCacheService.getTotalCachedBytes();
      final String sizeMb = (cachedBytes / (1024 * 1024)).toStringAsFixed(1);
      if (mounted) {
        setState(() {
          _allAdhkar = items;
          _isLoading = false;
          if (cachedCount > 0) {
            _offlineDownloadStatus =
                "محفوظ بدون نت: $cachedCount ملف صوتي ($sizeMb MB)";
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _downloadCategoryOffline(
    List<DhikrRecord> categoryItems,
    String catName,
  ) async {
    if (_isDownloadingOffline || categoryItems.isEmpty) return;
    setState(() {
      _isDownloadingOffline = true;
      _offlineDownloadStatus = "جاري حفظ مقاطع العفاسي لقسم $catName...";
    });

    final List<String> urls = categoryItems
        .map((e) => AlafasyOfflineCacheService.resolveAccurateAlafasyUrl(
              category: e.category,
              text: e.text,
              fallbackUrl: e.audioUrl,
            ))
        .toList();

    final int doneCount =
        await AlafasyOfflineCacheService.downloadAudioListForOffline(
      urls,
      onProgress: (done, total) {
        if (mounted) {
          setState(() {
            _offlineDownloadStatus =
                "جاري الحفظ ($done / $total) للعمل بدون إنترنت...";
          });
        }
      },
    );
    final int totalBytes =
        await AlafasyOfflineCacheService.getTotalCachedBytes();
    final String sizeMb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);

    if (mounted) {
      setState(() {
        _isDownloadingOffline = false;
        _offlineDownloadStatus =
            "تم حفظ $doneCount مقطعاً ($sizeMb MB) — تعمل بدون نت";
      });
    }
  }

  Future<void> _stopAllAudio() async {
    try {
      await _completeSub?.cancel();
      _completeSub = null;
      await _audioPlayer.stop();
      await _ttsChannel.invokeMethod('stopDhikr').catchError((_) => null);
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _playingId = null;
        _isSequencePlaying = false;
        _sequenceLabel = null;
        _sequenceIndex = 0;
        _sequenceTotal = 0;
      });
    }
  }

  static const MethodChannel _ttsChannel =
      MethodChannel('azkari/dhikr_tts_overlay');

  Future<void> _playDhikrItemAudio(
    DhikrRecord item, {
    int variantIndex = 0,
  }) async {
    await _configureAudioPlayer();
    await _audioPlayer.setReleaseMode(ReleaseMode.stop);
    final String exactUrl = AlafasyOfflineCacheService.resolveAccurateAlafasyUrl(
      category: item.category,
      text: item.text,
      fallbackUrl: item.audioUrl,
    );
    final List<Source> candidates =
        await AlafasyOfflineCacheService.resolveCandidateAudioSources(
      exactUrl,
      variantIndex: variantIndex,
      onStatus: (st) {
        if (mounted) setState(() => _audioStatusText = st);
      },
    );

    bool started = false;
    for (final Source srcItem in candidates) {
      try {
        await _audioPlayer.stop();
        await _audioPlayer.setSource(srcItem);
        await _audioPlayer.resume();
        started = true;
        break;
      } catch (_) {}
    }

    if (!started) {
      if (mounted) {
        setState(() => _audioStatusText = "نطق متوافق مع نص الذكر");
      }
      bool ttsOk = false;
      try {
        final dynamic res = await _ttsChannel.invokeMethod('speakDhikr', {
          'text': item.text,
          'category': item.category,
          'language': 'ar-SA',
        });
        ttsOk = res != false;
      } catch (_) {
        ttsOk = false;
      }
      if (!ttsOk) {
        try {
          await _audioPlayer.setReleaseMode(ReleaseMode.stop);
          await _audioPlayer.play(UrlSource(exactUrl));
        } catch (_) {
          try {
            SystemSound.play(SystemSoundType.alert);
          } catch (_) {}
        }
      }
    }
  }

  Future<void> _waitForCurrentClipComplete() async {
    final Completer<void> completer = Completer<void>();
    await _completeSub?.cancel();
    _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    await completer.future.timeout(
      const Duration(seconds: 120),
      onTimeout: () {},
    );
    await _completeSub?.cancel();
    _completeSub = null;
  }

  Future<void> _toggleAudio(DhikrRecord item) async {
    try {
      if (_isPlaying && _playingId == item.id && !_isSequencePlaying) {
        await _audioPlayer.pause();
        if (mounted) setState(() => _isPlaying = false);
      } else {
        await _stopAllAudio();
        if (mounted) {
          setState(() {
            _isPlaying = true;
            _playingId = item.id;
          });
        }
        await _playDhikrItemAudio(item, variantIndex: item.id.hashCode);
        await _completeSub?.cancel();
        _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
          if (mounted && !_isSequencePlaying) {
            setState(() {
              _isPlaying = false;
              _playingId = null;
            });
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _playingId = null;
        });
      }
    }
  }

  Future<void> _playFullCategoryAdhkar(
    List<DhikrRecord> categoryItems,
    String label,
  ) async {
    if (_isSequencePlaying && _sequenceLabel == label) {
      await _stopAllAudio();
      return;
    }

    if (categoryItems.isEmpty) return;

    await _stopAllAudio();
    if (!mounted) return;

    setState(() {
      _isSequencePlaying = true;
      _isPlaying = true;
      _sequenceLabel = label;
      _sequenceTotal = categoryItems.length;
      _sequenceIndex = 0;
    });

    try {
      for (int i = 0; i < categoryItems.length; i++) {
        if (!mounted || !_isSequencePlaying || _sequenceLabel != label) break;
        setState(() {
          _sequenceIndex = i + 1;
          _playingId = categoryItems[i].id;
        });
        await _playDhikrItemAudio(categoryItems[i], variantIndex: i);
        await _waitForCurrentClipComplete();
        if (!mounted || !_isSequencePlaying || _sequenceLabel != label) break;
        await Future<void>.delayed(const Duration(milliseconds: 350));
      }
    } finally {
      if (mounted && _sequenceLabel == label) {
        setState(() {
          _isSequencePlaying = false;
          _isPlaying = false;
          _playingId = null;
          _sequenceLabel = null;
          _sequenceIndex = 0;
          _sequenceTotal = 0;
        });
      }
    }
  }

  Future<void> _openEditorDialog({
    DhikrRecord? existing,
    required String defaultCategory,
  }) async {
    String selectedCategory = existing?.category ?? defaultCategory;
    if (!_categories.contains(selectedCategory)) {
      selectedCategory = _categories.last;
    }

    final textController = TextEditingController(text: existing?.text ?? '');
    final countController =
        TextEditingController(text: (existing?.count ?? 1).toString());
    final rewardController = TextEditingController(text: existing?.reward ?? '');

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? "إضافة ذكر جديد" : "تعديل الذكر"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(labelText: "القسم"),
                      items: _categories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: textController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: "نص الذكر"),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: countController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "عدد التكرار"),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: rewardController,
                      decoration:
                          const InputDecoration(labelText: "الفضل أو الفائدة"),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text("إلغاء"),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text("حفظ"),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true && textController.text.trim().isNotEmpty) {
      final int parsedCount =
          (int.tryParse(countController.text.trim()) ?? 1).clamp(1, 10000);
      final String resolvedAudio =
          AlafasyOfflineCacheService.resolveAccurateAlafasyUrl(
        category: selectedCategory,
        text: textController.text.trim(),
        fallbackUrl: existing?.audioUrl ?? '',
      );

      final List<DhikrRecord> updated = List<DhikrRecord>.from(_allAdhkar);
      if (existing != null) {
        final int idx = updated.indexWhere((e) => e.id == existing.id);
        if (idx >= 0) {
          updated[idx] = DhikrRecord(
            id: existing.id,
            category: selectedCategory,
            text: textController.text.trim(),
            count: parsedCount,
            reward: rewardController.text.trim(),
            audioUrl: resolvedAudio,
            isCustom: existing.isCustom,
          );
        }
      } else {
        updated.add(
          DhikrRecord(
            id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
            category: selectedCategory,
            text: textController.text.trim(),
            count: parsedCount,
            reward: rewardController.text.trim(),
            audioUrl: resolvedAudio,
            isCustom: true,
          ),
        );
      }

      await AdhkarRepository.saveAll(updated);
      if (mounted) setState(() => _allAdhkar = updated);
    }
  }

  Future<void> _deleteSingle(DhikrRecord item) async {
    final List<DhikrRecord> updated =
        _allAdhkar.where((e) => e.id != item.id).toList();
    await AdhkarRepository.saveAll(updated);
    if (mounted) {
      setState(() => _allAdhkar = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("تم حذف الذكر")),
      );
    }
  }

  Future<void> _restoreDefaultAdhkar() async {
    await _stopAllAudio();
    final List<DhikrRecord> restored = await AdhkarRepository.restoreDefaults();
    if (mounted) {
      setState(() => _allAdhkar = restored);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("تمت استعادة الأذكار الافتراضية الكاملة")),
      );
    }
  }

  void _openCategorySettingsSheet(String activeCategory) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  "إعدادات قائمة $activeCategory",
                  style: CleanArabicTypography.heading(
                    fontSize: 17,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(Icons.add_circle_outline_rounded,
                      color: colorScheme.secondary),
                  title: const Text("إضافة ذكر جديد إلى هذه القائمة"),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openEditorDialog(defaultCategory: activeCategory);
                  },
                ),
                if (widget.showOpenWindowButton &&
                    widget.onOpenStandaloneWindow != null)
                  ListTile(
                    leading: Icon(Icons.open_in_new_rounded,
                        color: colorScheme.primary),
                    title: const Text("فتح في نافذة مستقلة"),
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onOpenStandaloneWindow!();
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded,
                      color: Color(0xFFD97706)),
                  title: const Text("استعادة الأذكار الافتراضية"),
                  onTap: () {
                    Navigator.pop(ctx);
                    _restoreDefaultAdhkar();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int safeIndex =
        widget.initialTabIndex.clamp(0, _categories.length - 1);

    return SafeArea(
      child: DefaultTabController(
        length: _categories.length,
        initialIndex: safeIndex,
        child: Builder(
          builder: (tabContext) {
            return Column(
              children: [
                TabBar(
                  isScrollable: true,
                  labelStyle: CleanArabicTypography.body(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                  unselectedLabelStyle: CleanArabicTypography.body(fontSize: 13.5),
                  tabs: _categories.map((c) => Tab(text: c)).toList(),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : TabBarView(
                          children: _categories.map((cat) {
                            final filtered = _allAdhkar
                                .where((e) => e.category == cat)
                                .toList();
                            return _buildAdhkarList(filtered, cat);
                          }).toList(),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAdhkarList(List<DhikrRecord> adhkarList, String categoryName) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isPlayingThisFull =
        _isSequencePlaying && _sequenceLabel == categoryName;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Card(
            elevation: 0,
            color: colorScheme.primary.withOpacity(0.07),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.18)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              categoryName,
                              style: CleanArabicTypography.heading(
                                color: colorScheme.primary,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              isPlayingThisFull
                                  ? "جاري التشغيل ($_sequenceIndex / $_sequenceTotal) — $_audioStatusText"
                                  : "تشغيل متوافق مع نص الذكر أو حفظ للعمل بدون إنترنت",
                              style: CleanArabicTypography.body(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: "إعدادات القائمة",
                        icon: Icon(
                          Icons.settings_rounded,
                          color: colorScheme.primary,
                        ),
                        onPressed: () =>
                            _openCategorySettingsSheet(categoryName),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: adhkarList.isEmpty
                              ? null
                              : () => _playFullCategoryAdhkar(
                                  adhkarList, categoryName),
                          icon: Icon(
                            isPlayingThisFull
                                ? Icons.stop_circle_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            isPlayingThisFull ? "إيقاف" : "تشغيل الكل",
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: (_isDownloadingOffline || adhkarList.isEmpty)
                              ? null
                              : () => _downloadCategoryOffline(
                                  adhkarList, categoryName),
                          icon: const Icon(Icons.offline_pin_rounded, size: 18),
                          label: Text(
                            _isDownloadingOffline
                                ? "جاري الحفظ..."
                                : "حفظ بدون نت",
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_offlineDownloadStatus.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      _offlineDownloadStatus,
                      style: CleanArabicTypography.body(
                        fontSize: 11.5,
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: adhkarList.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("لا توجد أذكار في هذا القسم حالياً",
                          style: CleanArabicTypography.body()),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: () =>
                            _openEditorDialog(defaultCategory: categoryName),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text("إضافة ذكر هنا"),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  itemCount: adhkarList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final dhikr = adhkarList[index];
                    final bool isCurrentPlaying =
                        _isPlaying && _playingId == dhikr.id;

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: isCurrentPlaying
                              ? colorScheme.secondary
                              : colorScheme.primary.withOpacity(0.14),
                          width: isCurrentPlaying ? 1.8 : 1.0,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dhikr.text,
                              style: CleanArabicTypography.dhikr(
                                fontSize: (20 *
                                        (MuslimAdhkarApp.of(context)
                                                ?.fontScale ??
                                            1.0))
                                    .toDouble(),
                              ),
                            ),

                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    "العدد: ${dhikr.count}",
                                    style: CleanArabicTypography.body(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: "استماع",
                                      icon: Icon(
                                        isCurrentPlaying
                                            ? Icons.pause_circle_filled_rounded
                                            : Icons.volume_up_rounded,
                                        color: colorScheme.secondary,
                                      ),
                                      onPressed: () => _toggleAudio(dhikr),
                                    ),
                                    if (dhikr.isCustom) ...[
                                      IconButton(
                                        tooltip: "تعديل",
                                        icon: const Icon(
                                          Icons.edit_rounded,
                                          size: 20,
                                        ),
                                        onPressed: () => _openEditorDialog(
                                          existing: dhikr,
                                          defaultCategory: categoryName,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: "حذف",
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => _deleteSingle(dhikr),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            if (dhikr.reward.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                dhikr.reward,
                                style: CleanArabicTypography.body(
                                  color: AppColors.lightSubtext,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class QiblaAndPrayerTab extends StatefulWidget {
  const QiblaAndPrayerTab({super.key});

  @override
  State<QiblaAndPrayerTab> createState() => _QiblaAndPrayerTabState();
}

class _QiblaAndPrayerTabState extends State<QiblaAndPrayerTab> {
  static const EventChannel _compassEvents =
      EventChannel('azkari/compass_heading_stream');
  static const MethodChannel _compassMethods =
      MethodChannel('azkari/compass_heading_methods');

  double _lat = PrayerAndHijriService.defaultLat;
  double _lng = PrayerAndHijriService.defaultLng;
  String _city = PrayerAndHijriService.defaultCity;
  int _hijriOffset = 0;

  String _compassMode = 'sensor';
  double? _sensorHeadingDeg;
  bool _hasSensorReading = false;
  bool _needsCalibration = false;
  double _manualNorthHeadingDeg = 0.0;
  double _lastAlignedDeg = -999;
  StreamSubscription<dynamic>? _headingSub;

  final List<Map<String, dynamic>> _presetCities = [
    {'name': 'إب — الظهار', 'lat': 13.9667, 'lng': 44.1833},
    {'name': 'صنعاء', 'lat': 15.3694, 'lng': 44.1910},
    {'name': 'عدن', 'lat': 12.7855, 'lng': 45.0187},
    {'name': 'تعز', 'lat': 13.5780, 'lng': 44.0219},
    {'name': 'مكة المكرمة', 'lat': 21.4225, 'lng': 39.8262},
    {'name': 'المدينة المنورة', 'lat': 24.5247, 'lng': 39.5692},
    {'name': 'الرياض', 'lat': 24.7136, 'lng': 46.6753},
    {'name': 'القاهرة', 'lat': 30.0444, 'lng': 31.2357},
  ];

  @override
  void initState() {
    super.initState();
    _loadConfig();
    _initCompassSensorStream();
  }

  Future<void> _loadConfig() async {
    final cfg = await PrayerAndHijriService.loadLocationConfig();
    if (mounted) {
      setState(() {
        _lat = cfg['lat'] as double;
        _lng = cfg['lng'] as double;
        _city = cfg['city'] as String;
        _hijriOffset = cfg['hijriOffset'] as int;
      });
    }
  }

  void _initCompassSensorStream() {
    _headingSub = _compassEvents.receiveBroadcastStream().listen(
      (event) {
        if (!mounted) return;
        double? rawDeg;
        bool calNeeded = false;

        if (event is num) {
          rawDeg = event.toDouble();
        } else if (event is Map) {
          final v = event['heading'] ??
              event['trueHeading'] ??
              event['magneticHeading'];
          if (v is num) rawDeg = v.toDouble();
          calNeeded = event['needsCalibration'] == true ||
              event['accuracy'] == 'low' ||
              event['accuracy'] == 'unreliable';
        }

        if (rawDeg != null && rawDeg.isFinite) {
          final double normalized = (rawDeg % 360.0 + 360.0) % 360.0;
          final double smoothed = _sensorHeadingDeg == null
              ? normalized
              : _smoothAngle(_sensorHeadingDeg!, normalized, alpha: 0.25);

          setState(() {
            _sensorHeadingDeg = smoothed;
            _hasSensorReading = true;
            _needsCalibration = calNeeded;
          });

          if (_compassMode == 'sensor') {
            _checkQiblaAlignmentHaptic(smoothed);
          }
        }
      },
      onError: (_) {
        if (mounted) {
          setState(() {
            _hasSensorReading = false;
          });
        }
      },
    );
  }

  double _smoothAngle(double prev, double next, {required double alpha}) {
    double diff = ((next - prev + 540.0) % 360.0) - 180.0;
    return (prev + diff * alpha + 360.0) % 360.0;
  }

  void _checkQiblaAlignmentHaptic(double currentHeading) {
    final double qibla =
        PrayerAndHijriService.calculateQiblaBearing(_lat, _lng);
    final double delta =
        (((qibla - currentHeading + 540.0) % 360.0) - 180.0).abs();
    if (delta <= 3.0 && (currentHeading - _lastAlignedDeg).abs() > 12.0) {
      _lastAlignedDeg = currentHeading;
      HapticFeedback.mediumImpact();
    }
  }

  Future<void> _requestCalibrationHelp() async {
    try {
      await _compassMethods.invokeMethod('calibrateCompass');
    } catch (_) {}
    if (!_hasSensorReading && mounted) {
      final double sunNow = _calculateSunAzimuth(DateTime.now(), _lat, _lng);
      setState(() {
        _manualNorthHeadingDeg = sunNow;
        _compassMode = 'manual';
      });
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "حرّك الهاتف على شكل (8) في الهواء بعيداً عن المعادن، أو استخدم التدوير اليدوي/الشمس.",
        ),
      ),
    );
  }

  Future<void> _applyCity(Map<String, dynamic> preset) async {
    final double newLat = preset['lat'] as double;
    final double newLng = preset['lng'] as double;
    final String newCity = preset['name'] as String;
    await PrayerAndHijriService.saveLocationConfig(
      lat: newLat,
      lng: newLng,
      city: newCity,
      hijriOffset: _hijriOffset,
    );
    if (mounted) {
      setState(() {
        _lat = newLat;
        _lng = newLng;
        _city = newCity;
      });
    }
  }

  Future<void> _updateHijriOffset(int delta) async {
    final int nextOffset = (_hijriOffset + delta).clamp(-2, 2);
    await PrayerAndHijriService.saveLocationConfig(
      lat: _lat,
      lng: _lng,
      city: _city,
      hijriOffset: nextOffset,
    );
    if (mounted) setState(() => _hijriOffset = nextOffset);
  }

  double _calculateSunAzimuth(DateTime now, double lat, double lng) {
    final int doy = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final double tzHours = now.timeZoneOffset.inMinutes / 60.0;
    final double b = (2 * math.pi / 365.0) * (doy - 81);
    final double eotMinutes =
        9.87 * math.sin(2 * b) - 7.53 * math.cos(b) - 1.5 * math.sin(b);
    final double decl = (23.44 * math.pi / 180.0) *
        math.sin((2 * math.pi / 365.0) * (doy - 81));

    final double localHours =
        now.hour + now.minute / 60.0 + now.second / 3600.0;
    final double solarTimeHours =
        localHours + (eotMinutes / 60.0) + ((lng - 15.0 * tzHours) / 15.0);
    final double hourAngle = (solarTimeHours - 12.0) * 15.0 * math.pi / 180.0;
    final double latRad = lat * math.pi / 180.0;

    final double sinAlt = math.sin(latRad) * math.sin(decl) +
        math.cos(latRad) * math.cos(decl) * math.cos(hourAngle);
    final double alt = math.asin(sinAlt.clamp(-1.0, 1.0));

    final double cosAz = (math.sin(decl) - math.sin(alt) * math.sin(latRad)) /
        (math.cos(alt) * math.cos(latRad) + 1e-9);
    double azDeg = math.acos(cosAz.clamp(-1.0, 1.0)) * 180.0 / math.pi;
    if (math.sin(hourAngle) > 0) {
      azDeg = 360.0 - azDeg;
    }
    return (azDeg + 360.0) % 360.0;
  }

  double _calculateDistanceToKaabaKm(double lat, double lng) {
    const double kaabaLat = 21.4225;
    const double kaabaLng = 39.8262;
    const double r = 6371.0;
    final double dLat = (kaabaLat - lat) * math.pi / 180.0;
    final double dLng = (kaabaLng - lng) * math.pi / 180.0;
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat * math.pi / 180.0) *
            math.cos(kaabaLat * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  String _cardinalArabicName(double bearing) {
    if (bearing >= 337.5 || bearing < 22.5) return 'الشمال';
    if (bearing < 67.5) return 'الشمال الشرقي';
    if (bearing < 112.5) return 'الشرق';
    if (bearing < 157.5) return 'الجنوب الشرقي';
    if (bearing < 202.5) return 'الجنوب';
    if (bearing < 247.5) return 'الجنوب الغربي';
    if (bearing < 292.5) return 'الغرب';
    return 'الشمال الغربي';
  }

  @override
  void dispose() {
    _headingSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final DateTime now = DateTime.now();
    final String hijriDate =
        PrayerAndHijriService.formatHijriDate(now, dayOffset: _hijriOffset);
    final String weekday = PrayerAndHijriService.arabicWeekdayName(now);
    final double qiblaBearing =
        PrayerAndHijriService.calculateQiblaBearing(_lat, _lng);
    final double sunAzimuth = _calculateSunAzimuth(now, _lat, _lng);
    final double distanceKm = _calculateDistanceToKaabaKm(_lat, _lng);
    final String directionText = _cardinalArabicName(qiblaBearing);

    final String effectiveMode =
        (_compassMode == 'sensor' && _hasSensorReading && _sensorHeadingDeg != null)
            ? 'sensor'
            : (_compassMode == 'manual' ? 'manual' : 'sun');

    final double activeNorthRef = effectiveMode == 'sensor'
        ? (_sensorHeadingDeg ?? 0.0)
        : (effectiveMode == 'sun' ? sunAzimuth : _manualNorthHeadingDeg);

    final double dialRotationDeg = -activeNorthRef;
    final double relativeQiblaDeg =
        (qiblaBearing - activeNorthRef + 360.0) % 360.0;
    final double relativeSunDeg =
        (sunAzimuth - activeNorthRef + 360.0) % 360.0;

    final double alignErrorDeg =
        (((qiblaBearing - activeNorthRef + 540.0) % 360.0) - 180.0).abs();
    final bool isAligned = alignErrorDeg <= 4.0;

    final Map<String, DateTime> prayers =
        PrayerAndHijriService.calculatePrayerTimes(
      date: now,
      lat: _lat,
      lng: _lng,
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "بوصلة القبلة والمواقيت",
                style: CleanArabicTypography.heading(fontSize: 19),
              ),
              IconButton(
                tooltip: "معايرة البوصلة",
                onPressed: _requestCalibrationHelp,
                icon: Icon(Icons.sync_rounded, color: colorScheme.primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(
                color: isAligned
                    ? const Color(0xFF059669)
                    : colorScheme.primary.withOpacity(0.25),
                width: isAligned ? 2.2 : 1.2,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text("حساس البوصلة"),
                          selected: _compassMode == 'sensor',
                          onSelected: (_) =>
                              setState(() => _compassMode = 'sensor'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text("محاذاة الشمس"),
                          selected: _compassMode == 'sun',
                          onSelected: (_) =>
                              setState(() => _compassMode = 'sun'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text("تدوير يدوي"),
                          selected: _compassMode == 'manual',
                          onSelected: (_) =>
                              setState(() => _compassMode = 'manual'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "القبلة: ${qiblaBearing.toStringAsFixed(1)}° ($directionText)",
                        style: CleanArabicTypography.body(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        "${distanceKm.toStringAsFixed(0)} كم لمكة",
                        style: CleanArabicTypography.body(
                          color: const Color(0xFF059669),
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onPanUpdate: (details) {
                      if (_compassMode != 'manual') {
                        setState(() => _compassMode = 'manual');
                      }
                      setState(() {
                        _manualNorthHeadingDeg =
                            (_manualNorthHeadingDeg + details.delta.dx * 0.9 + 360) %
                                360;
                      });
                    },
                    child: SizedBox(
                      width: 268,
                      height: 268,
                      child: CustomPaint(
                        painter: _ProQiblaCompassPainter(
                          dialRotationDeg: dialRotationDeg,
                          qiblaNeedleDeg: relativeQiblaDeg,
                          sunMarkerDeg: relativeSunDeg,
                          showSunGuide: effectiveMode == 'sun',
                          isAligned: isAligned,
                          primaryColor: colorScheme.primary,
                          qiblaColor: const Color(0xFF059669),
                          neonColor: const Color(0xFF14B8A6),
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAligned
                        ? "أنت الآن متجه نحو القبلة بدقة"
                        : (effectiveMode == 'sensor'
                            ? "الاتجاه الحالي: ${activeNorthRef.toStringAsFixed(0)}° • انحراف القبلة: ${alignErrorDeg.toStringAsFixed(0)}°"
                            : (effectiveMode == 'sun'
                                ? "وجّه أعلى الهاتف نحو الشمس لضبط القبلة فلكياً"
                                : "اسحب القرص لمطابقة الشمال (N) مع اتجاه الشمال")),
                    textAlign: TextAlign.center,
                    style: CleanArabicTypography.body(
                      fontSize: 12.5,
                      fontWeight: isAligned ? FontWeight.w700 : FontWeight.w500,
                      color: isAligned ? const Color(0xFF059669) : null,
                    ),
                  ),
                  if (_compassMode == 'sensor' &&
                      (!_hasSensorReading || _needsCalibration)) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _requestCalibrationHelp,
                      icon: const Icon(Icons.info_outline_rounded, size: 16),
                      label: Text(
                        !_hasSensorReading
                            ? "لم يلتقط حساس الهاتف قراءة بعد — معايرة أو استخدام الشمس"
                            : "يُنصح بمعايرة البوصلة لتقليل التشويش المغناطيسي",
                        style: CleanArabicTypography.body(fontSize: 12),
                      ),
                    ),
                  ],
                  if (_compassMode == 'manual') ...[
                    const SizedBox(height: 6),
                    Slider(
                      value: _manualNorthHeadingDeg,
                      min: 0,
                      max: 360,
                      onChanged: (v) =>
                          setState(() => _manualNorthHeadingDeg = v),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.16)),
            ),
            child: ListTile(
              title: Text(
                "$weekday — $hijriDate",
                style: CleanArabicTypography.heading(
                  fontSize: 16.5,
                  color: colorScheme.primary,
                ),
              ),
              subtitle: Text(
                "ضبط الهلال: ${_hijriOffset >= 0 ? '+$_hijriOffset' : '$_hijriOffset'} يوم",
                style: CleanArabicTypography.body(fontSize: 12),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton(
                    onPressed: () => _updateHijriOffset(-1),
                    child: const Text("-1"),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton(
                    onPressed: () => _updateHijriOffset(1),
                    child: const Text("+1"),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text("اختيار المدينة:",
              style: CleanArabicTypography.heading(fontSize: 15.5)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presetCities.map((c) {
              return ChoiceChip(
                label: Text(c['name'] as String),
                selected: _city == c['name'],
                onSelected: (_) => _applyCity(c),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text("مواقيت الصلاة:",
              style: CleanArabicTypography.heading(fontSize: 15.5)),
          const SizedBox(height: 8),
          ...prayers.entries.map((entry) {
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: colorScheme.primary.withOpacity(0.12)),
              ),
              child: ListTile(
                leading: Icon(Icons.access_time_filled_rounded,
                    color: colorScheme.primary),
                title: Text(entry.key,
                    style:
                        CleanArabicTypography.body(fontWeight: FontWeight.w700)),
                trailing: Text(
                  PrayerAndHijriService.formatTime12h(entry.value),
                  style: CleanArabicTypography.body(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ProQiblaCompassPainter extends CustomPainter {
  final double dialRotationDeg;
  final double qiblaNeedleDeg;
  final double sunMarkerDeg;
  final bool showSunGuide;
  final bool isAligned;
  final Color primaryColor;
  final Color qiblaColor;
  final Color neonColor;
  final bool isDark;

  _ProQiblaCompassPainter({
    required this.dialRotationDeg,
    required this.qiblaNeedleDeg,
    required this.sunMarkerDeg,
    required this.showSunGuide,
    required this.isAligned,
    required this.primaryColor,
    required this.qiblaColor,
    required this.neonColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double outerRadius = math.min(size.width, size.height) / 2 - 6;

    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = isDark ? const Color(0xFF172227) : const Color(0xFFF4F9F8)
        ..style = PaintingStyle.fill,
    );

    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = isAligned ? qiblaColor : primaryColor.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isAligned ? 4.0 : 2.8,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(dialRotationDeg * math.pi / 180.0);

    for (int deg = 0; deg < 360; deg += 5) {
      final double rad = (deg - 90) * math.pi / 180.0;
      final bool isMajor = deg % 30 == 0;
      final bool isCardinal = deg % 90 == 0;
      final double tickLen = isCardinal ? 16 : (isMajor ? 11 : 6);
      final double rStart = outerRadius - 4;
      final double rEnd = rStart - tickLen;

      canvas.drawLine(
        Offset(rStart * math.cos(rad), rStart * math.sin(rad)),
        Offset(rEnd * math.cos(rad), rEnd * math.sin(rad)),
        Paint()
          ..color = deg == 0
              ? Colors.redAccent
              : (isMajor
                  ? primaryColor.withOpacity(0.75)
                  : primaryColor.withOpacity(0.28))
          ..strokeWidth = isCardinal ? 2.6 : (isMajor ? 1.8 : 1.0),
      );

      if (isCardinal) {
        final String label = deg == 0
            ? 'N'
            : (deg == 90 ? 'E' : (deg == 180 ? 'S' : 'W'));
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: deg == 0 ? Colors.redAccent : primaryColor,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final double labelR = outerRadius - 30;
        tp.paint(
          canvas,
          Offset(
            labelR * math.cos(rad) - tp.width / 2,
            labelR * math.sin(rad) - tp.height / 2,
          ),
        );
      }
    }

    canvas.restore();

    canvas.drawCircle(
      center,
      outerRadius * 0.62,
      Paint()
        ..color = primaryColor.withOpacity(0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    if (showSunGuide) {
      final double sRad = (sunMarkerDeg - 90.0) * math.pi / 180.0;
      final Offset sunPos = Offset(
        center.dx + (outerRadius - 14) * math.cos(sRad),
        center.dy + (outerRadius - 14) * math.sin(sRad),
      );
      canvas.drawCircle(
        sunPos,
        13,
        Paint()..color = const Color(0xFFFFB703).withOpacity(0.32),
      );
      canvas.drawCircle(
        sunPos,
        8,
        Paint()..color = const Color(0xFFFFB703),
      );
    }

    final double qRad = (qiblaNeedleDeg - 90.0) * math.pi / 180.0;
    final Offset tip = Offset(
      center.dx + (outerRadius * 0.74) * math.cos(qRad),
      center.dy + (outerRadius * 0.74) * math.sin(qRad),
    );
    final Offset tail = Offset(
      center.dx - (outerRadius * 0.26) * math.cos(qRad),
      center.dy - (outerRadius * 0.26) * math.sin(qRad),
    );

    canvas.drawLine(
      tail,
      tip,
      Paint()
        ..color = qiblaColor
        ..strokeWidth = 5.2
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(
      tip,
      12.0,
      Paint()..color = neonColor.withOpacity(0.35),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: tip, width: 16, height: 16),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF111827),
    );
    canvas.drawLine(
      Offset(tip.dx - 8.0, tip.dy - 2.5),
      Offset(tip.dx + 8.0, tip.dy - 2.5),
      Paint()
        ..color = const Color(0xFFFFD166)
        ..strokeWidth = 2.0,
    );

    canvas.drawCircle(center, 8, Paint()..color = primaryColor);
  }

  @override
  bool shouldRepaint(covariant _ProQiblaCompassPainter oldDelegate) {
    return oldDelegate.dialRotationDeg != dialRotationDeg ||
        oldDelegate.qiblaNeedleDeg != qiblaNeedleDeg ||
        oldDelegate.sunMarkerDeg != sunMarkerDeg ||
        oldDelegate.showSunGuide != showSunGuide ||
        oldDelegate.isAligned != isAligned ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.qiblaColor != qiblaColor ||
        oldDelegate.neonColor != neonColor ||
        oldDelegate.isDark != isDark;
  }
}

class CounterTab extends StatefulWidget {
  const CounterTab({super.key});

  @override
  State<CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<CounterTab>
    with SingleTickerProviderStateMixin {
  int _currentCount = 0;
  int _targetCount = 33;
  double _beadTravel = 0.0;
  bool _soundTickEnabled = true;
  String _selectedDhikr = "سبحان الله وبحمده";
  Map<String, int> _stats = {'tasbeeh': 0, 'istighfar': 0, 'other': 0};
  late final AnimationController _pulseController;

  final List<String> _dhikrOptions = [
    "سبحان الله وبحمده",
    "أستغفر الله العظيم وأتوب إليه",
    "الحمد لله رب العالمين",
    "لا إله إلا الله وحده لا شريك له",
    "اللهم صل وسلم على نبينا محمد",
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _loadStats();
  }

  Future<void> _loadStats() async {
    final s = await AdhkarStatsService.loadStats();
    if (mounted) setState(() => _stats = s);
  }

  Future<void> _incrementCount() async {
    HapticFeedback.lightImpact();
    _pulseController.forward(from: 0.0);

    setState(() {
      _currentCount++;
      _beadTravel += 1.0;
    });

    if (_soundTickEnabled) {
      try {
        SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }

    final updatedStats = await AdhkarStatsService.recordDhikr(_selectedDhikr);
    if (mounted) setState(() => _stats = updatedStats);

    if (_currentCount > 0 && _currentCount % _targetCount == 0) {
      try {
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(duration: 160);
        }
      } catch (_) {}
    }
  }

  void _resetCount() {
    HapticFeedback.mediumImpact();
    setState(() {
      _currentCount = 0;
      _beadTravel = 0.0;
    });
  }

  void _setTarget(int target) {
    setState(() {
      _targetCount = target;
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final int completedRounds =
        _targetCount > 0 ? (_currentCount ~/ _targetCount) : 0;
    final double progress =
        _targetCount > 0 ? (_currentCount % _targetCount) / _targetCount : 0.0;
    final int tasbeehTotal = _stats['tasbeeh'] ?? 0;
    final int istighfarTotal = _stats['istighfar'] ?? 0;
    final int otherTotal = _stats['other'] ?? 0;
    final int grandTotal = tasbeehTotal + istighfarTotal + otherTotal;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF162024) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.22),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text("تسبيح: $tasbeehTotal",
                      style: CleanArabicTypography.body(
                          fontWeight: FontWeight.w700, fontSize: 13.5)),
                  Text("استغفار: $istighfarTotal",
                      style: CleanArabicTypography.body(
                          fontWeight: FontWeight.w700, fontSize: 13.5)),
                  Text("المجموع: $grandTotal",
                      style: CleanArabicTypography.body(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: colorScheme.primary)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF162024) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.22),
                ),
              ),
              child: DropdownButton<String>(
                value: _selectedDhikr,
                isExpanded: true,
                style: CleanArabicTypography.dhikr(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
                underline: const SizedBox.shrink(),
                onChanged: (String? newValue) {
                  if (newValue == null) return;
                  setState(() {
                    _selectedDhikr = newValue;
                    _currentCount = 0;
                    _beadTravel = 0.0;
                    _targetCount = newValue.contains("أستغفر") ? 100 : 33;
                  });
                },
                items:
                    _dhikrOptions.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Center(
                      child: Text(value, textAlign: TextAlign.center),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 6,
                  children: [33, 100, 1000].map((target) {
                    final bool selected = _targetCount == target;
                    return ChoiceChip(
                      label: Text("$target"),
                      selected: selected,
                      selectedColor: colorScheme.primary.withOpacity(0.18),
                      onSelected: (_) => _setTarget(target),
                    );
                  }).toList(),
                ),
                FilterChip(
                  label: const Text("صوت النقرة"),
                  selected: _soundTickEnabled,
                  onSelected: (v) => setState(() => _soundTickEnabled = v),
                ),
              ],
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: _incrementCount,
              onHorizontalDragEnd: (_) => _incrementCount(),
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final double bounce = 1.0 +
                      (math.sin(_pulseController.value * math.pi) * 0.035);
                  return Transform.scale(
                    scale: bounce,
                    child: SizedBox(
                      width: 280,
                      height: 280,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(280, 280),
                            painter: _RealisticTasbeehPainter(
                              beadCount: 22,
                              travelStep: _beadTravel,
                              primaryColor: colorScheme.primary,
                              accentColor: colorScheme.secondary,
                              isDark: isDark,
                            ),
                          ),
                          SizedBox(
                            width: 196,
                            height: 196,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 7,
                              strokeCap: StrokeCap.round,
                              backgroundColor:
                                  colorScheme.primary.withOpacity(0.12),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  colorScheme.secondary),
                            ),
                          ),
                          Container(
                            width: 162,
                            height: 162,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: isDark
                                    ? [
                                        const Color(0xFF1A2A30),
                                        const Color(0xFF111B1F)
                                      ]
                                    : [
                                        Colors.white,
                                        const Color(0xFFF3FAF8)
                                      ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              border: Border.all(
                                color: colorScheme.primary.withOpacity(0.24),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.10),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _currentCount.toString(),
                                  style: CleanArabicTypography.heading(
                                    fontSize: 40,
                                    color: colorScheme.primary,
                                  ),
                                ),
                                Text(
                                  "من $_targetCount",
                                  style: CleanArabicTypography.body(
                                    fontSize: 12.5,
                                    color: AppColors.lightSubtext,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (completedRounds > 0)
                                  Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondary
                                          .withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      "دورات: $completedRounds",
                                      style: CleanArabicTypography.body(
                                        fontSize: 11,
                                        color: colorScheme.secondary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 2),
                                Text(
                                  "اسحب أو اضغط للتسبيح",
                                  style: CleanArabicTypography.body(
                                    fontSize: 10.5,
                                    color: colorScheme.primary.withOpacity(0.75),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _incrementCount,
                  icon: const Icon(Icons.touch_app_rounded),
                  label: const Text("تسبيح"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _resetCount,
                  icon: const Icon(Icons.refresh_rounded, color: Colors.red),
                  label: const Text("تصفير", style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 13),
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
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

class _RealisticTasbeehPainter extends CustomPainter {
  final int beadCount;
  final double travelStep;
  final Color primaryColor;
  final Color accentColor;
  final bool isDark;

  _RealisticTasbeehPainter({
    required this.beadCount,
    required this.travelStep,
    required this.primaryColor,
    required this.accentColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double ringRadius = math.min(size.width, size.height) / 2 - 20;

    // خيط المسبحة الطبيعي
    canvas.drawCircle(
      center,
      ringRadius,
      Paint()
        ..color = isDark
            ? Colors.white.withOpacity(0.16)
            : const Color(0xFF94A3B8).withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    // الإمامة (المئذنة/الخرزة المميزة في الأعلى)
    final Offset imamPos = Offset(center.dx, center.dy - ringRadius - 12);
    canvas.drawCircle(
      imamPos,
      6.5,
      Paint()..color = accentColor,
    );

    final double stepAngle = (2 * math.pi) / beadCount;
    final double phase = travelStep * stepAngle;

    for (int i = 0; i < beadCount; i++) {
      final double angle = -math.pi / 2 + (i * stepAngle) + phase;
      final Offset beadPos = Offset(
        center.dx + ringRadius * math.cos(angle),
        center.dy + ringRadius * math.sin(angle),
      );

      final bool isTopActive =
          (((angle + math.pi / 2) % (2 * math.pi)) + (2 * math.pi)) %
                  (2 * math.pi) <
              stepAngle * 0.65;
      final double radius = isTopActive ? 10.5 : 8.2;

      // ظل خفيف لإعطاء عمق واقعي للحبة
      canvas.drawCircle(
        Offset(beadPos.dx + 1.2, beadPos.dy + 2.2),
        radius,
        Paint()..color = Colors.black.withOpacity(0.18),
      );

      // جسم حبة التسبيح بتدرج لوني واقعي
      final Rect beadRect = Rect.fromCircle(center: beadPos, radius: radius);
      final Color baseCol = isTopActive ? accentColor : primaryColor;
      canvas.drawCircle(
        beadPos,
        radius,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            radius: 0.9,
            colors: [
              Color.lerp(baseCol, Colors.white, 0.35) ?? baseCol,
              baseCol,
              Color.lerp(baseCol, Colors.black, 0.32) ?? baseCol,
            ],
          ).createShader(beadRect),
      );

      // لمعة صغيرة أعلى الحبة
      canvas.drawCircle(
        Offset(beadPos.dx - radius * 0.28, beadPos.dy - radius * 0.28),
        radius * 0.24,
        Paint()..color = Colors.white.withOpacity(0.55),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RealisticTasbeehPainter oldDelegate) {
    return oldDelegate.beadCount != beadCount ||
        oldDelegate.travelStep != travelStep ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.isDark != isDark;
  }
}

class NotificationsTab extends StatefulWidget {
  const NotificationsTab({super.key});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  bool _generalNotifications = true;
  bool _periodicNotifications = true;
  bool _overlayEnabled = true;
  bool _noTimeLimit = true;
  bool _notificationSoundEnabled = true;
  bool _notificationVibrationEnabled = true;
  int _intervalMinutes = 15;
  int _morningHour = 7;
  int _morningMinute = 0;
  int _eveningHour = 17;
  int _eveningMinute = 0;
  String _overlayPosition = 'top';
  bool _previewVisible = false;
  String _previewTitle = "ذكر الله";
  String _previewBody = "سبحان الله وبحمده، سبحان الله العظيم";
  bool _systemOverlayGranted = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
    _refreshOverlayPermissionStatus();
  }

  Future<void> _refreshOverlayPermissionStatus() async {
    final bool granted =
        await SystemOverlayPermissionHelper.isOverlayPermissionGranted();
    if (mounted) {
      setState(() {
        _systemOverlayGranted = granted;
      });
    }
  }

  Future<void> _loadNotificationSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _generalNotifications = prefs.getBool('generalNotifications') ?? true;
      _periodicNotifications = prefs.getBool('periodicNotifications') ?? true;
      _overlayEnabled = prefs.getBool('overlayNotificationsEnabled') ?? true;
      _noTimeLimit = prefs.getBool('notificationNoTimeLimit') ?? true;
      _notificationSoundEnabled =
          prefs.getBool('notificationSoundEnabled') ?? true;
      _notificationVibrationEnabled =
          prefs.getBool('notificationVibrationEnabled') ?? true;
      _intervalMinutes = prefs.getInt('intervalMinutes') ?? 15;
      _morningHour = prefs.getInt('morningHour') ?? 7;
      _morningMinute = prefs.getInt('morningMinute') ?? 0;
      _eveningHour = prefs.getInt('eveningHour') ?? 17;
      _eveningMinute = prefs.getInt('eveningMinute') ?? 0;
      _overlayPosition = prefs.getString('overlayPosition') ?? 'top';
    });
  }

  Future<void> _saveAndReschedule(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is int) await prefs.setInt(key, value);
    if (value is String) await prefs.setString(key, value);

    final bool noTime = prefs.getBool('notificationNoTimeLimit') ?? true;
    final String pos = prefs.getString('overlayPosition') ?? 'top';

    await SystemOverlayPermissionHelper.scheduleExactAdhkarTimes(
      morningHour: prefs.getInt('morningHour') ?? _morningHour,
      morningMinute: prefs.getInt('morningMinute') ?? _morningMinute,
      eveningHour: prefs.getInt('eveningHour') ?? _eveningHour,
      eveningMinute: prefs.getInt('eveningMinute') ?? _eveningMinute,
      intervalMinutes: prefs.getInt('intervalMinutes') ?? _intervalMinutes,
      enabled: (prefs.getBool('generalNotifications') ?? true) &&
          (prefs.getBool('overlayNotificationsEnabled') ?? true),
      noTimeLimit: noTime,
      position: pos,
    );
    try {
      await NotificationService.rescheduleAll();
    } catch (_) {}
  }

  Future<void> _pickMorningTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _morningHour, minute: _morningMinute),
    );
    if (picked != null) {
      setState(() {
        _morningHour = picked.hour;
        _morningMinute = picked.minute;
      });
      await _saveAndReschedule('morningHour', picked.hour);
      await _saveAndReschedule('morningMinute', picked.minute);
    }
  }

  Future<void> _pickEveningTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _eveningHour, minute: _eveningMinute),
    );
    if (picked != null) {
      setState(() {
        _eveningHour = picked.hour;
        _eveningMinute = picked.minute;
      });
      await _saveAndReschedule('eveningHour', picked.hour);
      await _saveAndReschedule('eveningMinute', picked.minute);
    }
  }

  String _fmtHourMin(int h, int m) {
    final dt = DateTime(2026, 1, 1, h, m);
    return PrayerAndHijriService.formatTime12h(dt);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(20.0),
            children: [
              Text(
                "الإشعارات وأذكار الصباح والمساء",
                style: CleanArabicTypography.heading(fontSize: 20),
              ),
              const SizedBox(height: 6),
              Text(
                "إشعار أبيض أنيق يظهر داخل التطبيق وفوق التطبيقات الأخرى مع جدولة أذكار الصباح والمساء.",
                style: CleanArabicTypography.body(
                  fontSize: 13,
                  color: AppColors.lightSubtext,
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: Text("تفعيل الإشعار والظهور فوق التطبيقات",
                    style:
                        CleanArabicTypography.body(fontWeight: FontWeight.w700)),
                value: _generalNotifications && _overlayEnabled,
                onChanged: (bool value) {
                  setState(() {
                    _generalNotifications = value;
                    _overlayEnabled = value;
                    _periodicNotifications = value;
                  });
                  _saveAndReschedule('generalNotifications', value);
                  _saveAndReschedule('overlayNotificationsEnabled', value);
                  _saveAndReschedule('periodicNotifications', value);
                },
              ),
              ListTile(
                leading: const Icon(Icons.wb_sunny_rounded,
                    color: Color(0xFFD97706)),
                title: Text("وقت إشعار أذكار الصباح",
                    style:
                        CleanArabicTypography.body(fontWeight: FontWeight.w700)),
                subtitle: Text(_fmtHourMin(_morningHour, _morningMinute)),
                trailing: TextButton(
                  onPressed: _pickMorningTime,
                  child: const Text("تغيير"),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.nights_stay_rounded,
                    color: Color(0xFF0284C7)),
                title: Text("وقت إشعار أذكار المساء",
                    style:
                        CleanArabicTypography.body(fontWeight: FontWeight.w700)),
                subtitle: Text(_fmtHourMin(_eveningHour, _eveningMinute)),
                trailing: TextButton(
                  onPressed: _pickEveningTime,
                  child: const Text("تغيير"),
                ),
              ),
              SwitchListTile(
                title: Text("إظهار بدون وقت محدد",
                    style:
                        CleanArabicTypography.body(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  _noTimeLimit
                      ? "مفعّل: يظهر عند الطلب أو البقاء فوق الشاشة دون التقيد بوقت"
                      : "موقّت: يتكرر تلقائياً كل $_intervalMinutes دقيقة",
                  style: CleanArabicTypography.body(fontSize: 12),
                ),
                value: _noTimeLimit,
                onChanged: (bool value) {
                  setState(() => _noTimeLimit = value);
                  _saveAndReschedule('notificationNoTimeLimit', value);
                },
              ),
              if (!_noTimeLimit)
                ListTile(
                  title: Text("الفترة الزمنية عند التفعيل بالوقت:",
                      style: CleanArabicTypography.body()),
                  trailing: DropdownButton<int>(
                    value: _intervalMinutes,
                    items: const [
                      DropdownMenuItem(value: 5, child: Text("5 دقائق")),
                      DropdownMenuItem(value: 15, child: Text("15 دقيقة")),
                      DropdownMenuItem(value: 30, child: Text("30 دقيقة")),
                      DropdownMenuItem(value: 60, child: Text("60 دقيقة")),
                    ],
                    onChanged: (int? val) {
                      if (val != null) {
                        setState(() => _intervalMinutes = val);
                        _saveAndReschedule('intervalMinutes', val);
                      }
                    },
                  ),
                ),
              ListTile(
                title: Text("مكان الإشعار على الشاشة:",
                    style:
                        CleanArabicTypography.body(fontWeight: FontWeight.w700)),
                trailing: DropdownButton<String>(
                  value: _overlayPosition,
                  items: const [
                    DropdownMenuItem(value: 'top', child: Text("أعلى")),
                    DropdownMenuItem(value: 'center', child: Text("وسط")),
                    DropdownMenuItem(value: 'bottom', child: Text("أسفل")),
                  ],
                  onChanged: (String? val) {
                    if (val != null) {
                      setState(() => _overlayPosition = val);
                      _saveAndReschedule('overlayPosition', val);
                    }
                  },
                ),
              ),
              SwitchListTile(
                title: Text("صوت التنبيه", style: CleanArabicTypography.body()),
                value: _notificationSoundEnabled,
                onChanged: (bool value) {
                  setState(() => _notificationSoundEnabled = value);
                  _saveAndReschedule('notificationSoundEnabled', value);
                },
              ),
              SwitchListTile(
                title: Text("اهتزاز التنبيه",
                    style: CleanArabicTypography.body()),
                value: _notificationVibrationEnabled,
                onChanged: (bool value) {
                  setState(() => _notificationVibrationEnabled = value);
                  _saveAndReschedule('notificationVibrationEnabled', value);
                },
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  const morningMsg =
                      "أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له.";
                  await SystemOverlayPermissionHelper.showSystemOverlayAdhkar(
                    title: "أذكار الصباح",
                    body: morningMsg,
                    position: _overlayPosition,
                    noTimeLimit: _noTimeLimit,
                    isMorningEvening: true,
                  );
                  if (mounted) {
                    setState(() {
                      _previewTitle = "أذكار الصباح";
                      _previewBody = morningMsg;
                      _previewVisible = true;
                    });
                  }
                },
                icon: const Icon(Icons.wb_sunny_rounded),
                label: const Text("اختبار إشعار أذكار الصباح فوق التطبيقات"),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: () async {
                  const eveningMsg =
                      "أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له.";
                  await SystemOverlayPermissionHelper.showSystemOverlayAdhkar(
                    title: "أذكار المساء",
                    body: eveningMsg,
                    position: _overlayPosition,
                    noTimeLimit: _noTimeLimit,
                    isMorningEvening: true,
                  );
                  if (mounted) {
                    setState(() {
                      _previewTitle = "أذكار المساء";
                      _previewBody = eveningMsg;
                      _previewVisible = true;
                    });
                  }
                },
                icon: const Icon(Icons.nights_stay_rounded),
                label: const Text("اختبار إشعار أذكار المساء فوق التطبيقات"),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  await SystemOverlayPermissionHelper
                      .openDisplayOverAppsSettings();
                  await Future<void>.delayed(
                      const Duration(milliseconds: 500));
                  await _refreshOverlayPermissionStatus();
                },
                icon: Icon(
                  _systemOverlayGranted
                      ? Icons.verified_rounded
                      : Icons.layers_rounded,
                ),
                label: Text(
                  _systemOverlayGranted
                      ? "صلاحية الظهور فوق التطبيقات: مفعّلة"
                      : "تفعيل صلاحية الظهور فوق التطبيقات",
                ),
              ),
            ],
          ),
          if (_previewVisible)
            ElegantWhiteDhikrBanner(
              title: _previewTitle,
              bodyText: _previewBody,
              badgeText: "إشعار أبيض أنيق • فوق التطبيقات",
              position: _overlayPosition,
              onClose: () {
                setState(() => _previewVisible = false);
                SystemOverlayPermissionHelper.dismissSystemOverlayAdhkar();
              },
            ),
        ],
      ),
    );
  }
}

class SettingsTab extends StatefulWidget {
  final VoidCallback onOpenAdhkarWindow;
  final VoidCallback onOpenWirdPage;

  const SettingsTab({
    super.key,
    required this.onOpenAdhkarWindow,
    required this.onOpenWirdPage,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  double _fontScale = 1.0;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _fontScale = (prefs.getDouble('fontScale') ?? 1.0).clamp(0.8, 1.8);
      final int idx = prefs.getInt('themeMode') ?? 0;
      _themeMode = (idx >= 0 && idx < ThemeMode.values.length)
          ? ThemeMode.values[idx]
          : ThemeMode.system;
    });
  }

  Future<void> _applyFontScale(double value) async {
    final double clamped = value.clamp(0.8, 1.8);
    setState(() => _fontScale = clamped);
    await MuslimAdhkarApp.of(context)?.updateSettings(_themeMode, clamped);
  }

  Future<void> _shareApp(BuildContext context) async {
    await Share.share(
      'تطبيق أذكاري — رفيقك اليومي للأذكار، التسبيح، ورد اليوم، وبوصلة القبلة.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          Text(
            "الإعدادات",
            style: CleanArabicTypography.heading(fontSize: 22),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.16)),
            ),
            child: ListTile(
              leading: Icon(Icons.calendar_month_rounded,
                  color: colorScheme.primary),
              title: Text("ورد اليوم وخطة 30 يوماً",
                  style:
                      CleanArabicTypography.body(fontWeight: FontWeight.w700)),
              subtitle: Text("إدارة الورد اليومي ومتابعة 30 يوماً",
                  style: CleanArabicTypography.body(fontSize: 12.5)),
              trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
              onTap: widget.onOpenWirdPage,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.secondary.withOpacity(0.16)),
            ),
            child: ListTile(
              leading: Icon(Icons.open_in_new_rounded,
                  color: colorScheme.secondary),
              title: Text("نافذة الأذكار المستقلة",
                  style:
                      CleanArabicTypography.body(fontWeight: FontWeight.w700)),
              subtitle: Text("إضافة، تعديل، أو استعادة الأذكار",
                  style: CleanArabicTypography.body(fontSize: 12.5)),
              trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
              onTap: widget.onOpenAdhkarWindow,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF162024) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colorScheme.primary.withOpacity(0.20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "حجم الخط الواضح",
                      style: CleanArabicTypography.body(
                          fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    Text(
                      "${(_fontScale * 100).toInt()}%",
                      style: CleanArabicTypography.body(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _fontScale.clamp(0.8, 1.8),
                  min: 0.8,
                  max: 1.8,
                  divisions: 10,
                  onChanged: (double value) => _applyFontScale(value),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text("عادي (100%)"),
                      selected: (_fontScale - 1.0).abs() < 0.05,
                      onSelected: (_) => _applyFontScale(1.0),
                    ),
                    ChoiceChip(
                      label: const Text("كبير (130%)"),
                      selected: (_fontScale - 1.3).abs() < 0.05,
                      onSelected: (_) => _applyFontScale(1.3),
                    ),
                    ChoiceChip(
                      label: const Text("كبار السن (160%)"),
                      selected: (_fontScale - 1.6).abs() < 0.05,
                      onSelected: (_) => _applyFontScale(1.6),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.16)),
            ),
            child: ListTile(
              title: Text("المظهر",
                  style:
                      CleanArabicTypography.body(fontWeight: FontWeight.w700)),
              subtitle: DropdownButton<ThemeMode>(
                value: _themeMode,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                onChanged: (ThemeMode? newValue) {
                  if (newValue != null) {
                    setState(() => _themeMode = newValue);
                    MuslimAdhkarApp.of(context)
                        ?.updateSettings(newValue, _fontScale);
                  }
                },
                items: const [
                  DropdownMenuItem(
                      value: ThemeMode.system, child: Text("نظام الهاتف")),
                  DropdownMenuItem(value: ThemeMode.light, child: Text("فاتح")),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text("داكن")),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _shareApp(context),
            icon: const Icon(Icons.share_rounded),
            label: const Text("مشاركة التطبيق"),
          ),
        ],
      ),
    );
  }
}
