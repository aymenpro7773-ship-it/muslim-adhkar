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

class AlafasyOfflineCacheService {
  static Future<File> _cacheFileForUrl(String url) async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final Directory cacheDir = Directory('${dir.path}/alafasy_audio_cache');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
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

  static const String firstTimeNotice =
      "تنبيه: عند تشغيل الصوت لأول مرة فقط يحتاج إلى إنترنت، وبعدها يعمل دائماً بلا انقطاع وبدون إنترنت";

  static Future<Source> resolveAudioSource(
    String url, {
    void Function(String status)? onStatus,
    void Function(String notice)? onFirstTimeInternetNotice,
  }) async {
    final File localFile = await _cacheFileForUrl(url);
    if (await localFile.exists() && await localFile.length() > 2048) {
      onStatus?.call("تشغيل من الذاكرة (بدون إنترنت)");
      return DeviceFileSource(localFile.path, mimeType: 'audio/mpeg');
    }

    onFirstTimeInternetNotice?.call(firstTimeNotice);
    onStatus?.call(firstTimeNotice);
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      Uri currentUri = Uri.parse(url);
      HttpClientResponse? response;
      for (int redirect = 0; redirect < 5; redirect++) {
        final HttpClientRequest request = await client.getUrl(currentUri);
        request.followRedirects = false;
        request.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0');
        request.headers.set(HttpHeaders.acceptHeader, 'audio/mpeg, audio/*, */*');
        final HttpClientResponse res =
            await request.close().timeout(const Duration(seconds: 25));
        if (res.isRedirect ||
            res.statusCode == 301 ||
            res.statusCode == 302 ||
            res.statusCode == 307 ||
            res.statusCode == 308) {
          final String? loc = res.headers.value(HttpHeaders.locationHeader);
          await res.drain<void>();
          if (loc == null || loc.isEmpty) break;
          currentUri = currentUri.resolve(loc);
          continue;
        }
        response = res;
        break;
      }

      if (response != null &&
          response.statusCode >= 200 &&
          response.statusCode < 300) {
        final File tempFile = File('${localFile.path}.tmp');
        final IOSink sink = tempFile.openWrite();
        await response.pipe(sink);
        await sink.flush();
        await sink.close();
        if (await tempFile.exists() && await tempFile.length() > 2048) {
          if (await localFile.exists()) {
            await localFile.delete();
          }
          await tempFile.rename(localFile.path);
          onStatus?.call("تم الحفظ وسيعمل بدون إنترنت لاحقاً");
          return DeviceFileSource(localFile.path, mimeType: 'audio/mpeg');
        } else if (await tempFile.exists()) {
          await tempFile.delete();
        }
      }
    } catch (_) {
      // Fallback to direct streaming if file write fails
    } finally {
      client.close(force: true);
    }

    return UrlSource(url, mimeType: 'audio/mpeg');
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

  void _openLibraryAt(int tabIndex) {
    setState(() {
      _initialLibraryTabIndex = tabIndex;
      _selectedIndex = 1;
    });
  }

