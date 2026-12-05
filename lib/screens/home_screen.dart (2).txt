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

// ============================================================================
// 1. خدمة كاش صوت العفاسي للعمل بدون إنترنت + تحميل جماعي للملفات الصوتية
// ============================================================================
class AlafasyOfflineCacheService {
  // خريطة دقيقة لتلاوات الشيخ مشاري راشد العفاسي حسب السورة / الموضوع
  static const String urlFatiha = 'https://server8.mp3quran.net/afs/001.mp3';
  static const String urlBaqarah = 'https://server8.mp3quran.net/afs/002.mp3';
  static const String urlTawbah = 'https://server8.mp3quran.net/afs/009.mp3';
  static const String urlYunus = 'https://server8.mp3quran.net/afs/010.mp3';
  static const String urlIsra = 'https://server8.mp3quran.net/afs/017.mp3';
  static const String urlKahf = 'https://server8.mp3quran.net/afs/018.mp3';
  static const String urlTaha = 'https://server8.mp3quran.net/afs/020.mp3';
  static const String urlShuara = 'https://server8.mp3quran.net/afs/026.mp3';
  static const String urlSajdah = 'https://server8.mp3quran.net/afs/032.mp3';
  static const String urlDukhan = 'https://server8.mp3quran.net/afs/044.mp3';
  static const String urlMulk = 'https://server8.mp3quran.net/afs/067.mp3';
  static const String urlIkhlas = 'https://server8.mp3quran.net/afs/112.mp3';
  static const String urlFalaq = 'https://server8.mp3quran.net/afs/113.mp3';
  static const String urlNas = 'https://server8.mp3quran.net/afs/114.mp3';

  static List<String> buildFallbackUrls(String primaryUrl) {
    final String clean = primaryUrl.trim().isNotEmpty ? primaryUrl.trim() : urlBaqarah;
    final List<String> candidates = [
      clean,
      clean.replaceFirst('https://server8.mp3quran.net/afs/', 'https://server12.mp3quran.net/afs/'),
      clean.replaceFirst('https://server8.mp3quran.net/afs/', 'https://server6.mp3quran.net/afs/'),
      urlIkhlas,
      urlBaqarah,
      urlFatiha,
    ];
    return candidates.where((u) => u.isNotEmpty).toSet().toList();
  }

  static String resolveAccurateAlafasyUrl({
    required String category,
    required String text,
    String fallbackUrl = urlBaqarah,
  }) {
    final String t = text;
    if (t.contains('الفاتحة') || t.contains('الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ')) {
      return urlFatiha;
    }
    if (t.contains('الكرسي') || t.contains('لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ')) {
      return urlBaqarah;
    }
    if (t.contains('خواتيم سورة البقرة') || t.contains('آمَنَ الرَّسُولُ')) {
      return urlBaqarah;
    }
    if (t.contains('التوبة') || t.contains('وَيَشْفِ صُدُورَ قَوْمٍ مُؤْمِنِينَ')) {
      return urlTawbah;
    }
    if (t.contains('يونس') || t.contains('إِنَّ اللَّهَ سَيُبْطِلُهُ')) {
      return urlYunus;
    }
    if (t.contains('الإسراء') || t.contains('وَنُنَزِّلُ مِنَ الْقُرْآنِ مَا هُوَ شِفَاءٌ')) {
      return urlIsra;
    }
    if (t.contains('الكهف')) {
      return urlKahf;
    }
    if (t.contains('طه') || t.contains('وَلَا يُفْلِحُ السَّاحِرُ حَيْثُ أَتَى')) {
      return urlTaha;
    }
    if (t.contains('الشعراء') || t.contains('وَإِذَا مَرِضْتُ فَهُوَ يَشْفِينِ')) {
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
    if (t.contains('الإخلاص') || t.contains('قُلْ هُوَ اللَّهُ أَحَدٌ')) {
      return urlIkhlas;
    }
    if (t.contains('الفلق') || t.contains('قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ')) {
      return urlFalaq;
    }
    if (t.contains('الناس') || t.contains('قُلْ أَعُوذُ بِرَبِّ النَّاسِ')) {
      return urlNas;
    }
    if (category == 'أذكار المساء') {
      return urlNas;
    }
    if (category == 'أذكار الصباح') {
      return urlBaqarah;
    }
    return fallbackUrl.trim().isNotEmpty ? fallbackUrl.trim() : urlBaqarah;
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
          final HttpClientRequest request = await client.getUrl(Uri.parse(url));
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
      onStatus?.call("تلاوة صوتية بصوت مشاري العفاسي (أوفلاين)");
      return sources;
    }

    for (final String candidate in urls) {
      final File localFile = await _cacheFileForUrl(candidate);
      final HttpClient client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 4);
      try {
        final HttpClientRequest request = await client.getUrl(Uri.parse(candidate));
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

    onStatus?.call("تشغيل تلاوة مشاري العفاسي");
    for (final String candidate in urls) {
      sources.add(UrlSource(candidate));
    }
    return sources;
  }
}

// ============================================================================
// 2. خدمة التاريخ الهجري ومواقيت الصلاة حسب الموقع (إب / الظهار افتراضياً + تعديل حر)
// ============================================================================
class PrayerAndHijriService {
  static const String _latKey = 'prayer_loc_lat_v1';
  static const String _lngKey = 'prayer_loc_lng_v1';
  static const String _cityKey = 'prayer_loc_city_v1';
  static const String _offsetKey = 'hijri_day_offset_v1';

  // إحداثيات الظهار - إب، اليمن افتراضياً مع إمكانية التخصيص لأي مدينة أو إحداثيات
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
    await prefs.setString(_cityKey, city.trim().isEmpty ? defaultCity : city.trim());
    await prefs.setInt(_offsetKey, hijriOffset);
  }

  // تحويل التاريخ الميلادي إلى هجري (خوارزمية الكويتية التقريبية مع دعم تعديل اليوم -1 / 0 / +1)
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

  // حساب مواقيت الصلاة فلكياً حسب خط العرض والطول والمنطقة الزمنية للجهاز
  static Map<String, DateTime> calculatePrayerTimes({
    required DateTime date,
    required double lat,
    required double lng,
  }) {
    final int doy = _dayOfYear(date);
    final double tzOffsetHours = date.timeZoneOffset.inMinutes / 60.0;

    // معادلة الوقت والميل الشمسي
    final double b = (2 * math.pi / 365.0) * (doy - 81);
    final double eotMinutes =
        9.87 * math.sin(2 * b) - 7.53 * math.cos(b) - 1.5 * math.sin(b);
    final double declination =
        _degToRad(23.44) * math.sin((2 * math.pi / 365.0) * (doy - 81));
    final double latRad = _degToRad(lat);

    // الظهر بتوقيت الساعة العشرية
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

    // الفجر (زاوية 18 درجة) والشروق / المغرب (زاوية -0.833 درجة) والعشاء (زاوية 17 درجة)
    final double dawnAngle = hourAngleForAltitude(-18.0);
    final double horizonAngle = hourAngleForAltitude(-0.833);
    final double ishaAngle = hourAngleForAltitude(-17.0);

    // العصر (المذهب الجمهور: ظل الشيء = مثله + ظله عند الزوال)
    final double shadowFactor =
        1.0 + math.tan((latRad - declination).abs());
    final double asrAltRad = math.atan(1.0 / shadowFactor);
    final double cosAsrH = (math.sin(asrAltRad) -
            math.sin(latRad) * math.sin(declination)) /
        (math.cos(latRad) * math.cos(declination));
    final double asrAngle = _radToDeg(math.acos(cosAsrH.clamp(-1.0, 1.0))) / 15.0;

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
    const List<String> order = ['الفجر', 'الشروق', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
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

  // حساب اتجاه القبلة بالدرجات من الشمال الحقيقي باتجاه عقارب الساعة نحو الكعبة المشرفة (21.4225° N, 39.8262° E)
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

// ============================================================================
// 3. خدمة الظهور فوق التطبيقات وإشعار العمل مع التاريخ الهجري
// ============================================================================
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
    required String periodType,
  }) async {
    try {
      final bool? shown = await _channel.invokeMethod<bool>(
        'showOverlayAdhkar',
        {
          'title': title,
          'body': body,
          'periodType': periodType,
          'circularBadge': periodType == 'morning' || periodType == 'evening',
          'showCloseButton': true,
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
  }) async {
    try {
      await _channel.invokeMethod('scheduleExactAdhkarTimes', {
        'morningHour': morningHour,
        'morningMinute': morningMinute,
        'eveningHour': eveningHour,
        'eveningMinute': eveningMinute,
        'intervalMinutes': intervalMinutes,
        'enabled': enabled,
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
          title: const Text("الظهور فوق التطبيقات في وقته"),
          content: const Text(
            "لتظهر أذكار الصباح والمساء والأذكار الدورية في وقتها المحدد فوق التطبيقات الأخرى، يُفضّل تفعيل صلاحية الظهور فوق التطبيقات.",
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
              child: const Text("فتح إعدادات النظام"),
            ),
          ],
        );
      },
    );
  }
}

// ============================================================================
// 4. الشاشة الرئيسية مع إضافة تبويب القبلة والمواقيت
// ============================================================================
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
        title: const Text("نافذة الأذكار المستقلة"),
      ),
      body: AdhkarLibraryTab(
        initialTabIndex: initialTabIndex,
        showOpenWindowButton: false,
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
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _IslamicGeometricPatternPainter(
                  color: colorScheme.primary.withOpacity(isDark ? 0.045 : 0.04),
                ),
              ),
            ),
          ),
          pages[_selectedIndex],
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: colorScheme.primary.withOpacity(0.10),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.25 : 0.06),
              blurRadius: 14,
              offset: const Offset(0, -4),
            ),
          ],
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
              label: 'التنبيهات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.tune_outlined),
              activeIcon: Icon(Icons.tune_rounded),
              label: 'المزيد',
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
          selectedLabelStyle: GoogleFonts.ibmPlexSansArabic(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: GoogleFonts.ibmPlexSansArabic(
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
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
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
    final idx = dailyStories.indexWhere((s) => s.title == widget.initialStory.title);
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      story.category,
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    "${_currentIndex + 1} / ${dailyStories.length}",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                story.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    Text(
                      story.summary,
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(height: 1.75),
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
                          style: TextStyle(
                            color: colorScheme.secondary,
                            fontWeight: FontWeight.w700,
                            height: 1.5,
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
    this.subtitle = "أَلا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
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
          colors: [
            colorScheme.primary.withOpacity(isDark ? 0.24 : 0.13),
            colorScheme.secondary.withOpacity(isDark ? 0.14 : 0.07),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.all(
          color: colorScheme.primary.withOpacity(0.26),
          width: 1.4,
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              width: 74,
              height: 74,
              child: Image.asset(
                'assets/icon/app_icon.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => CustomPaint(
                  painter: _EngravedMosquePainter(
                    primaryColor: colorScheme.primary,
                    accentColor: colorScheme.secondary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.amiri(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.amiri(
                    fontSize: 16,
                    color: isDark ? Colors.grey[300] : Colors.grey[800],
                    height: 1.3,
                  ),
                ),
                if (hijriBadge != null && hijriBadge!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      hijriBadge!,
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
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

class _EngravedMosquePainter extends CustomPainter {
  final Color primaryColor;
  final Color accentColor;

  _EngravedMosquePainter({
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final bgPaint = Paint()
      ..color = primaryColor.withOpacity(0.11)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.06, w * 0.88, h * 0.88),
        const Radius.circular(20),
      ),
      bgPaint,
    );

    final framePaint = Paint()
      ..color = primaryColor.withOpacity(0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.11, h * 0.11, w * 0.78, h * 0.78),
        const Radius.circular(16),
      ),
      framePaint,
    );

    final mosqueFill = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;

    final engravePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.23, h * 0.54, w * 0.54, h * 0.22),
        const Radius.circular(4),
      ),
      mosqueFill,
    );

    canvas.drawLine(
      Offset(w * 0.28, h * 0.61),
      Offset(w * 0.72, h * 0.61),
      engravePaint,
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.67), w * 0.045, engravePaint);

    final domePath = Path()
      ..moveTo(w * 0.33, h * 0.54)
      ..quadraticBezierTo(w * 0.33, h * 0.30, w * 0.50, h * 0.24)
      ..quadraticBezierTo(w * 0.67, h * 0.30, w * 0.67, h * 0.54)
      ..close();
    canvas.drawPath(domePath, mosqueFill);

    canvas.drawArc(
      Rect.fromLTWH(w * 0.39, h * 0.27, w * 0.22, h * 0.27),
      0,
      math.pi,
      false,
      engravePaint,
    );

    canvas.drawRect(
      Rect.fromLTWH(w * 0.24, h * 0.33, w * 0.06, h * 0.21),
      mosqueFill,
    );
    final minLeftTop = Path()
      ..moveTo(w * 0.24, h * 0.33)
      ..lineTo(w * 0.27, h * 0.23)
      ..lineTo(w * 0.30, h * 0.33)
      ..close();
    canvas.drawPath(minLeftTop, mosqueFill);

    canvas.drawRect(
      Rect.fromLTWH(w * 0.70, h * 0.33, w * 0.06, h * 0.21),
      mosqueFill,
    );
    final minRightTop = Path()
      ..moveTo(w * 0.70, h * 0.33)
      ..lineTo(w * 0.73, h * 0.23)
      ..lineTo(w * 0.76, h * 0.33)
      ..close();
    canvas.drawPath(minRightTop, mosqueFill);

    canvas.drawCircle(
      Offset(w * 0.50, h * 0.18),
      w * 0.032,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _EngravedMosquePainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor;
  }
}

class _IslamicGeometricPatternPainter extends CustomPainter {
  final Color color;

  _IslamicGeometricPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const double step = 92.0;
    for (double y = -step; y < size.height + step; y += step) {
      for (double x = -step; x < size.width + step; x += step) {
        _drawOctagramStar(canvas, Offset(x, y), 22.0, paint);
      }
    }
  }

  void _drawOctagramStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final square1 = Path();
    final square2 = Path();

    for (int i = 0; i < 4; i++) {
      final angle1 = i * math.pi / 2;
      final pt1 = Offset(
        center.dx + radius * math.cos(angle1),
        center.dy + radius * math.sin(angle1),
      );
      if (i == 0) {
        square1.moveTo(pt1.dx, pt1.dy);
      } else {
        square1.lineTo(pt1.dx, pt1.dy);
      }

      final angle2 = (i * math.pi / 2) + (math.pi / 4);
      final pt2 = Offset(
        center.dx + radius * math.cos(angle2),
        center.dy + radius * math.sin(angle2),
      );
      if (i == 0) {
        square2.moveTo(pt2.dx, pt2.dy);
      } else {
        square2.lineTo(pt2.dx, pt2.dy);
      }
    }
    square1.close();
    square2.close();

    canvas.drawPath(square1, paint);
    canvas.drawPath(square2, paint);
    canvas.drawCircle(center, radius * 0.42, paint);
  }

  @override
  bool shouldRepaint(covariant _IslamicGeometricPatternPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _DrawnPeriodCirclePainter extends CustomPainter {
  final Color primaryColor;
  final Color ringColor;

  _DrawnPeriodCirclePainter({
    required this.primaryColor,
    required this.ringColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 4;

    final glowPaint = Paint()
      ..color = ringColor.withOpacity(0.20)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius + 3, glowPaint);

    final circlePaint = Paint()
      ..color = primaryColor.withOpacity(0.14)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, circlePaint);

    final borderPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas.drawCircle(center, radius, borderPaint);

    final dashPaint = Paint()
      ..color = primaryColor.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, radius * 0.78, dashPaint);
  }

  @override
  bool shouldRepaint(covariant _DrawnPeriodCirclePainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.ringColor != ringColor;
  }
}