  void _openStandaloneAdhkarWindow({int initialTabIndex = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdhkarStandaloneWindow(initialTabIndex: initialTabIndex),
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
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: GoogleFonts.ibmPlexSansArabic(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class AzkariMosqueEmblem extends StatelessWidget {
  final String title;
  final String subtitle;

  const AzkariMosqueEmblem({
    super.key,
    this.title = "أذكاري",
    this.subtitle = "أَلا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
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

    // قاعدة المسجد
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.23, h * 0.54, w * 0.54, h * 0.22),
        const Radius.circular(4),
      ),
      mosqueFill,
    );

    // زخرفة منقوشة على واجهة المسجد
    canvas.drawLine(
      Offset(w * 0.28, h * 0.61),
      Offset(w * 0.72, h * 0.61),
      engravePaint,
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.67), w * 0.045, engravePaint);

    // القبة الرئيسية المنقوشة
    final domePath = Path()
      ..moveTo(w * 0.33, h * 0.54)
      ..quadraticBezierTo(w * 0.33, h * 0.30, w * 0.50, h * 0.24)
      ..quadraticBezierTo(w * 0.67, h * 0.30, w * 0.67, h * 0.54)
      ..close();
    canvas.drawPath(domePath, mosqueFill);

    // خطوط نقش على القبة
    canvas.drawArc(
      Rect.fromLTWH(w * 0.39, h * 0.27, w * 0.22, h * 0.27),
      0,
      math.pi,
      false,
      engravePaint,
    );

    // المئذنة اليسرى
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

    // المئذنة اليمنى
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

    // هلال أعلى القبة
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
  static const String _storageKey = 'custom_adhkar_list_v1';
  static const String _initializedKey = 'custom_adhkar_initialized_v1';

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
    final List<DhikrRecord> items = [];
    try {
      final String raw = await rootBundle.loadString('assets/data/adhkar.json');
      final decoded = json.decode(raw);
      if (decoded is List) {
        for (int i = 0; i < decoded.length; i++) {
          if (decoded[i] is Map) {
            items.add(
              DhikrRecord.fromJson(
                Map<String, dynamic>.from(decoded[i] as Map),
                i,
                forceOfficial: true,
              ),
            );
          }
        }
      }
    } catch (_) {}

    if (items.isEmpty) {
      items.addAll([
        DhikrRecord(
          id: 'm_1',
          category: 'أذكار الصباح',
          text:
              'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لا إِلَهَ إِلا اللَّهُ وَحْدَهُ لا شَرِيكَ لَهُ.',
          count: 1,
          reward: 'بركة الصباح وحفظ اليوم',
          audioUrl: 'https://server8.mp3quran.net/afs/001.mp3',
        ),
        DhikrRecord(
          id: 'm_2',
          category: 'أذكار الصباح',
          text:
              'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ.',
          count: 1,
          reward: 'توكل واستعانة بالله',
          audioUrl: 'https://server8.mp3quran.net/afs/002.mp3',
        ),
        DhikrRecord(
          id: 'e_1',
          category: 'أذكار المساء',
          text:
              'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لا إِلَهَ إِلا اللَّهُ وَحْدَهُ لا شَرِيكَ لَهُ.',
          count: 1,
          reward: 'سكينة المساء وحفظ الليل',
          audioUrl: 'https://server8.mp3quran.net/afs/114.mp3',
        ),
        DhikrRecord(
          id: 'e_2',
          category: 'أذكار المساء',
          text:
              'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
          count: 3,
          reward: 'حفظ وطمأنينة',
          audioUrl: 'https://server8.mp3quran.net/afs/113.mp3',
        ),
        DhikrRecord(
          id: 'i_1',
          category: 'الاستغفار والتسبيح',
          text:
              'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لا إِلَهَ إِلا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ.',
          count: 100,
          reward: 'تفريج الهموم وتيسير الأمور',
          audioUrl: 'https://server8.mp3quran.net/afs/071.mp3',
        ),
        DhikrRecord(
          id: 'g_1',
          category: 'أدعية وأوراد',
          text:
              'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.',
          count: 3,
          reward: 'جامع خير الدنيا والآخرة',
          audioUrl: 'https://server8.mp3quran.net/afs/002.mp3',
        ),
      ]);
    }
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

class TodayTab extends StatefulWidget {
  final VoidCallback onOpenMorningAdhkar;
  final VoidCallback onOpenEveningAdhkar;
  final VoidCallback onOpenTasbeeh;
  final void Function(int tabIndex) onOpenAdhkarWindow;
  final VoidCallback onOpenWirdPage;

  const TodayTab({
    super.key,
    required this.onOpenMorningAdhkar,
    required this.onOpenEveningAdhkar,
    required this.onOpenTasbeeh,
    required this.onOpenAdhkarWindow,
    required this.onOpenWirdPage,
  });

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  Timer? _hourlyReminderTimer;
  bool _showHourlyPrompt = false;
  String _hourlyDhikrText =
      'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ';
  int _hourlyTarget = 33;
  Map<String, int> _stats = {'tasbeeh': 0, 'istighfar': 0, 'other': 0};

  @override
  void initState() {
    super.initState();
    _loadHourlyWirdSummary();
    _refreshStats();
    _hourlyReminderTimer = Timer.periodic(const Duration(minutes: 60), (_) {
      if (mounted) {
        _loadHourlyWirdSummary();
        setState(() => _showHourlyPrompt = true);
      }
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
      _hourlyTarget = prefs.getInt('daily_wird_count') ?? 33;
    });
  }

  @override
  void dispose() {
    _hourlyReminderTimer?.cancel();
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

    final int hour = DateTime.now().hour;
    final bool isMorning = hour < 12;
    final String greeting =
        isMorning ? "صباح الخير والبركة" : "مساء الخير والسكينة";
    final String mainAdhkar = isMorning ? "أذكار الصباح" : "أذكار المساء";
    final VoidCallback openMainAdhkar =
        isMorning ? widget.onOpenMorningAdhkar : widget.onOpenEveningAdhkar;

    final StoryItem storyOfDay =
        dailyStories[DateTime.now().day % dailyStories.length];

    final int tasbeeh = _stats['tasbeeh'] ?? 0;
    final int istighfar = _stats['istighfar'] ?? 0;
    final int other = _stats['other'] ?? 0;
    final int totalAll = tasbeeh + istighfar + other;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AzkariMosqueEmblem(
              title: "أذكاري",
              subtitle: greeting,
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
            if (_showHourlyPrompt) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF00F5D4), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00F5D4).withOpacity(0.30),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.alarm_rounded,
                            color: Color(0xFF0F766E)),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            "تذكير الورد كل ساعة",
                            style: TextStyle(
                              color: Color(0xFF111827),
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        Text(
                          "$_hourlyTarget مرة",
                          style: const TextStyle(
                            color: Color(0xFF0F766E),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _hourlyDhikrText,
                      style: GoogleFonts.amiri(
                        fontSize: 20,
                        color: const Color(0xFF111827),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() => _showHourlyPrompt = false);
                              widget.onOpenWirdPage();
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F766E),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text("نبدأ"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() => _showHourlyPrompt = false);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF111827),
                              side: const BorderSide(color: Color(0xFF9CA3AF)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text("وقت لاحق"),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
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
                    icon: Icons.calendar_month_rounded,
                    label: "ورد اليوم",
                    accentColor: colorScheme.primary,
                    onTap: widget.onOpenWirdPage,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ModernHeroPillButton(
                    icon: Icons.grain_rounded,
                    label: "المسبحة",
                    accentColor: colorScheme.secondary,
                    onTap: widget.onOpenTasbeeh,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: _ModernHeroPillButton(
                icon: Icons.open_in_new_rounded,
                label: "نافذة الأذكار المستقلة",
                accentColor: const Color(0xFF0F766E),
                onTap: () => widget.onOpenAdhkarWindow(0),
              ),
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
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                          onPressed: () => _openStorySheet(context, storyOfDay),
                          icon: const Icon(Icons.menu_book_rounded, size: 18),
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
        color: color.withOpacity(0.11),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 19,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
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
    final idx = dailyStories.indexWhere(
      (s) => s.number == widget.initialStory.number,
    );
    _currentIndex = idx >= 0 ? idx : 0;
  }

  void _goNext() {
    setState(() {
      final int next = _currentIndex + 1;
      _currentIndex = next >= dailyStories.length ? 0 : next;
    });
  }

  void _goPrevious() {
    setState(() {
      final int prev = _currentIndex - 1;
      _currentIndex = prev < 0 ? dailyStories.length - 1 : prev;
    });
  }

  @override
  Widget build(BuildContext context) {
    final story = dailyStories[_currentIndex];
    final colorScheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "قصة ونصيحة ${story.number} من ${dailyStories.length}",
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _goPrevious,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        tooltip: "السابق",
                      ),
                      IconButton(
                        onPressed: _goNext,
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: "التالي",
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                story.title,
                style: GoogleFonts.amiri(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        story.fullText,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              height: 1.85,
                            ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.secondary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: colorScheme.secondary.withOpacity(0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lightbulb_outline_rounded,
                              color: colorScheme.secondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "الخلاصة والنصيحة: ${story.lesson}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
        title: const Text("نافذة الأذكار"),
      ),
      body: AdhkarLibraryTab(
        initialTabIndex: initialTabIndex,
        showOpenWindowButton: false,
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
  String _audioStatusText = "أول مرة بالنت — ثم يعمل بدون نت";
  int _sequenceIndex = 0;
  int _sequenceTotal = 0;

  static const List<String> _categories = [
    'أذكار الصباح',
    'أذكار المساء',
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
      if (mounted) {
        setState(() {
          _allAdhkar = items;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _stopAllAudio() async {
    try {
      await _completeSub?.cancel();
      _completeSub = null;
      await _audioPlayer.stop();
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

  StreamSubscription<void>? _completeSub;

  static const List<String> _fallbackAudioUrls = [
    'https://everyayah.com/data/Alafasy_128kbps/001001.mp3',
    'https://everyayah.com/data/Alafasy_128kbps/112001.mp3',
    'https://everyayah.com/data/Alafasy_128kbps/113001.mp3',
    'https://everyayah.com/data/Alafasy_128kbps/114001.mp3',
    'https://server8.mp3quran.net/afs/001.mp3',
    'https://server8.mp3quran.net/afs/112.mp3',
    'https://server8.mp3quran.net/afs/113.mp3',
    'https://server8.mp3quran.net/afs/114.mp3',
  ];

  String _defaultAudioForCategoryAndIndex(String category, int index) {
    const List<String> morningUrls = [
      'https://everyayah.com/data/Alafasy_128kbps/001001.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/002255.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/112001.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/113001.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/114001.mp3',
    ];
    const List<String> eveningUrls = [
      'https://everyayah.com/data/Alafasy_128kbps/002285.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/002286.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/112001.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/113001.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/114001.mp3',
    ];
    const List<String> generalUrls = [
      'https://everyayah.com/data/Alafasy_128kbps/001002.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/002201.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/003008.mp3',
      'https://everyayah.com/data/Alafasy_128kbps/094001.mp3',
    ];
    if (category == 'أذكار الصباح') {
      return morningUrls[index % morningUrls.length];
    } else if (category == 'أذكار المساء') {
      return eveningUrls[index % eveningUrls.length];
    }
    return generalUrls[index % generalUrls.length];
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
      const Duration(minutes: 4),
      onTimeout: () {},
    );
    await _completeSub?.cancel();
    _completeSub = null;
  }

  Future<void> _playWithFallback(String primaryUrl) async {
    final List<String> candidates = <String>[
      if (primaryUrl.trim().isNotEmpty) primaryUrl.trim(),
      ..._fallbackAudioUrls,
    ];

    Object? lastError;
    for (final String candidateUrl in candidates) {
      try {
        await _configureAudioPlayer();
        await _audioPlayer.setReleaseMode(ReleaseMode.stop);
        final Source source =
            await AlafasyOfflineCacheService.resolveAudioSource(
          candidateUrl,
          onStatus: (st) {
            if (mounted) setState(() => _audioStatusText = st);
          },
          onFirstTimeInternetNotice: (notice) {
            if (mounted) {
              ScaffoldMessenger.of(context).clearSnackBars();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(notice),
                  duration: const Duration(seconds: 4),
                ),
              );
            }
          },
        );
        await _audioPlayer.stop();
        await _audioPlayer.setSource(source);
        await _audioPlayer.resume();
        return;
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? Exception('Audio playback failed');
  }

  Future<void> _toggleAudio(DhikrRecord item) async {
    try {
      if (_isPlaying && _playingId == item.id && !_isSequencePlaying) {
        await _audioPlayer.pause();
        if (mounted) setState(() => _isPlaying = false);
      } else {
        await _stopAllAudio();
        await _playWithFallback(item.audioUrl);
        if (mounted) {
          setState(() {
            _isPlaying = true;
            _playingId = item.id;
          });
        }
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "تعذر تشغيل الصوت — تأكد من اتصال الإنترنت في المرة الأولى للتحميل",
            ),
          ),
        );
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

    final List<DhikrRecord> playable = List<DhikrRecord>.generate(
      categoryItems.length,
      (i) {
        final d = categoryItems[i];
        return DhikrRecord(
          id: d.id,
          category: d.category,
          text: d.text,
          count: d.count,
          reward: d.reward,
          isCustom: d.isCustom,
          audioUrl: d.audioUrl.trim().isNotEmpty
              ? d.audioUrl.trim()
              : _defaultAudioForCategoryAndIndex(d.category, i),
        );
      },
    );

    if (playable.isEmpty) return;

    await _stopAllAudio();
    if (!mounted) return;

    setState(() {
      _isSequencePlaying = true;
      _isPlaying = true;
      _sequenceLabel = label;
      _sequenceTotal = playable.length;
      _sequenceIndex = 0;
    });

    try {
      for (int i = 0; i < playable.length; i++) {
        if (!mounted || !_isSequencePlaying || _sequenceLabel != label) break;
        setState(() {
          _sequenceIndex = i + 1;
          _playingId = playable[i].id;
        });
        await _playWithFallback(playable[i].audioUrl);
        await _waitForCurrentClipComplete();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("تعذر متابعة تشغيل $label")),
        );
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
    final audioController = TextEditingController(
      text: existing?.audioUrl ??
          (selectedCategory == 'أذكار المساء'
              ? 'https://server8.mp3quran.net/afs/114.mp3'
              : 'https://server8.mp3quran.net/afs/001.mp3'),
    );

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
                          setDialogState(() {
                            selectedCategory = val;
                            if (existing == null) {
                              audioController.text = val == 'أذكار المساء'
                                  ? 'https://server8.mp3quran.net/afs/114.mp3'
                                  : 'https://server8.mp3quran.net/afs/001.mp3';
                            }
                          });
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
                    const SizedBox(height: 10),
                    TextField(
                      controller: audioController,
                      decoration: const InputDecoration(
                        labelText: "رابط صوت العفاسي (MP3)",
                      ),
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
      final String audioVal = audioController.text.trim().isNotEmpty
          ? audioController.text.trim()
          : (selectedCategory == 'أذكار المساء'
              ? 'https://server8.mp3quran.net/afs/114.mp3'
              : 'https://server8.mp3quran.net/afs/001.mp3');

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
            audioUrl: audioVal,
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
            audioUrl: audioVal,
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
    final int safeIndex = widget.initialTabIndex.clamp(0, 3);

    return SafeArea(
      child: DefaultTabController(
        length: 4,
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
                  unselectedLabelStyle: GoogleFonts.ibmPlexSansArabic(fontSize: 14),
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
                                  : "تشغيل صوتي متتابع ذكر ورا ذكر — يعمل بدون نت بعد أول مرة",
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
                                if (dhikr.isCustom)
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

  final List<String> _presets = [
    "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
    "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ",
    "لا إِلَهَ إِلا اللَّهُ وَحْدَهُ لا شَرِيكَ لَهُ",
    "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ",
  ];

  @override
  void initState() {
    super.initState();
    _loadWirdData();
  }

  Future<void> _loadWirdData() async {
    final prefs = await SharedPreferences.getInstance();
    final String savedText = prefs.getString('daily_wird_text') ?? _presets[0];
    final int savedTarget = prefs.getInt('daily_wird_count') ?? 33;
    final int savedDone = prefs.getInt('daily_wird_done') ?? 0;
    final String? daysRaw = prefs.getString('wird_30_days_v1');

    List<bool> loadedDays = List<bool>.filled(30, false);
    if (daysRaw != null) {
      try {
        final decoded = json.decode(daysRaw);
        if (decoded is List && decoded.length == 30) {
          loadedDays = decoded.map((e) => e == true).toList();
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _wirdController.text = savedText;
        _targetCount = savedTarget;
        _doneToday = savedDone;
        _thirtyDaysPlan = loadedDays;
      });
    }
  }

  Future<void> _saveWirdSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'daily_wird_text',
      _wirdController.text.trim().isEmpty
          ? _presets[0]
          : _wirdController.text.trim(),
    );
    await prefs.setInt('daily_wird_count', _targetCount);
    await prefs.setInt('daily_wird_done', _doneToday);
    await prefs.setString('wird_30_days_v1', json.encode(_thirtyDaysPlan));
  }

  @override
  void dispose() {
    _wirdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final int completedDaysCount = _thirtyDaysPlan.where((d) => d).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("ورد اليوم وخطة 30 يوماً"),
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
    });

    final updatedStats = await AdhkarStatsService.recordDhikr(_selectedDhikr);
    if (mounted) setState(() => _stats = updatedStats);

    if (_currentCount > 0 && _currentCount % _targetCount == 0) {
      if (await Vibration.hasVibrator() ?? false) {
        Vibration.vibrate(duration: 120);
      }
    }
  }

  void _resetCount() {
    setState(() {
      _currentCount = 0;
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
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.primary.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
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
            const SizedBox(height: 16),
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
                  side: BorderSide(
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.primary.withOpacity(0.3),
                  ),
                  onSelected: (_) => _setTarget(target),
                );
              }).toList(),
            ),
            const SizedBox(height: 32),
            GestureDetector(
              onTap: _incrementCount,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.primary.withOpacity(0.18),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 214,
                      height: 214,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 16,
                        backgroundColor: colorScheme.primary.withOpacity(0.14),
                        valueColor:
                            AlwaysStoppedAnimation<Color>(colorScheme.primary),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _currentCount.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                        Text(
                          "من $_targetCount",
                          style: const TextStyle(color: AppColors.lightSubtext),
                        ),
                        if (completedRounds > 0) ...[
                          const SizedBox(height: 4),
                          Text(
                            "الدورات المكتملة: $completedRounds",
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 36),
            ElevatedButton.icon(
              onPressed: _resetCount,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text("ابدأ من جديد"),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: Colors.white,
                elevation: 4,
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
  int _intervalMinutes = 10;
  String _overlayPosition = 'top';
  TimeOfDay _morningTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _eveningTime = const TimeOfDay(hour: 17, minute: 0);
  bool _previewVisible = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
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

    return SafeArea(
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(20.0),
            children: [
              Text(
                "ضبط التنبيهات",
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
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
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: GestureDetector(
                  onTap: () => setState(() => _previewVisible = false),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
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
                            "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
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
      'تطبيق أذكاري — رفيقك اليومي للأذكار، التسبيح، ورد اليوم، والقصص الإيمانية.',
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