class DrawnPeriodBadge extends StatelessWidget {
  final bool isMorning;
  final double size;

  const DrawnPeriodBadge({
    super.key,
    required this.isMorning,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    final Color ringColor =
        isMorning ? const Color(0xFFFFB703) : const Color(0xFF00E5FF);
    final Color iconColor =
        isMorning ? const Color(0xFFD97706) : const Color(0xFF0284C7);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DrawnPeriodCirclePainter(
          primaryColor: iconColor,
          ringColor: ringColor,
        ),
        child: Center(
          child: Icon(
            isMorning ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
            color: iconColor,
            size: size * 0.44,
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 5. بيانات الأذكار الكاملة (شاملة أذكار بعد الصلاة + الصباح + المساء + الرقية + الجمعة)
// ============================================================================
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
    final String defaultAudio = cat == 'أذكار المساء'
        ? 'https://server8.mp3quran.net/afs/114.mp3'
        : 'https://server8.mp3quran.net/afs/001.mp3';
    final String rawAudio = (map['audioUrl'] ?? '').toString().trim();
    final String parsedId =
        (map['id'] ?? 'dhikr_${index}_${cat.hashCode}').toString();
    final bool parsedCustom = forceOfficial
        ? false
        : (map['isCustom'] == true || parsedId.startsWith('custom_'));

    return DhikrRecord(
      id: parsedId,
      category: cat,
      text: (map['text'] ?? '').toString(),
      count: int.tryParse((map['count'] ?? 1).toString()) ?? 1,
      reward: (map['reward'] ?? '').toString(),
      audioUrl: rawAudio.isNotEmpty ? rawAudio : defaultAudio,
      isCustom: parsedCustom,
    );
  }
}

class AdhkarRepository {
  static const String _storageKey = 'custom_adhkar_list_v2';
  static const String _initializedKey = 'custom_adhkar_initialized_v2';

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
      // ===================== القسم الأول: أذكار الصباح (1 إلى 19) =====================
      DhikrRecord(
        id: 'm_1',
        category: 'أذكار الصباح',
        text:
            '''1. آية الكرسي (مرة واحدة):
اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ.''',
        count: 1,
        reward: 'تُقرأ بعد صلاة الفجر — تلاوة مشاري العفاسي (سورة البقرة)',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_2',
        category: 'أذكار الصباح',
        text:
            '''2. سورة الإخلاص (3 مرات):
قُلْ هُوَ اللَّهُ أَحَدٌ ۞ اللَّهُ الصَّمَدُ ۞ لَمْ يَلِدْ وَلَمْ يُولَدْ ۞ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ.''',
        count: 3,
        reward: 'تُقرأ بعد صلاة الفجر — تلاوة مشاري العفاسي (سورة الإخلاص)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'm_3',
        category: 'أذكار الصباح',
        text:
            '''3. سورة الفلق (3 مرات):
قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۞ مِنْ شَرِّ مَا خَلَقَ ۞ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۞ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۞ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ.''',
        count: 3,
        reward: 'تُقرأ بعد صلاة الفجر — تلاوة مشاري العفاسي (سورة الفلق)',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'm_4',
        category: 'أذكار الصباح',
        text:
            '''4. سورة الناس (3 مرات):
قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۞ مَلِكِ النَّاسِ ۞ إِلَٰهِ النَّاسِ ۞ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۞ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۞ مِنَ الْجِنَّةِ وَالنَّاسِ.''',
        count: 3,
        reward: 'تُقرأ بعد صلاة الفجر — تلاوة مشاري العفاسي (سورة الناس)',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'm_5',
        category: 'أذكار الصباح',
        text:
            '''5. (مرة واحدة):
أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.''',
        count: 1,
        reward: 'من أذكار الصباح المأثورة — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_6',
        category: 'أذكار الصباح',
        text:
            '''6. (مرة واحدة):
اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ.''',
        count: 1,
        reward: 'من أذكار الصباح — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_7',
        category: 'أذكار الصباح',
        text:
            '''7. سيد الاستغفار (مرة واحدة):
اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.''',
        count: 1,
        reward: 'سيد الاستغفار — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'm_8',
        category: 'أذكار الصباح',
        text:
            '''8. (3 مرات):
رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا.''',
        count: 3,
        reward: 'كان حقاً على الله أن يُرضيه يوم القيامة — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'm_9',
        category: 'أذكار الصباح',
        text:
            '''9. (مرة واحدة):
اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَٰهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَهُ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ.''',
        count: 1,
        reward: 'أعتقه الله من النار — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_10',
        category: 'أذكار الصباح',
        text:
            '''10. (مرة واحدة):
اللَّهُمَّ مَا أَصْبَحَ بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.''',
        count: 1,
        reward: 'أدى شكر يومه — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_11',
        category: 'أذكار الصباح',
        text:
            '''11. (7 مرات):
حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.''',
        count: 7,
        reward: 'كفاه الله ما أهمه — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlTawbah,
      ),
      DhikrRecord(
        id: 'm_12',
        category: 'أذكار الصباح',
        text:
            '''12. (3 مرات):
بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.''',
        count: 3,
        reward: 'لم يضره شيء بإذن الله — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'm_13',
        category: 'أذكار الصباح',
        text:
            '''13. (3 مرات):
اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَٰهَ إِلَّا أَنْتَ.''',
        count: 3,
        reward: 'عافية في البدن والسمع والبصر — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'm_14',
        category: 'أذكار الصباح',
        text:
            '''14. (3 مرات):
اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَٰهَ إِلَّا أَنْتَ.''',
        count: 3,
        reward: 'استعاذة من الكفر والفقر وعذاب القبر — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'm_15',
        category: 'أذكار الصباح',
        text:
            '''15. (مرة واحدة):
يَا حَيُّ يَا قَيُّومُ، بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَىٰ نَفْسِي طَرْفَةَ عَيْنٍ.''',
        count: 1,
        reward: 'إصلاح الشأن كله — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_16',
        category: 'أذكار الصباح',
        text:
            '''16. (مرة واحدة):
أَصْبَحْنَا عَلَىٰ فِطْرَةِ الْإِسْلَامِ، وَعَلَىٰ كَلِمَةِ الْإِخْلَاصِ، وَعَلَىٰ دِينِ نَبِيِّنَا مُحَمَّدٍ ﷺ، وَعَلَىٰ مِلَّةِ أَبِينَا إِبْرَاهِيمَ حَنِيفًا مُسْلِمًا وَمَا كَانَ مِنَ الْمُشْرِكِينَ.''',
        count: 1,
        reward: 'الثبات على الفطرة والدين — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_17',
        category: 'أذكار الصباح',
        text: '''17. (100 مرة):
سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.''',
        count: 100,
        reward: 'حُطت خطاياه وإن كانت مثل زبد البحر — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'm_18',
        category: 'أذكار الصباح',
        text:
            '''18. (100 مرة):
لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ.''',
        count: 100,
        reward: 'عدل عشر رقاب وحرز من الشيطان — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'm_19',
        category: 'أذكار الصباح',
        text: '''19. (100 مرة):
أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.''',
        count: 100,
        reward: 'استغفار وتوبة — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),

      // ===================== القسم الثاني: أذكار المساء (1 إلى 18) + ختام الأذكار =====================
      DhikrRecord(
        id: 'e_1',
        category: 'أذكار المساء',
        text:
            '''1. آية الكرسي (مرة واحدة):
اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ.''',
        count: 1,
        reward: 'تُقرأ بعد العصر إلى الليل — تلاوة مشاري العفاسي (سورة البقرة)',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'e_2',
        category: 'أذكار المساء',
        text:
            '''2. سورة الإخلاص (3 مرات):
قُلْ هُوَ اللَّهُ أَحَدٌ ۞ اللَّهُ الصَّمَدُ ۞ لَمْ يَلِدْ وَلَمْ يُولَدْ ۞ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ.''',
        count: 3,
        reward: 'تُقرأ بعد العصر إلى الليل — تلاوة مشاري العفاسي (سورة الإخلاص)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'e_3',
        category: 'أذكار المساء',
        text:
            '''3. سورة الفلق (3 مرات):
قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۞ مِنْ شَرِّ مَا خَلَقَ ۞ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۞ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۞ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ.''',
        count: 3,
        reward: 'تُقرأ بعد العصر إلى الليل — تلاوة مشاري العفاسي (سورة الفلق)',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'e_4',
        category: 'أذكار المساء',
        text:
            '''4. سورة الناس (3 مرات):
قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۞ مَلِكِ النَّاسِ ۞ إِلَٰهِ النَّاسِ ۞ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۞ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۞ مِنَ الْجِنَّةِ وَالنَّاسِ.''',
        count: 3,
        reward: 'تُقرأ بعد العصر إلى الليل — تلاوة مشاري العفاسي (سورة الناس)',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_5',
        category: 'أذكار المساء',
        text:
            '''5. (مرة واحدة):
أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَىٰ كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ.''',
        count: 1,
        reward: 'من أذكار المساء المأثورة — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_6',
        category: 'أذكار المساء',
        text:
            '''6. (مرة واحدة):
اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.''',
        count: 1,
        reward: 'من أذكار المساء — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_7',
        category: 'أذكار المساء',
        text:
            '''7. سيد الاستغفار (مرة واحدة):
اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَٰهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَىٰ عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.''',
        count: 1,
        reward: 'سيد الاستغفار — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'e_8',
        category: 'أذكار المساء',
        text:
            '''8. (3 مرات):
رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا.''',
        count: 3,
        reward: 'رضا بالله والإسلام والنبي ﷺ — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'e_9',
        category: 'أذكار المساء',
        text:
            '''9. (4 مرات):
اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ، وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَٰهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَهُ، وَأَنَّ مُحَمَّدًا عَبْدُكَ وَرَسُولُكَ.''',
        count: 4,
        reward: 'أربع مرات في المساء — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_10',
        category: 'أذكار المساء',
        text:
            '''10. (مرة واحدة):
اللَّهُمَّ مَا أَمْسَى بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.''',
        count: 1,
        reward: 'شكر نعمة المساء — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_11',
        category: 'أذكار المساء',
        text:
            '''11. (7 مرات):
حَسْبِيَ اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ، عَلَيْهِ تَوَكَّلْتُ، وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.''',
        count: 7,
        reward: 'كفاية المهمات — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlTawbah,
      ),
      DhikrRecord(
        id: 'e_12',
        category: 'أذكار المساء',
        text:
            '''12. (3 مرات):
بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.''',
        count: 3,
        reward: 'حفظ من كل ضرر — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'e_13',
        category: 'أذكار المساء',
        text:
            '''13. (3 مرات):
اللَّهُمَّ عَافِنِي فِي بَدَنِي، اللَّهُمَّ عَافِنِي فِي سَمْعِي، اللَّهُمَّ عَافِنِي فِي بَصَرِي، لَا إِلَٰهَ إِلَّا أَنْتَ.''',
        count: 3,
        reward: 'عافية البدن والسمع والبصر — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_14',
        category: 'أذكار المساء',
        text:
            '''14. (3 مرات):
اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْكُفْرِ وَالْفَقْرِ، وَأَعُوذُ بِكَ مِنْ عَذَابِ الْقَبْرِ، لَا إِلَٰهَ إِلَّا أَنْتَ.''',
        count: 3,
        reward: 'استعاذة من الكفر والفقر وعذاب القبر — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlNas,
      ),
      DhikrRecord(
        id: 'e_15',
        category: 'أذكار المساء',
        text:
            '''15. (مرة واحدة):
يَا حَيُّ يَا قَيُّومُ، بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ، وَلَا تَكِلْنِي إِلَىٰ نَفْسِي طَرْفَةَ عَيْنٍ.''',
        count: 1,
        reward: 'إصلاح الشأن — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'e_16',
        category: 'أذكار المساء',
        text:
            '''16. (3 مرات):
أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.''',
        count: 3,
        reward: 'تحصين بكلمات الله التامات — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlFalaq,
      ),
      DhikrRecord(
        id: 'e_17',
        category: 'أذكار المساء',
        text: '''17. (100 مرة):
سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.''',
        count: 100,
        reward: 'تسبيح وحمد — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'e_18',
        category: 'أذكار المساء',
        text: '''18. (100 مرة):
أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.''',
        count: 100,
        reward: 'استغفار وتوبة — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),
      DhikrRecord(
        id: 'e_khatam',
        category: 'أذكار المساء',
        text:
            '''🤲 ختام الأذكار:
اللَّهُمَّ إِنَّا نَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ.
اللَّهُمَّ احْفَظْنَا وَاحْفَظْ أَهْلَنَا وَأَوْلَادَنَا مِنْ كُلِّ سُوءٍ.
اللَّهُمَّ اجْعَلْنَا فِي حِفْظِكَ وَأَمَانِكَ وَرِعَايَتِكَ.
اللَّهُمَّ بَارِكْ لَنَا فِي أَعْمَارِنَا وَأَرْزَاقِنَا وَأَهْلِينَا.
وَصَلَّى اللَّهُ وَسَلَّمَ عَلَى نَبِيِّنَا مُحَمَّدٍ وَعَلَى آلِهِ وَصَحْبِهِ أَجْمَعِينَ. آمِينَ.''',
        count: 1,
        reward: 'دعاء ختام الأذكار وحفظ الأهل والأولاد — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),

      // ===================== الرقية الشرعية الكاملة (1 إلى 8) =====================
      DhikrRecord(
        id: 'ruq_1',
        category: 'الرقية الشرعية',
        text:
            '''1- سورة الفاتحة:
بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ
الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ۞ الرَّحْمَٰنِ الرَّحِيمِ ۞ مَالِكِ يَوْمِ الدِّينِ ۞ إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ ۞ اهْدِنَا الصِّرَاطَ الْمُسْتَقِيمَ ۞ صِرَاطَ الَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ الْمَغْضُوبِ عَلَيْهِمْ وَلَا الضَّالِّينَ.''',
        count: 1,
        reward: 'الرقية الشرعية — سورة الفاتحة (تلاوة مشاري العفاسي 001)',
        audioUrl: AlafasyOfflineCacheService.urlFatiha,
      ),
      DhikrRecord(
        id: 'ruq_2',
        category: 'الرقية الشرعية',
        text:
            '''2- آية الكرسي:
اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ.''',
        count: 1,
        reward: 'الرقية الشرعية — آية الكرسي (تلاوة مشاري العفاسي 002)',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'ruq_3',
        category: 'الرقية الشرعية',
        text:
            '''3- خواتيم سورة البقرة:
آمَنَ الرَّسُولُ بِمَا أُنْزِلَ إِلَيْهِ مِنْ رَبِّهِ وَالْمُؤْمِنُونَ ۚ كُلٌّ آمَنَ بِاللَّهِ وَمَلَائِكَتِهِ وَكُتُبِهِ وَرُسُلِهِ لَا نُفَرِّقُ بَيْنَ أَحَدٍ مِنْ رُسُلِهِ ۚ وَقَالُوا سَمِعْنَا وَأَطَعْنَا ۖ غُفْرَانَكَ رَبَّنَا وَإِلَيْكَ الْمَصِيرُ.
لَا يُكَلِّفُ اللَّهُ نَفْسًا إِلَّا وُسْعَهَا ۚ لَهَا مَا كَسَبَتْ وَعَلَيْهَا مَا اكْتَسَبَتْ ۗ رَبَّنَا لَا تُؤَاخِذْنَا إِنْ نَسِينَا أَوْ أَخْطَأْنَا ۚ رَبَّنَا وَلَا تَحْمِلْ عَلَيْنَا إِصْرًا كَمَا حَمَلْتَهُ عَلَى الَّذِينَ مِنْ قَبْلِنَا ۚ رَبَّنَا وَلَا تُحَمِّلْنَا مَا لَا طَاقَةَ لَنَا بِهِ ۖ وَاعْفُ عَنَّا وَاغْفِرْ لَنَا وَارْحَمْنَا ۚ أَنْتَ مَوْلَانَا فَانْصُرْنَا عَلَى الْقَوْمِ الْكَافِرِينَ.''',
        count: 1,
        reward: 'الرقية الشرعية — خواتيم سورة البقرة (تلاوة مشاري العفاسي 002)',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'ruq_4',
        category: 'الرقية الشرعية',
        text:
            '''4- آيات السحر من سورة الأعراف (117-122):
وَأَوْحَيْنَا إِلَىٰ مُوسَىٰ أَنْ أَلْقِ عَصَاكَ ۖ فَإِذَا هِيَ تَلْقَفُ مَا يَأْفِكُونَ.
فَوَقَعَ الْحَقُّ وَبَطَلَ مَا كَانُوا يَعْمَلُونَ.
فَغُلِبُوا هُنَالِكَ وَانْقَلَبُوا صَاغِرِينَ.
وَأُلْقِيَ السَّحَرَةُ سَاجِدِينَ.
قَالُوا آمَنَّا بِرَبِّ الْعَالَمِينَ.
رَبِّ مُوسَىٰ وَهَارُونَ.''',
        count: 1,
        reward: 'الرقية الشرعية — آيات الأعراف 117-122',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'ruq_5',
        category: 'الرقية الشرعية',
        text:
            '''5- آيات السحر من سورة يونس (81-82):
فَلَمَّا أَلْقَوْا قَالَ مُوسَىٰ مَا جِئْتُمْ بِهِ السِّحْرُ ۖ إِنَّ اللَّهَ سَيُبْطِلُهُ ۖ إِنَّ اللَّهَ لَا يُصْلِحُ عَمَلَ الْمُفْسِدِينَ.
وَيُحِقُّ اللَّهُ الْحَقَّ بِكَلِمَاتِهِ وَلَوْ كَرِهَ الْمُجْرِمُونَ.''',
        count: 1,
        reward: 'الرقية الشرعية — آيات يونس 81-82 (تلاوة مشاري العفاسي 010)',
        audioUrl: AlafasyOfflineCacheService.urlYunus,
      ),
      DhikrRecord(
        id: 'ruq_6',
        category: 'الرقية الشرعية',
        text:
            '''6- آيات السحر من سورة طه (69):
وَأَلْقِ مَا فِي يَمِينِكَ تَلْقَفْ مَا صَنَعُوا ۖ إِنَّمَا صَنَعُوا كَيْدُ سَاحِرٍ ۖ وَلَا يُفْلِحُ السَّاحِرُ حَيْثُ أَتَىٰ.''',
        count: 1,
        reward: 'الرقية الشرعية — آية طه 69 (تلاوة مشاري العفاسي 020)',
        audioUrl: AlafasyOfflineCacheService.urlTaha,
      ),
      DhikrRecord(
        id: 'ruq_7',
        category: 'الرقية الشرعية',
        text:
            '''7- آيات الشفاء:
• التوبة (14): قَاتِلُوهُمْ يُعَذِّبْهُمُ اللَّهُ بِأَيْدِيكُمْ وَيُخْزِهِمْ وَيَنْصُرْكُمْ عَلَيْهِمْ وَيَشْفِ صُدُورَ قَوْمٍ مُؤْمِنِينَ.
• يونس (57): يَا أَيُّهَا النَّاسُ قَدْ جَاءَتْكُمْ مَوْعِظَةٌ مِنْ رَبِّكُمْ وَشِفَاءٌ لِمَا فِي الصُّدُورِ وَهُدًى وَرَحْمَةٌ لِلْمُؤْمِنِينَ.
• الإسراء (82): وَنُنَزِّلُ مِنَ الْقُرْآنِ مَا هُوَ شِفَاءٌ وَرَحْمَةٌ لِلْمُؤْمِنِينَ وَلَا يَزِيدُ الظَّالِمِينَ إِلَّا خَسَارًا.
• الشعراء (80): وَإِذَا مَرِضْتُ فَهُوَ يَشْفِينِ.''',
        count: 1,
        reward: 'الرقية الشرعية — آيات الشفاء (تلاوة مشاري العفاسي)',
        audioUrl: AlafasyOfflineCacheService.urlIsra,
      ),
      DhikrRecord(
        id: 'ruq_8',
        category: 'الرقية الشرعية',
        text:
            '''8- المعوذات:
• سورة الإخلاص: قُلْ هُوَ اللَّهُ أَحَدٌ ۞ اللَّهُ الصَّمَدُ ۞ لَمْ يَلِدْ وَلَمْ يُولَدْ ۞ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ.
• سورة الفلق: قُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۞ مِنْ شَرِّ مَا خَلَقَ ۞ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۞ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۞ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ.
• سورة الناس: قُلْ أَعُوذُ بِرَبِّ النَّاسِ ۞ مَلِكِ النَّاسِ ۞ إِلَٰهِ النَّاسِ ۞ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۞ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۞ مِنَ الْجِنَّةِ وَالنَّاسِ.''',
        count: 3,
        reward: 'الرقية الشرعية — المعوذات (تلاوة مشاري العفاسي)',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),

      // ===================== الجمعة =====================
      DhikrRecord(
        id: 'j_kahf',
        category: 'الجمعة',
        text:
            '''سورة الكهف كاملة
(تُقرأ يوم الجمعة — تلاوة الشيخ مشاري راشد العفاسي 018)''',
        count: 1,
        reward: 'نور ما بين الجمعتين — تلاوة مشاري العفاسي (018)',
        audioUrl: AlafasyOfflineCacheService.urlKahf,
      ),
      DhikrRecord(
        id: 'j_sajdah',
        category: 'الجمعة',
        text:
            '''سورة السجدة كاملة
(تلاوة الشيخ مشاري راشد العفاسي 032)''',
        count: 1,
        reward: 'تلاوة سورة السجدة — مشاري العفاسي (032)',
        audioUrl: AlafasyOfflineCacheService.urlSajdah,
      ),
      DhikrRecord(
        id: 'j_dukhan',
        category: 'الجمعة',
        text:
            '''سورة الدخان كاملة
(تلاوة الشيخ مشاري راشد العفاسي 044)''',
        count: 1,
        reward: 'تلاوة سورة الدخان — مشاري العفاسي (044)',
        audioUrl: AlafasyOfflineCacheService.urlDukhan,
      ),
      DhikrRecord(
        id: 'j_mulk',
        category: 'الجمعة',
        text:
            '''سورة الملك كاملة
(تلاوة الشيخ مشاري راشد العفاسي 067)''',
        count: 1,
        reward: 'تلاوة سورة الملك — مشاري العفاسي (067)',
        audioUrl: AlafasyOfflineCacheService.urlMulk,
      ),
      DhikrRecord(
        id: 'j_salawat',
        category: 'الجمعة',
        text:
            '''الإكثار من الصلاة والسلام على النبي ﷺ يوم الجمعة:
اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ وَعَلَى آلِهِ وَصَحْبِهِ أَجْمَعِينَ.''',
        count: 100,
        reward: 'فضل الصلاة على النبي ﷺ يوم الجمعة',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),

      // ===================== أدعية وأوراد (بما فيها دعاء السفر) =====================
      DhikrRecord(
        id: 'dua_travel',
        category: 'أدعية وأوراد',
        text:
            '''دعاء السفر:
اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، ﴿ سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ ۝ وَإِنَّا إِلَىٰ رَبِّنَا لَمُنْقَلِبُونَ ﴾. اللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَذَا الْبِرَّ وَالتَّقْوَىٰ، وَمِنَ الْعَمَلِ مَا تَرْضَىٰ، اللَّهُمَّ هَوِّنْ عَلَيْنَا سَفَرَنَا هَذَا وَاطْوِ عَنَّا بُعْدَهُ، اللَّهُمَّ أَنْتَ الصَّاحِبُ فِي السَّفَرِ، وَالْخَلِيفَةُ فِي الْأَهْلِ، اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ وَعْثَاءِ السَّفَرِ، وَكَآبَةِ الْمَنْظَرِ، وَسُوءِ الْمُنْقَلَبِ فِي الْمَالِ وَالْأَهْلِ.''',
        count: 1,
        reward: 'دعاء السفر المأثور — بصوت مشاري العفاسي',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'g_1',
        category: 'أدعية وأوراد',
        text:
            'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.',
        count: 3,
        reward: 'جامع خير الدنيا والآخرة',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),

      // ===================== الاستغفار والتسبيح =====================
      DhikrRecord(
        id: 'i_1',
        category: 'الاستغفار والتسبيح',
        text:
            'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ.',
        count: 100,
        reward: 'تفريج الهموم وتيسير الأمور',
        audioUrl: AlafasyOfflineCacheService.urlIkhlas,
      ),

      // ===================== أذكار بعد الصلاة =====================
      DhikrRecord(
        id: 'ap_1',
        category: 'أذكار بعد الصلاة',
        text:
            'أَسْتَغْفِرُ اللَّهَ (ثلاثاً). اللَّهُمَّ أَنْتَ السَّلامُ وَمِنْكَ السَّلامُ، تَبَارَكْتَ يَا ذَا الْجَلالِ وَالإِكْرَامِ.',
        count: 1,
        reward: 'من أذكار ما بعد السلام من الصلاة المكتوبة',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'ap_2',
        category: 'أذكار بعد الصلاة',
        text:
            'لا إِلَهَ إِلا اللَّهُ وَحْدَهُ لا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ. اللَّهُمَّ لا مَانِعَ لِمَا أَعْطَيْتَ، وَلا مُعْطِيَ لِمَا مَنَعْتَ، وَلا يَنْفَعُ ذَا الْجَدِّ مِنْكَ الْجَدُّ.',
        count: 1,
        reward: 'ذكر ثابت عقب كل صلاة مكتوبة',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
      ),
      DhikrRecord(
        id: 'ap_3',
        category: 'أذكار بعد الصلاة',
        text:
            'اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ.',
        count: 1,
        reward: 'وصية نبوية عقب الصلاة',
        audioUrl: AlafasyOfflineCacheService.urlBaqarah,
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

class _ModernHeroPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  const _ModernHeroPillButton({
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? const Color(0xFF1A2226) : Colors.white,
      borderRadius: BorderRadius.circular(22),
      elevation: 4,
      shadowColor: accentColor.withOpacity(0.28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: accentColor.withOpacity(0.65),
              width: 1.6,
            ),
            gradient: LinearGradient(
              colors: [
                accentColor.withOpacity(isDark ? 0.18 : 0.09),
                Colors.transparent,
              ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accentColor, size: 19),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.ibmPlexSansArabic(
                    fontSize: 13.5,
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

// ============================================================================
// 6. تبويب اليوم مع التاريخ الهجري، مواقيت الصلاة، أذكار بعد الصلاة، والظهور فوق التطبيقات
// ============================================================================

class _CircularMorningEveningBadgeOverlay extends StatelessWidget {
  final bool isMorning;
  final String hijriDateStr;
  final VoidCallback onOpenAdhkar;
  final VoidCallback onDismiss;

  const _CircularMorningEveningBadgeOverlay({
    required this.isMorning,
    required this.hijriDateStr,
    required this.onOpenAdhkar,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final Color accent =
        isMorning ? const Color(0xFFD97706) : const Color(0xFF0284C7);
    final Color neonRing = const Color(0xFF00F5D4);
    final String label = isMorning ? "أذكار الصباح" : "أذكار المساء";

    return Positioned(
      bottom: 22,
      left: 20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onOpenAdhkar,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: neonRing, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: neonRing.withOpacity(0.55),
                    blurRadius: 22,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isMorning
                        ? Icons.wb_sunny_rounded
                        : Icons.nights_stay_rounded,
                    color: accent,
                    size: 30,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.ibmPlexSansArabic(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      hijriDateStr,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 5,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onDismiss,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.redAccent.withOpacity(0.65),
                    width: 1.5,
                  ),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Colors.redAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
  bool _showPeriodicPopup = false;
  bool _showWirdCountdownPopup = false;
  bool _showPeriodCircleBadge = false;
  bool _badgeIsMorning = true;

  String _activeDhikrPopupText =
      'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
  String _hourlyDhikrText =
      'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
  int _hourlyTarget = 33;
  int _hourlyDone = 0;
  int _intervalMinutes = 10;
  bool _periodicEnabled = true;
  bool _overlayEnabled = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  String _overlayPosition = 'top';
  final AudioPlayer _alertPlayer = AudioPlayer();
  DateTime? _lastPeriodicShownAt;
  String? _lastTriggeredPeriodSlot;

  double _lat = PrayerAndHijriService.defaultLat;
  double _lng = PrayerAndHijriService.defaultLng;
  String _cityName = PrayerAndHijriService.defaultCity;
  int _hijriOffset = 0;

  static const List<String> _periodicAdhkarPool = [
    'الْحَمْدُ لِلَّهِ الَّذِي كَفَانِي وَآوَانِي',
    'الْحَمْدُ لِلَّهِ الَّذِي أَطْعَمَنِي وَسَقَانِي',
    'الْحَمْدُ لِلَّهِ الَّذِي مَنَّ عَلَيَّ وَأَفْضَلَ',
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ بِعِزَّتِكَ أَنْ تُنْجِيَنِي مِنَ النَّارِ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    'لَا إِلَٰهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'دُعَاءُ السَّفَرِ: اللَّهُمَّ هَوِّنْ عَلَيْنَا سَفَرَنَا هَذَا وَاطْوِ عَنَّا بُعْدَهُ',
  ];

  Map<String, int> _stats = {'tasbeeh': 0, 'istighfar': 0, 'other': 0};

  @override
  void initState() {
    super.initState();
    _loadHourlyWirdSummary();
    _loadLocationAndHijri();
    _refreshStats();
    _lastPeriodicShownAt = DateTime.now();
    _schedulerTimer = Timer.periodic(const Duration(seconds: 2), (_) {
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

  Future<void> _loadHourlyWirdSummary() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _hourlyDhikrText = prefs.getString('daily_wird_text') ??
          'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
      _hourlyTarget =
          (prefs.getInt('daily_wird_count') ?? 33).clamp(1, 10000);
      _hourlyDone = prefs.getInt('daily_wird_done') ?? 0;
      _intervalMinutes = (prefs.getInt('intervalMinutes') ?? 10).clamp(1, 240);
      _periodicEnabled = prefs.getBool('periodicNotifications') ?? true;
      _overlayEnabled = prefs.getBool('overlayNotificationsEnabled') ?? true;
      _soundEnabled = prefs.getBool('notificationSoundEnabled') ?? true;
      _vibrationEnabled = prefs.getBool('notificationVibrationEnabled') ?? true;
      _overlayPosition = prefs.getString('overlayPosition') ?? 'top';
    });
  }

  Future<void> _evaluateScheduleTick() async {
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final bool generalEnabled = prefs.getBool('generalNotifications') ?? true;
    final bool periodicEnabled = prefs.getBool('periodicNotifications') ?? true;
    final bool overlayEnabled = prefs.getBool('overlayNotificationsEnabled') ?? true;
    final bool morningEnabled = prefs.getBool('morningNotifications') ?? true;
    final bool eveningEnabled = prefs.getBool('eveningNotifications') ?? true;
    final int intervalMins = (prefs.getInt('intervalMinutes') ?? 10).clamp(1, 240);
    final int morningHour = prefs.getInt('morningHour') ?? 8;
    final int morningMinute = prefs.getInt('morningMinute') ?? 0;
    final int eveningHour = prefs.getInt('eveningHour') ?? 17;
    final int eveningMinute = prefs.getInt('eveningMinute') ?? 0;

    final DateTime now = DateTime.now();
    final String todayStamp = "${now.year}-${now.month}-${now.day}";

    // التحقق الدقيق من وقت أذكار الصباح والظهور في التطبيق وفوق التطبيقات وضمن الإشعارات
    if (generalEnabled && morningEnabled) {
      final String mKey = "morning_${todayStamp}_${morningHour}_$morningMinute";
      final bool isMorningSlot =
          now.hour == morningHour && now.minute == morningMinute;
      if (_lastTriggeredPeriodSlot != mKey && isMorningSlot) {
        _lastTriggeredPeriodSlot = mKey;
        if (overlayEnabled) {
          await SystemOverlayPermissionHelper.showSystemOverlayAdhkar(
            title: "أذكار الصباح",
            body: "أذكار الصباح • حان وقت الأذكار",
            periodType: "morning",
          );
        }
        try {
          await NotificationService.showImmediateTestNotification(
            title: "أذكار الصباح",
            body: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ",
          );
        } catch (_) {}
        await _triggerAlertFeedback();
        if (mounted) {
          setState(() {
            _badgeIsMorning = true;
            _showPeriodCircleBadge = true;
          });
        }
      }
    }

    // التحقق الدقيق من وقت أذكار المساء والظهور في التطبيق وفوق التطبيقات وضمن الإشعارات
    if (generalEnabled && eveningEnabled) {
      final String eKey = "evening_${todayStamp}_${eveningHour}_$eveningMinute";
      final bool isEveningSlot =
          now.hour == eveningHour && now.minute == eveningMinute;
      if (_lastTriggeredPeriodSlot != eKey && isEveningSlot) {
        _lastTriggeredPeriodSlot = eKey;
        if (overlayEnabled) {
          await SystemOverlayPermissionHelper.showSystemOverlayAdhkar(
            title: "أذكار المساء",
            body: "أذكار المساء • حان وقت الأذكار",
            periodType: "evening",
          );
        }
        try {
          await NotificationService.showImmediateTestNotification(
            title: "أذكار المساء",
            body: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ",
          );
        } catch (_) {}
        await _triggerAlertFeedback();
        if (mounted) {
          setState(() {
            _badgeIsMorning = false;
            _showPeriodCircleBadge = true;
          });
        }
      }
    }

    // الأذكار المنبثقة الدورية في وقتها المحدد فقط (بعد انقضاء المدة المحددة)
    if (!generalEnabled || !periodicEnabled || !overlayEnabled) {
      if (_showPeriodicPopup && mounted) {
        setState(() => _showPeriodicPopup = false);
      }
    } else {
      _lastPeriodicShownAt ??= now;
      final Duration elapsed = now.difference(_lastPeriodicShownAt!);
      if (elapsed.inSeconds >= intervalMins * 60 && !_showPeriodicPopup) {
        _lastPeriodicShownAt = now;
        List<String> candidateAdhkar = List<String>.from(_periodicAdhkarPool);
        try {
          final allSaved = await AdhkarRepository.loadAll();
          final customTexts = allSaved
              .where((d) => d.isCustom && d.text.trim().isNotEmpty)
              .map((d) => d.text.trim())
              .toList();
          if (customTexts.isNotEmpty) {
            candidateAdhkar = [...customTexts, ..._periodicAdhkarPool];
          }
        } catch (_) {}
        final String picked = candidateAdhkar[
            (now.minute + now.second) % candidateAdhkar.length];
        await SystemOverlayPermissionHelper.showSystemOverlayAdhkar(
          title: "ذكر الله",
          body: picked,
          periodType: "periodic",
        );
        await _triggerAlertFeedback();
        if (mounted) {
          setState(() {
            _intervalMinutes = intervalMins;
            _activeDhikrPopupText = picked;
            _showPeriodicPopup = true;
          });
        }
      }
    }
  }

  Future<void> _decrementWirdRemaining() async {
    final prefs = await SharedPreferences.getInstance();
    final int nextDone = _hourlyDone + 1;
    final int nextRemaining = (_hourlyTarget - nextDone).clamp(0, _hourlyTarget);
    await prefs.setInt('daily_wird_done', nextDone);
    await AdhkarStatsService.recordDhikr(_hourlyDhikrText);
    final updatedStats = await AdhkarStatsService.loadStats();
    if (!mounted) return;
    setState(() {
      _hourlyDone = nextDone;
      _stats = updatedStats;
      if (nextRemaining == 0) {
        _hourlyDone = 0;
      }
    });
    if (nextRemaining == 0) {
      await prefs.setInt('daily_wird_done', 0);
    }
  }


  Future<void> _triggerAlertFeedback() async {
    final prefs = await SharedPreferences.getInstance();
    final bool playSound = prefs.getBool('notificationSoundEnabled') ?? true;
    final bool playVib = prefs.getBool('notificationVibrationEnabled') ?? true;
    if (mounted) {
      setState(() {
        _soundEnabled = playSound;
        _vibrationEnabled = playVib;
      });
    }
    if (playVib) {
      try {
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(duration: 180);
        }
      } catch (_) {}
    }
    if (playSound) {
      try {
        SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _schedulerTimer?.cancel();
    _alertPlayer.dispose();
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

  Alignment _popupAlignment() {
    switch (_overlayPosition) {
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
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final DateTime now = DateTime.now();
    final bool isMorning = now.hour < 12;
    final String greeting =
        isMorning ? "صباح الخير والبركة" : "مساء الخير والسكينة";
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
    final int remainingWird =
        (_hourlyTarget - _hourlyDone).clamp(0, _hourlyTarget);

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
                  subtitle: greeting,
                  hijriBadge: "$weekdayStr • $hijriDateStr",
                ),
                const SizedBox(height: 14),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF162024) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: colorScheme.primary.withOpacity(0.28),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withOpacity(0.08),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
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
                                  style: GoogleFonts.amiri(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                ),
                                Text(
                                  "الموقع: $_cityName",
                                  style: TextStyle(
                                    fontSize: 12,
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
                            label: const Text("القبلة والمواقيت"),
                          ),
                        ],
                      ),
                      const Divider(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "الصلاة القادمة: $nextPrayerName (${PrayerAndHijriService.formatTime12h(nextPrayerTime)})",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: colorScheme.secondary.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              "متبقي $remHours س و $remMins د",
                              style: TextStyle(
                                color: colorScheme.secondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF162024) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: colorScheme.primary.withOpacity(0.28),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withOpacity(0.10),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.bar_chart_rounded,
                                color: colorScheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "إحصائيات الأذكار",
                                style: TextStyle(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15.5,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              "المجموع: $totalAll",
                              style: TextStyle(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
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

                const SizedBox(height: 20),
                Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(
                      color: colorScheme.primary.withOpacity(0.18),
                    ),
                  ),
                  child: InkWell(
                    onTap: openMainAdhkar,
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          DrawnPeriodBadge(isMorning: isMorning, size: 60),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mainAdhkar,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "ابدأ قراءة ${mainAdhkar.toLowerCase()} الآن بيسر وطمأنينة",
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: isDark
                                            ? Colors.grey[400]
                                            : AppColors.lightSubtext,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withOpacity(0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _ModernHeroPillButton(
                        icon: Icons.wb_sunny_rounded,
                        label: "أذكار الصباح",
                        accentColor: const Color(0xFFD97706),
                        onTap: widget.onOpenMorningAdhkar,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ModernHeroPillButton(
                        icon: Icons.nights_stay_rounded,
                        label: "أذكار المساء",
                        accentColor: const Color(0xFF0284C7),
                        onTap: widget.onOpenEveningAdhkar,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ModernHeroPillButton(
                        icon: Icons.flight_takeoff_rounded,
                        label: "دعاء السفر",
                        accentColor: const Color(0xFF0D9488),
                        onTap: () => widget.onOpenAdhkarWindow(6),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ModernHeroPillButton(
                        icon: Icons.calendar_month_rounded,
                        label: "ورد اليوم ($remainingWird)",
                        accentColor: colorScheme.primary,
                        onTap: () {
                          _loadHourlyWirdSummary();
                          setState(() => _showWirdCountdownPopup = true);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ModernHeroPillButton(
                        icon: Icons.grain_rounded,
                        label: "المسبحة",
                        accentColor: colorScheme.secondary,
                        onTap: widget.onOpenTasbeeh,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ModernHeroPillButton(
                        icon: Icons.health_and_safety_rounded,
                        label: "الرقية الشرعية",
                        accentColor: const Color(0xFF059669),
                        onTap: () => widget.onOpenAdhkarWindow(3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _ModernHeroPillButton(
                        icon: Icons.explore_rounded,
                        label: "بوصلة القبلة",
                        accentColor: const Color(0xFF2563EB),
                        onTap: widget.onOpenQiblaAndPrayers,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ModernHeroPillButton(
                        icon: Icons.menu_book_rounded,
                        label: "الجمعة والكهف",
                        accentColor: const Color(0xFF0F766E),
                        onTap: () => widget.onOpenAdhkarWindow(4),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "قصة وفائدة اليوم",
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    TextButton(
                      onPressed: () => _openStorySheet(context, storyOfDay),
                      child: const Text("كل القصص (50)"),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colorScheme.primary.withOpacity(0.12),
                    ),
                  ),
                  child: InkWell(
                    onTap: () => _openStorySheet(context, storyOfDay),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  storyOfDay.category,
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            storyOfDay.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            storyOfDay.summary,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(height: 1.65),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () =>
                                  _openStorySheet(context, storyOfDay),
                              icon:
                                  const Icon(Icons.menu_book_rounded, size: 18),
                              label: const Text("قراءة القصة كاملة"),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_showPeriodCircleBadge)
            _CircularMorningEveningBadgeOverlay(
              isMorning: _badgeIsMorning,
              hijriDateStr: hijriDateStr,
              onOpenAdhkar: () {
                setState(() => _showPeriodCircleBadge = false);
                if (_badgeIsMorning) {
                  widget.onOpenMorningAdhkar();
                } else {
                  widget.onOpenEveningAdhkar();
                }
              },
              onDismiss: () {
                setState(() => _showPeriodCircleBadge = false);
                SystemOverlayPermissionHelper.dismissSystemOverlayAdhkar();
              },
            ),

          if (_showWirdCountdownPopup)
            Align(
              alignment: Alignment.center,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border:
                        Border.all(color: const Color(0xFF00F5D4), width: 2.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00F5D4).withOpacity(0.45),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "ورد اليوم — عدّاد تنازلي",
                            style: TextStyle(
                              color: Color(0xFF0F766E),
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () =>
                                setState(() => _showWirdCountdownPopup = false),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.redAccent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _hourlyDhikrText,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.amiri(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTap: _decrementWirdRemaining,
                        child: Container(
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF0F766E).withOpacity(0.12),
                            border: Border.all(
                              color: const Color(0xFF00F5D4),
                              width: 2.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            "$remainingWird",
                            style: const TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "اضغط على الرقم للعد التنازلي",
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF4B5563),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // إشعار منبثق أبيض بحافة نيون كبيرة يختفي بالنقر في وقته المحدد فقط
          if (_showPeriodicPopup && _periodicEnabled && _overlayEnabled)
            Align(
              alignment: _popupAlignment(),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: GestureDetector(
                  onTap: () => setState(() => _showPeriodicPopup = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: const Color(0xFF00F5D4),
                        width: 2.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF00F5D4).withOpacity(0.45),
                          blurRadius: 22,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Color(0xFF0F766E),
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "${now.hour % 12 == 0 ? 12 : now.hour % 12}:${now.minute.toString().padLeft(2, '0')} ${now.hour >= 12 ? 'م' : 'ص'} • كل $_intervalMinutes د",
                                  style: const TextStyle(
                                    color: Color(0xFF0F766E),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _showPeriodicPopup = false),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.redAccent,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _activeDhikrPopupText,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.amiri(
                            color: const Color(0xFF111827),
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                            height: 1.45,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// 7. مكتبة الأذكار مع صوت العفاسي أوفلاين + زر تحميل جماعي للعمل بدون نت
// ============================================================================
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
  String _audioStatusText = "صوت مشاري العفاسي • جاهز للعمل بدون نت";
  int _sequenceIndex = 0;
  int _sequenceTotal = 0;
  bool _isDownloadingOffline = false;
  String _offlineDownloadStatus = "";
  StreamSubscription<void>? _completeSub;

  static const List<String> _categories = [
    'أذكار الصباح',
    'أذكار المساء',
    'أذكار بعد الصلاة',
    'الرقية الشرعية',
    'الجمعة',
    'الاستغفار والتسبيح',
    'أدعية وأوراد',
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
      final int cachedCount = await AlafasyOfflineCacheService.countCachedFiles();
      final int cachedBytes = await AlafasyOfflineCacheService.getTotalCachedBytes();
      final String sizeMb = (cachedBytes / (1024 * 1024)).toStringAsFixed(1);
      if (mounted) {
        setState(() {
          _allAdhkar = items;
          _isLoading = false;
          if (cachedCount > 0) {
            _offlineDownloadStatus =
                "محفوظ أوفلاين: $cachedCount ملف صوتي ($sizeMb MB)";
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _downloadCategoryOffline(List<DhikrRecord> categoryItems, String catName) async {
    if (_isDownloadingOffline || categoryItems.isEmpty) return;
    setState(() {
      _isDownloadingOffline = true;
      _offlineDownloadStatus = "جاري تحميل صوت العفاسي لـ $catName...";
    });

    final List<String> urls = categoryItems.map((e) => e.audioUrl).toList();
    final int doneCount =
        await AlafasyOfflineCacheService.downloadAudioListForOffline(
      urls,
      onProgress: (done, total) {
        if (mounted) {
          setState(() {
            _offlineDownloadStatus =
                "جاري حفظ صوت العفاسي ($done / $total) للعمل بدون نت...";
          });
        }
      },
    );
    final int totalBytes = await AlafasyOfflineCacheService.getTotalCachedBytes();
    final String sizeMb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);

    if (mounted) {
      setState(() {
        _isDownloadingOffline = false;
        _offlineDownloadStatus =
            "تم حفظ $doneCount مقاطع بصوت العفاسي ($sizeMb MB إجمالي الكاش) — تعمل بدون نت";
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
        setState(() => _audioStatusText = "تشغيل صوت الذكر (محرك النطق والتنبيه)");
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
          await _audioPlayer.play(UrlSource(AlafasyOfflineCacheService.urlFatiha));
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
      const String defaultAudio = 'https://server8.mp3quran.net/afs/001.mp3';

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
            audioUrl: existing.audioUrl.isNotEmpty
                ? existing.audioUrl
                : defaultAudio,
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
            audioUrl: defaultAudio,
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
        const SnackBar(content: Text("تمت استعادة الأذكار الافتراضية")),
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
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(Icons.add_circle_outline_rounded,
                      color: colorScheme.secondary),
                  title: const Text("إضافة ذكر جديد إلى هذه القائمة",
                      style: TextStyle(fontWeight: FontWeight.w700)),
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
                    title: const Text("فتح في نافذة مستقلة",
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onOpenStandaloneWindow!();
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded,
                      color: Color(0xFFD97706)),
                  title: const Text("استعادة الأذكار الافتراضية",
                      style: TextStyle(fontWeight: FontWeight.w700)),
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
                  labelStyle: GoogleFonts.ibmPlexSansArabic(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                  unselectedLabelStyle:
                      GoogleFonts.ibmPlexSansArabic(fontSize: 14),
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
    final bool isMorning = categoryName == 'أذكار الصباح';
    final bool isEvening = categoryName == 'أذكار المساء';
    final bool isPlayingThisFull =
        _isSequencePlaying && _sequenceLabel == categoryName;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Card(
            color: colorScheme.secondary.withOpacity(0.12),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      if (isMorning || isEvening) ...[
                        DrawnPeriodBadge(isMorning: isMorning, size: 50),
                        const SizedBox(width: 12),
                      ] else ...[
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.auto_stories_rounded,
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              categoryName,
                              style: TextStyle(
                                color: colorScheme.secondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              isPlayingThisFull
                                  ? "جاري تشغيل $categoryName ذكر ورا ذكر ($_sequenceIndex / $_sequenceTotal) — $_audioStatusText"
                                  : "تشغيل صوتي متتابع ذكر ورا ذكر • صوت مشاري العفاسي",
                              style: const TextStyle(fontSize: 12),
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
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: adhkarList.isEmpty
                          ? null
                          : () => _playFullCategoryAdhkar(
                              adhkarList, categoryName),
                      icon: Icon(
                        isPlayingThisFull
                            ? Icons.stop_circle_rounded
                            : Icons.play_circle_fill_rounded,
                      ),
                      label: Text(
                        isPlayingThisFull
                            ? "إيقاف تشغيل $categoryName"
                            : "تشغيل جميع $categoryName (ذكر ورا ذكر)",
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: (_isDownloadingOffline || adhkarList.isEmpty)
                          ? null
                          : () =>
                              _downloadCategoryOffline(adhkarList, categoryName),
                      icon: const Icon(Icons.offline_pin_rounded, size: 18),
                      label: Text(
                        _isDownloadingOffline
                            ? "جاري الحفظ للعمل بدون نت..."
                            : "حفظ صوت العفاسي للقسم للعمل بدون نت",
                      ),
                    ),
                  ),
                  if (_offlineDownloadStatus.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _offlineDownloadStatus,
                      style: TextStyle(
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
                      const Text("لا توجد أذكار في هذا القسم حالياً"),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: isCurrentPlaying
                            ? BorderSide(
                                color: colorScheme.secondary,
                                width: 1.8,
                              )
                            : BorderSide.none,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dhikr.text,
                              style: AppTheme.dhikrTextStyle(context, 1.0),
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
                                    style: TextStyle(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: "استماع بصوت العفاسي",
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
                                style: const TextStyle(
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

// ============================================================================
// 9. بوصلة قبلة احترافية بدون حساس مغناطيسي (بطريقة الشمس + التدوير اليدوي للشمال + المسافة والاتجاه)
// ============================================================================
class QiblaAndPrayerTab extends StatefulWidget {
  const QiblaAndPrayerTab({super.key});

  @override
  State<QiblaAndPrayerTab> createState() => _QiblaAndPrayerTabState();
}

class _QiblaAndPrayerTabState extends State<QiblaAndPrayerTab> {
  double _lat = PrayerAndHijriService.defaultLat;
  double _lng = PrayerAndHijriService.defaultLng;
  String _city = PrayerAndHijriService.defaultCity;
  int _hijriOffset = 0;

  // وضع التوجيه بدون حساس مغناطيسي:
  // 'sun'  -> توجيه عبر قرص الشمس (وجه أيقونة الشمس نحو الشمس الحقيقية فتُشير الكعبة للقبلة بدقة 100%)
  // 'manual' -> ضبط الشمال يدوياً أو بالسحب على البوصلة
  String _guideMode = 'sun';
  double _manualNorthHeadingDeg = 0.0;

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

  // حساب سمت الشمس الفلكي الحالي (Azimuth) بالدرجات من الشمال الحقيقي (0..360)
  double _calculateSunAzimuth(DateTime now, double lat, double lng) {
    final int doy = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final double tzHours = now.timeZoneOffset.inMinutes / 60.0;
    final double b = (2 * math.pi / 365.0) * (doy - 81);
    final double eotMinutes =
        9.87 * math.sin(2 * b) - 7.53 * math.cos(b) - 1.5 * math.sin(b);
    final double decl =
        (23.44 * math.pi / 180.0) * math.sin((2 * math.pi / 365.0) * (doy - 81));

    final double localHours = now.hour + now.minute / 60.0 + now.second / 3600.0;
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

  // حساب المسافة بالكيلومتر إلى الكعبة المشرفة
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

    final double activeNorthRef =
        _guideMode == 'sun' ? sunAzimuth : _manualNorthHeadingDeg;
    final double dialRotationDeg = -activeNorthRef;
    final double relativeQiblaDeg =
        (qiblaBearing - activeNorthRef + 360.0) % 360.0;
    final double relativeSunDeg =
        (sunAzimuth - activeNorthRef + 360.0) % 360.0;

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
          Text(
            "بوصلة القبلة والمواقيت",
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF10181C) : Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: colorScheme.primary.withOpacity(0.32),
                width: 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.primary.withOpacity(0.12),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text("بموقع الشمس (دقيق 100%)")),
                        selected: _guideMode == 'sun',
                        onSelected: (_) => setState(() => _guideMode = 'sun'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text("تدوير يدوي للشمال")),
                        selected: _guideMode == 'manual',
                        onSelected: (_) =>
                            setState(() => _guideMode = 'manual'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "زاوية القبلة: ${qiblaBearing.toStringAsFixed(1)}° ($directionText)",
                      style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669).withOpacity(0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        "${distanceKm.toStringAsFixed(0)} كم لمكة",
                        style: const TextStyle(
                          color: Color(0xFF059669),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                GestureDetector(
                  onPanUpdate: (details) {
                    if (_guideMode != 'manual') {
                      setState(() => _guideMode = 'manual');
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
                        showSunGuide: _guideMode == 'sun',
                        primaryColor: colorScheme.primary,
                        qiblaColor: const Color(0xFF059669),
                        neonColor: const Color(0xFF00F5D4),
                        isDark: isDark,
                      ),
                    ),
                  ),
                ),

                if (_guideMode == 'manual') ...[
                  const SizedBox(height: 8),
                  Slider(
                    value: _manualNorthHeadingDeg,
                    min: 0,
                    max: 360,
                    onChanged: (v) =>
                        setState(() => _manualNorthHeadingDeg = v),
                  ),
                ],

                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _guideMode == 'sun'
                        ? "وجّه أعلى هاتفك (نقطة الشمس الصفراء ☀️) نحو الشمس في السماء، وسيشير مؤشر الكعبة الأخضر مباشرة إلى القبلة بدقة فلكية دون حساس مغناطيسي."
                        : "اسحب قرص البوصلة أو حرّك الشريط لمطابقة حرف N مع جهة الشمال، وسيشير مؤشر الكعبة للقبلة مباشرة ($_city: $directionText).",
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, height: 1.5),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF162024) : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colorScheme.primary.withOpacity(0.22)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "$weekday — $hijriDate",
                        style: GoogleFonts.amiri(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      Text(
                        "ضبط الهلال: ${_hijriOffset >= 0 ? '+$_hijriOffset' : '$_hijriOffset'} يوم",
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Row(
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
              ],
            ),
          ),

          const SizedBox(height: 14),

          Text(
            "اختيار المدينة:",
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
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

          Text(
            "مواقيت الصلاة:",
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...prayers.entries.map((entry) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                leading: Icon(Icons.access_time_filled_rounded,
                    color: colorScheme.primary),
                title: Text(entry.key,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                trailing: Text(
                  PrayerAndHijriService.formatTime12h(entry.value),
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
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
  final Color primaryColor;
  final Color qiblaColor;
  final Color neonColor;
  final bool isDark;

  _ProQiblaCompassPainter({
    required this.dialRotationDeg,
    required this.qiblaNeedleDeg,
    required this.sunMarkerDeg,
    required this.showSunGuide,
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
        ..color = primaryColor.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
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
      Paint()..color = neonColor.withOpacity(0.38),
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
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.qiblaColor != qiblaColor ||
        oldDelegate.neonColor != neonColor ||
        oldDelegate.isDark != isDark;
  }
}

// ============================================================================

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
                  const Text(
                    "اختر ورداً جاهزاً أو عدّل نص الورد:",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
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
                    decoration: const InputDecoration(
                      labelText: "نص الورد اليومي (قابل للتعديل)",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _saveWirdSettings(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("عدد التكرار المطلوب:"),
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
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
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
            "خطة الورد اليومي لـ 30 يوماً ($completedDaysCount / 30 يوم)",
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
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

class CounterTab extends StatefulWidget {
  const CounterTab({super.key});

  @override
  State<CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<CounterTab> {
  int _currentCount = 0;
  int _targetCount = 33;
  int _beadShift = 0;
  String _selectedDhikr = "سبحان الله وبحمده";
  Map<String, int> _stats = {'tasbeeh': 0, 'istighfar': 0, 'other': 0};
  final List<String> _dhikrOptions = [
    "سبحان الله وبحمده",
    "أستغفر الله",
    "الحمدلله",
    "صلى الله على محمد",
    "لا إله إلا الله وحده لا شريك له"
  ];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final s = await AdhkarStatsService.loadStats();
    if (mounted) setState(() => _stats = s);
  }

  Future<void> _incrementCount() async {
    setState(() {
      _currentCount++;
      _beadShift = (_beadShift + 1) % 33;
    });

    final updatedStats = await AdhkarStatsService.recordDhikr(_selectedDhikr);
    if (mounted) setState(() => _stats = updatedStats);

    if (_currentCount > 0 && _currentCount % _targetCount == 0) {
      if (await Vibration.hasVibrator() ?? false) {
        Vibration.vibrate(duration: 140);
      }
    }
  }

  void _resetCount() {
    setState(() {
      _currentCount = 0;
      _beadShift = 0;
    });
  }

  void _setTarget(int target) {
    setState(() {
      _targetCount = target;
    });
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
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF162024) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.24),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text("المسبحة: $tasbeehTotal",
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text("استغفار: $istighfarTotal",
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text("المجموع: $grandTotal",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF162024) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.25),
                ),
              ),
              child: DropdownButton<String>(
                value: _selectedDhikr,
                isExpanded: true,
                style: GoogleFonts.ibmPlexSansArabic(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
                underline: const SizedBox.shrink(),
                onChanged: (String? newValue) {
                  if (newValue == null) return;
                  setState(() {
                    _selectedDhikr = newValue;
                    _currentCount = 0;
                    _beadShift = 0;
                    _targetCount = newValue == "أستغفر الله" ? 100 : 33;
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
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [33, 100, 1000].map((target) {
                final bool selected = _targetCount == target;
                return ChoiceChip(
                  label: Text(
                    "هدف $target",
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  selected: selected,
                  selectedColor: colorScheme.primary.withOpacity(0.18),
                  onSelected: (_) => _setTarget(target),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            // مسبحة تفاعلية بحبات المسبحة المحيطة والعداد
            GestureDetector(
              onTap: _incrementCount,
              child: SizedBox(
                width: 245,
                height: 245,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(245, 245),
                      painter: _TasbeehBeadsPainter(
                        beadCount: 16,
                        shiftStep: _beadShift,
                        primaryColor: colorScheme.primary,
                        accentColor: colorScheme.secondary,
                      ),
                    ),
                    SizedBox(
                      width: 175,
                      height: 175,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        backgroundColor: colorScheme.primary.withOpacity(0.14),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(colorScheme.primary),
                      ),
                    ),
                    Container(
                      width: 146,
                      height: 146,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? const Color(0xFF162024) : Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.primary.withOpacity(0.16),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentCount.toString(),
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                          ),
                          Text(
                            "من $_targetCount • تسبيح",
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.lightSubtext,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (completedRounds > 0)
                            Text(
                              "دورات: $completedRounds",
                              style: TextStyle(
                                fontSize: 11,
                                color: colorScheme.secondary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _resetCount,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text("تصفير المسبحة"),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TasbeehBeadsPainter extends CustomPainter {
  final int beadCount;
  final int shiftStep;
  final Color primaryColor;
  final Color accentColor;

  _TasbeehBeadsPainter({
    required this.beadCount,
    required this.shiftStep,
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double ringRadius = math.min(size.width, size.height) / 2 - 14;

    final threadPaint = Paint()
      ..color = primaryColor.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, ringRadius, threadPaint);

    final double baseOffsetAngle = (shiftStep * 2 * math.pi) / beadCount;
    for (int i = 0; i < beadCount; i++) {
      final double angle = baseOffsetAngle + (i * 2 * math.pi) / beadCount;
      final Offset beadCenter = Offset(
        center.dx + ringRadius * math.cos(angle),
        center.dy + ringRadius * math.sin(angle),
      );
      final bool isActiveBead = i == 0;
      canvas.drawCircle(
        beadCenter,
        isActiveBead ? 8.5 : 6.5,
        Paint()..color = isActiveBead ? accentColor : primaryColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TasbeehBeadsPainter oldDelegate) {
    return oldDelegate.beadCount != beadCount ||
        oldDelegate.shiftStep != shiftStep ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor;
  }
}

class NotificationsTab extends StatefulWidget {
  const NotificationsTab({super.key});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  bool _generalNotifications = true;
  bool _morningNotifications = true;
  bool _eveningNotifications = true;
  bool _periodicNotifications = true;
  bool _overlayEnabled = true;
  bool _backgroundWorkEnabled = true;
  bool _notificationSoundEnabled = true;
  bool _notificationVibrationEnabled = true;
  int _intervalMinutes = 10;
  String _overlayPosition = 'top';
  TimeOfDay _morningTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _eveningTime = const TimeOfDay(hour: 17, minute: 0);
  bool _previewVisible = false;
  bool _systemOverlayGranted = false;
  int _hijriOffset = 0;
  String _cityName = PrayerAndHijriService.defaultCity;

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
    _refreshOverlayPermissionStatus();
  }

  Future<void> _refreshOverlayPermissionStatus() async {
    final bool granted =
        await SystemOverlayPermissionHelper.isOverlayPermissionGranted();
    final cfg = await PrayerAndHijriService.loadLocationConfig();
    if (mounted) {
      setState(() {
        _systemOverlayGranted = granted;
        _hijriOffset = cfg['hijriOffset'] as int;
        _cityName = cfg['city'] as String;
      });
    }
  }

  Future<void> _loadNotificationSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _generalNotifications = prefs.getBool('generalNotifications') ?? true;
      _morningNotifications = prefs.getBool('morningNotifications') ?? true;
      _eveningNotifications = prefs.getBool('eveningNotifications') ?? true;
      _periodicNotifications = prefs.getBool('periodicNotifications') ?? true;
      _overlayEnabled = prefs.getBool('overlayNotificationsEnabled') ?? true;
      _backgroundWorkEnabled = prefs.getBool('backgroundWorkEnabled') ?? true;
      _notificationSoundEnabled = prefs.getBool('notificationSoundEnabled') ?? true;
      _notificationVibrationEnabled = prefs.getBool('notificationVibrationEnabled') ?? true;
      _intervalMinutes = prefs.getInt('intervalMinutes') ?? 10;
      _overlayPosition = prefs.getString('overlayPosition') ?? 'top';
      _morningTime = TimeOfDay(
        hour: prefs.getInt('morningHour') ?? 8,
        minute: prefs.getInt('morningMinute') ?? 0,
      );
      _eveningTime = TimeOfDay(
        hour: prefs.getInt('eveningHour') ?? 17,
        minute: prefs.getInt('eveningMinute') ?? 0,
      );
    });
  }

  Future<void> _saveAndReschedule(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is int) await prefs.setInt(key, value);
    if (value is String) await prefs.setString(key, value);
    await SystemOverlayPermissionHelper.scheduleExactAdhkarTimes(
      morningHour: prefs.getInt('morningHour') ?? 8,
      morningMinute: prefs.getInt('morningMinute') ?? 0,
      eveningHour: prefs.getInt('eveningHour') ?? 17,
      eveningMinute: prefs.getInt('eveningMinute') ?? 0,
      intervalMinutes: prefs.getInt('intervalMinutes') ?? 10,
      enabled: (prefs.getBool('generalNotifications') ?? true) &&
          (prefs.getBool('overlayNotificationsEnabled') ?? true),
    );
    try {
      await NotificationService.rescheduleAll();
    } catch (_) {}
  }

  Future<void> _selectTime(BuildContext context, bool isMorning) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isMorning ? _morningTime : _eveningTime,
    );
    if (picked != null) {
      setState(() {
        if (isMorning) {
          _morningTime = picked;
        } else {
          _eveningTime = picked;
        }
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(isMorning ? 'morningHour' : 'eveningHour', picked.hour);
      await prefs.setInt(
        isMorning ? 'morningMinute' : 'eveningMinute',
        picked.minute,
      );
      try {
        await NotificationService.rescheduleAll();
      } catch (_) {}
    }
  }

  Alignment _currentAlignment() {
    switch (_overlayPosition) {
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
    final colorScheme = Theme.of(context).colorScheme;
    final String hijriDateStr = PrayerAndHijriService.formatHijriDate(
      DateTime.now(),
      dayOffset: _hijriOffset,
    );

    return SafeArea(
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(20.0),
            children: [
              Text(
                "ضبط التنبيهات والظهور فوق التطبيقات",
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  "التنبيهات والجدولة تعمل متزامنة مع التاريخ الهجري: $hijriDateStr",
                  style: TextStyle(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text("تفعيل الإشعارات العامة"),
                value: _generalNotifications,
                onChanged: (bool value) {
                  setState(() => _generalNotifications = value);
                  _saveAndReschedule('generalNotifications', value);
                },
              ),
              const Divider(),
              SwitchListTile(
                title: const Text("الظهور فوق التطبيقات"),
                subtitle: const Text("إظهار الأسطوانة المنبثقة فوق الشاشة"),
                value: _overlayEnabled,
                onChanged: (bool value) {
                  setState(() => _overlayEnabled = value);
                  _saveAndReschedule('overlayNotificationsEnabled', value);
                },
              ),
              SwitchListTile(
                title: const Text("العمل في الخلفية"),
                subtitle: const Text("استمرار الجدولة والتنبيهات في الخلفية"),
                value: _backgroundWorkEnabled,
                onChanged: (bool value) {
                  setState(() => _backgroundWorkEnabled = value);
                  _saveAndReschedule('backgroundWorkEnabled', value);
                },
              ),
              SwitchListTile(
                title: const Text("تفعيل الصوت مع الإشعارات"),
                subtitle: const Text("تشغيل صوت التنبيه عند ظهور الإشعار"),
                value: _notificationSoundEnabled,
                onChanged: (bool value) {
                  setState(() => _notificationSoundEnabled = value);
                  _saveAndReschedule('notificationSoundEnabled', value);
                },
              ),
              SwitchListTile(
                title: const Text("تفعيل الاهتزاز مع الإشعارات"),
                subtitle: const Text("اهتزاز الهاتف عند ظهور الإشعار"),
                value: _notificationVibrationEnabled,
                onChanged: (bool value) {
                  setState(() => _notificationVibrationEnabled = value);
                  _saveAndReschedule('notificationVibrationEnabled', value);
                },
              ),
              ListTile(
                title: const Text("مكان ظهور الإشعار الأسطواني"),
                trailing: DropdownButton<String>(
                  value: _overlayPosition,
                  items: const [
                    DropdownMenuItem(value: 'top', child: Text("أعلى الشاشة")),
                    DropdownMenuItem(value: 'center', child: Text("وسط الشاشة")),
                    DropdownMenuItem(value: 'bottom', child: Text("أسفل الشاشة")),
                  ],
                  onChanged: (String? val) {
                    if (val != null) {
                      setState(() => _overlayPosition = val);
                      _saveAndReschedule('overlayPosition', val);
                    }
                  },
                ),
              ),
              const Divider(),
              SwitchListTile(
                title: const Text("الأذكار المنبثقة الدورية"),
                subtitle:
                    const Text("إظهار ذكر منبثق بأسطوانة بيضاء وحافة نيون"),
                value: _periodicNotifications,
                onChanged: (bool value) {
                  setState(() => _periodicNotifications = value);
                  _saveAndReschedule('periodicNotifications', value);
                },
              ),
              ListTile(
                title: const Text("تكرار الإشعار المنبثق كل:"),
                trailing: DropdownButton<int>(
                  value: _intervalMinutes,
                  items: const [
                    DropdownMenuItem(value: 5, child: Text("5 دقائق")),
                    DropdownMenuItem(value: 10, child: Text("10 دقائق")),
                    DropdownMenuItem(value: 15, child: Text("15 دقيقة")),
                    DropdownMenuItem(value: 30, child: Text("30 دقيقة")),
                    DropdownMenuItem(value: 60, child: Text("ساعة واحدة")),
                  ],
                  onChanged: (int? val) {
                    if (val != null) {
                      setState(() => _intervalMinutes = val);
                      _saveAndReschedule('intervalMinutes', val);
                    }
                  },
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                child: _ModernHeroPillButton(
                  icon: _systemOverlayGranted
                      ? Icons.verified_rounded
                      : Icons.layers_rounded,
                  label: _systemOverlayGranted
                      ? "الظهور فوق التطبيقات: مفعّل (فتح الإعدادات)"
                      : "إعدادات النظام: الظهور فوق التطبيقات (غير مفعّل)",
                  accentColor: _systemOverlayGranted
                      ? const Color(0xFF059669)
                      : const Color(0xFFD97706),
                  onTap: () async {
                    await SystemOverlayPermissionHelper
                        .openDisplayOverAppsSettings();
                    await Future<void>.delayed(
                        const Duration(milliseconds: 500));
                    await _refreshOverlayPermissionStatus();
                  },
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                child: _ModernHeroPillButton(
                  icon: Icons.notifications_active_rounded,
                  label: "مزامنة جدولة التنبيهات مع التاريخ الهجري",
                  accentColor: const Color(0xFF059669),
                  onTap: () async {
                    try {
                      await NotificationService.rescheduleAll();
                    } catch (_) {}
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "تمت مزامنة التنبيهات مع التاريخ الهجري: $hijriDateStr",
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                child: _ModernHeroPillButton(
                  icon: Icons.notifications_active_rounded,
                  label: "تجربة ظهور الإشعار الأسطواني الآن",
                  accentColor: colorScheme.primary,
                  onTap: () {
                    setState(() => _previewVisible = true);
                  },
                ),
              ),
              const Divider(),
              SwitchListTile(
                secondary: const DrawnPeriodBadge(isMorning: true, size: 42),
                title: const Text("تذكير أذكار الصباح"),
                value: _morningNotifications,
                onChanged: (bool value) {
                  setState(() => _morningNotifications = value);
                  _saveAndReschedule('morningNotifications', value);
                },
              ),
              ListTile(
                title: const Text("وقت أذكار الصباح"),
                subtitle: Text(_morningTime.format(context)),
                trailing: const Icon(Icons.access_time_rounded),
                onTap: () => _selectTime(context, true),
              ),
              const Divider(),
              SwitchListTile(
                secondary: const DrawnPeriodBadge(isMorning: false, size: 42),
                title: const Text("تذكير أذكار المساء"),
                value: _eveningNotifications,
                onChanged: (bool value) {
                  setState(() => _eveningNotifications = value);
                  _saveAndReschedule('eveningNotifications', value);
                },
              ),
              ListTile(
                title: const Text("وقت أذكار المساء"),
                subtitle: Text(_eveningTime.format(context)),
                trailing: const Icon(Icons.access_time_rounded),
                onTap: () => _selectTime(context, false),
              ),
            ],
          ),
          if (_previewVisible)
            Align(
              alignment: _currentAlignment(),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: GestureDetector(
                  onTap: () => setState(() => _previewVisible = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFF00F5D4),
                        width: 2.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF00F5D4).withOpacity(0.45),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          color: Color(0xFF0F766E),
                        ),
                        SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبَْانَ اللَّهِ الْعَظِيمِ",
                            style: TextStyle(
                              color: Color(0xFF111827),
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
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
      'تطبيق أذكاري — رفيقك اليومي للأذكار، التسبيح، ورد اليوم، القبلة، ومواقيت الصلاة.',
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
            "المزيد",
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.16)),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.calendar_month_rounded,
                    color: colorScheme.primary),
              ),
              title: const Text("ورد اليوم وخطة 30 يوماً",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle:
                  const Text("اختيار الورد، التكرار، التعديل، ومتابعة 30 يوماً"),
              trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
              onTap: widget.onOpenWirdPage,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colorScheme.secondary.withOpacity(0.16)),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.secondary.withOpacity(0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.open_in_new_rounded,
                    color: colorScheme.secondary),
              ),
              title: const Text("نافذة الأذكار المستقلة",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text("إضافة، تعديل، حذف، أو مسح جميع الأذكار"),
              trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
              onTap: widget.onOpenAdhkarWindow,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF162024) : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colorScheme.primary.withOpacity(0.22)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "حجم الخط وحجمه لكبار السن",
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        "${(_fontScale * 100).toInt()}%",
                        style: TextStyle(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _fontScale.clamp(0.8, 1.8),
                  min: 0.8,
                  max: 1.8,
                  divisions: 10,
                  label: "${(_fontScale * 100).toInt()}%",
                  onChanged: (double value) => _applyFontScale(value),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text("عادي (100%)",
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      selected: (_fontScale - 1.0).abs() < 0.05,
                      onSelected: (_) => _applyFontScale(1.0),
                    ),
                    ChoiceChip(
                      label: const Text("كبير (130%)",
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      selected: (_fontScale - 1.3).abs() < 0.05,
                      onSelected: (_) => _applyFontScale(1.3),
                    ),
                    ChoiceChip(
                      label: const Text("كبار السن (160%)",
                          style: TextStyle(fontWeight: FontWeight.w700)),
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
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: ListTile(
              title: const Text("الوضع الليلي",
                  style: TextStyle(fontWeight: FontWeight.bold)),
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
                    value: ThemeMode.system,
                    child: Text("نظام الهاتف"),
                  ),
                  DropdownMenuItem(value: ThemeMode.light, child: Text("فاتح")),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text("داكن")),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _ModernHeroPillButton(
            icon: Icons.share_rounded,
            label: "مشاركة التطبيق للأجر",
            accentColor: Colors.green,
            onTap: () => _shareApp(context),
          ),
        ],
      ),
    );
  }
}
