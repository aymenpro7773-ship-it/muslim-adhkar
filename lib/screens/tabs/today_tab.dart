import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../services/adhan_service.dart';
import '../../services/azkari_hub_service.dart';
import '../../theme/app_theme.dart';

class TodayHijriEvent {
  final int hijriMonth;
  final int hijriDay;
  final String title;
  final String summary;

  const TodayHijriEvent({
    required this.hijriMonth,
    required this.hijriDay,
    required this.title,
    required this.summary,
  });
}

class TodayStoryData {
  final String title;
  final String excerpt;
  final String fullText;
  final String lesson;

  const TodayStoryData({
    required this.title,
    required this.excerpt,
    required this.fullText,
    required this.lesson,
  });
}

class TodayTab extends StatefulWidget {
  final Map<String, int> stats;
  final String fontFamily;
  final double appFontScale;
  final double largeTextScale;
  final double smallTextScale;
  final bool showOrnamentation;
  final void Function(int sectionIndex) onOpenAdhkarSection;
  final VoidCallback onOpenTasbih;
  final VoidCallback onOpenQibla;
  final VoidCallback onOpenNotif;
  final Future<void> Function() onStoryRead;

  const TodayTab({
    super.key,
    required this.stats,
    required this.fontFamily,
    required this.appFontScale,
    required this.largeTextScale,
    required this.smallTextScale,
    required this.showOrnamentation,
    required this.onOpenAdhkarSection,
    required this.onOpenTasbih,
    required this.onOpenQibla,
    required this.onOpenNotif,
    required this.onStoryRead,
  });

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  String _locationLabel = 'إب • توقيت اليوم';
  bool _isRefreshingPrayers = false;

  Map<String, TimeOfDay> _prayerTimes =
      Map<String, TimeOfDay>.from(
    AzkariHubService.defaultPrayerTimesForToday(),
  );

  static const List<String> _adhkarSections = [
    'أذكار الصباح',
    'أذكار المساء',
    'أذكار بعد الصلاة',
    'الرقية الشرعية',
    'أذكار الجمعة والكهف',
    'أدعية قرآنية ونبوية',
    'أذكار النوم والاستيقاظ',
    'أذكار دخول وخروج',
    'أذكار متنوعة',
  ];

  static const List<TodayHijriEvent> _hijriEvents = [
    TodayHijriEvent(
      hijriMonth: 1,
      hijriDay: 1,
      title: 'غرة العام الهجري',
      summary:
          'بداية السنة الهجرية التي أرّخ فيها الصحابة للهجرة النبوية الشريفة إلى المدينة المنورة.',
    ),
    TodayHijriEvent(
      hijriMonth: 1,
      hijriDay: 10,
      title: 'يوم عاشوراء',
      summary:
          'يوم نجّى الله فيه موسى عليه السلام وقومه، ويُستحب صيامه لما ورد في فضله.',
    ),
    TodayHijriEvent(
      hijriMonth: 3,
      hijriDay: 12,
      title: 'ذكرى الهجرة النبوية في ربيع الأول',
      summary:
          'شهر وصول النبي ﷺ إلى المدينة المنورة وبناء مسجد قباء والمسجد النبوي.',
    ),
    TodayHijriEvent(
      hijriMonth: 6,
      hijriDay: 25,
      title: '25 جمادى الآخرة في تاريخ المسلمين',
      summary:
          'تذكير بحلق العلم والذكر وعمارة المساجد في حواضر الإسلام عبر القرون.',
    ),
    TodayHijriEvent(
      hijriMonth: 9,
      hijriDay: 17,
      title: 'غزوة بدر الكبرى — يوم الفرقان',
      summary:
          'نصر الله المؤمنين في بدر في السابع عشر من رمضان المبارك.',
    ),
    TodayHijriEvent(
      hijriMonth: 9,
      hijriDay: 21,
      title: 'فتح مكة المكرمة',
      summary:
          'دخول النبي ﷺ مكة فاتحاً متواضعاً وعفوه عن أهلها.',
    ),
    TodayHijriEvent(
      hijriMonth: 12,
      hijriDay: 9,
      title: 'يوم عرفة',
      summary:
          'ركن الحج الأعظم وصيامه لغير الحاج يكفّر سنة ماضية وسنة باقية.',
    ),
    TodayHijriEvent(
      hijriMonth: 12,
      hijriDay: 10,
      title: 'عيد الأضحى المبارك',
      summary:
          'يوم النحر والتكبير والذكر في العاشر من ذي الحجة.',
    ),
  ];

  static const List<TodayStoryData> _stories = [
    TodayStoryData(
      title: 'الاستغفار ومفاتيح الفرج',
      excerpt:
          'قال تعالى: (فَقُلْتُ اسْتَغْفِرُوا رَبَّكُمْ إِنَّهُ كَانَ غَفَّارًا).',
      fullText:
          'جاء رجل إلى الحسن البصري يشكو الجدب وقلة المطر، فقال له: استغفر الله. وجاء آخر يشكو الفقر فقال: استغفر الله. وجاء ثالث يشكو تأخر الولد فقال: استغفر الله. ثم ذكر قوله تعالى عن نوح عليه السلام: فقلت استغفروا ربكم إنه كان غفارا يرسل السماء عليكم مدرارا.',
      lesson:
          'المداومة على الاستغفار سبب للطهارة والفرج وسعة الرزق.',
    ),
    TodayStoryData(
      title: 'الذكر حياة القلوب',
      excerpt:
          'قال تعالى: (أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ).',
      fullText:
          'كان السلف الصالح يجدون في ذكر الله أنساً وحفظاً وطمأنينة، فإذا ضاق أمر أو عظمت حاجة لجؤوا إلى الذكر والتلاوة والاستغفار فشرح الله صدورهم.',
      lesson:
          'اجعل لسانك رطباً بذكر الله في كل حين.',
    ),
    TodayStoryData(
      title: 'الصلاة على النبي ﷺ',
      excerpt:
          'من صلى على النبي ﷺ صلاةً واحدة صلى الله عليه بها عشراً.',
      fullText:
          'سأل أبيّ بن كعب رضي الله عنه النبي ﷺ عن كثرة الصلاة عليه، فقال النبي ﷺ: إذن تُكفى همّك ويُغفر ذنبك.',
      lesson:
          'الإكثار من الصلاة والسلام على رسول الله ﷺ كفاية للهم ومغفرة للذنب.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadPrayersAndLocation();
  }

  Future<void> _syncAdhanWithMap(Map<String, TimeOfDay> times) async {
    final slots = times.entries
        .map((e) => PrayerSlot(e.key, e.value))
        .toList(growable: false);
    await AdhanNotificationController.syncAndCheckPrayers(slots: slots);
  }

  Future<void> _loadPrayersAndLocation() async {
    if (_isRefreshingPrayers) return;
    if (mounted) {
      setState(() => _isRefreshingPrayers = true);
    }

    try {
      final saved = await AzkariHubService.loadPrayerTimes();
      if (mounted) {
        setState(() => _prayerTimes = saved);
      }
      await _syncAdhanWithMap(saved);

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      AzkariHubService.setUserLocation(
        latitude: pos.latitude,
        longitude: pos.longitude,
      );

      final computed = _computePrayers(
        pos.latitude,
        pos.longitude,
      );

      await AzkariHubService.syncPrayerReminders(
        customTimes: computed,
      );
      await _syncAdhanWithMap(computed);

      if (!mounted) return;
      setState(() {
        _locationLabel =
            '(${pos.latitude.toStringAsFixed(2)}°، ${pos.longitude.toStringAsFixed(2)}°)';
        _prayerTimes = computed;
      });
    } catch (e) {
      debugPrint('تعذر تحديث مواقيت الصلاة: $e');
    } finally {
      if (mounted) {
        setState(() => _isRefreshingPrayers = false);
      }
    }
  }

  double _degToRad(double deg) => deg * math.pi / 180.0;
  double _radToDeg(double rad) => rad * 180.0 / math.pi;
  double _normalizeDeg(double deg) => ((deg % 360.0) + 360.0) % 360.0;

  TimeOfDay _hoursToTimeOfDay(double hours) {
    final norm = ((hours % 24.0) + 24.0) % 24.0;
    var h = norm.floor();
    var m = ((norm - h) * 60.0).round();

    if (m == 60) {
      m = 0;
      h = (h + 1) % 24;
    }

    return TimeOfDay(hour: h, minute: m);
  }

  double _hourAngleForAltitude(
    double latRad,
    double declRad,
    double altitudeDeg,
  ) {
    final altRad = _degToRad(altitudeDeg);
    final denom = math.cos(latRad) * math.cos(declRad);
    if (denom.abs() < 1e-9) return 0.0;
    final cosHa = ((math.sin(altRad) - math.sin(latRad) * math.sin(declRad)) /
            denom)
        .clamp(-1.0, 1.0);
    return _radToDeg(math.acos(cosHa)) / 15.0;
  }

  double _resolveTimezoneOffsetHours(DateTime date, double lng) {
    final offsetMins = date.timeZoneOffset.inMinutes;
    if (offsetMins != 0) {
      return offsetMins / 60.0;
    }
    // إذا كان الجهاز مضبوطاً على UTC، نستخدم التوقيت الفلكي الأقرب لخط الطول
    return (lng / 15.0).roundToDouble();
  }

  // حساب مواقيت الصلاة الفلكية بدقة خط العرض والطول والمنطقة الزمنية
  Map<String, TimeOfDay> _computePrayers(
    double lat,
    double lng, {
    DateTime? date,
  }) {
    final targetDate = date ?? DateTime.now();
    final doy =
        targetDate.difference(DateTime(targetDate.year, 1, 1)).inDays + 1;

    // زاوية السنة ومعادلة الزمن (Equation of Time)
    final b = _degToRad((360.0 / 365.0) * (doy - 81));
    final eqTimeMinutes = 9.87 * math.sin(2 * b) -
        7.53 * math.cos(b) -
        1.5 * math.sin(b);

    // الميل الشمسي بالراديان
    final declDeg = 23.44 * math.sin(_degToRad((360.0 / 365.0) * (doy - 81)));
    final declRad = _degToRad(declDeg);
    final latRad = _degToRad(lat);

    final tzHours = _resolveTimezoneOffsetHours(targetDate, lng);

    // الزوال الحقيقي (الظهر) بالساعات المحلية
    final dhuhr = 12.0 + tzHours - (lng / 15.0) - (eqTimeMinutes / 60.0);

    // الشروق والغروب عند ارتفاع -0.833 درجة
    final haSunrise = _hourAngleForAltitude(latRad, declRad, -0.833);
    final sunrise = dhuhr - haSunrise;
    final sunset = dhuhr + haSunrise;

    // الفجر عند زاوية -18.0 درجة
    final haFajr = _hourAngleForAltitude(latRad, declRad, -18.0);
    final fajr = dhuhr - haFajr;

    // العصر (مذهب الجمهور: ظل الشيء = مثله + ظل الزوال)
    final zenithDistRad = (latRad - declRad).abs();
    final asrAltitudeRad = math.atan(1.0 / (1.0 + math.tan(zenithDistRad)));
    final haAsr = _hourAngleForAltitude(
      latRad,
      declRad,
      _radToDeg(asrAltitudeRad),
    );
    final asr = dhuhr + haAsr;

    // المغرب بعد الغروب بـ 2 دقيقة احتياطاً، والعشاء عند زاوية -17.0 درجة
    final maghrib = sunset + (2.0 / 60.0);
    final haIsha = _hourAngleForAltitude(latRad, declRad, -17.0);
    final isha = dhuhr + haIsha;

    return {
      'الفجر': _hoursToTimeOfDay(fajr),
      'الشروق': _hoursToTimeOfDay(sunrise),
      'الظهر': _hoursToTimeOfDay(dhuhr),
      'العصر': _hoursToTimeOfDay(asr),
      'المغرب': _hoursToTimeOfDay(maghrib),
      'العشاء': _hoursToTimeOfDay(isha),
    };
  }

  (int year, int month, int day, String monthName) _toHijri(
    DateTime date,
  ) {
    final d = DateUtils.dateOnly(date);

    final a = ((14 - d.month) / 12).floor();
    final y = d.year + 4800 - a;
    final m = d.month + 12 * a - 3;

    final jd = d.day +
        ((153 * m + 2) / 5).floor() +
        365 * y +
        (y / 4).floor() -
        (y / 100).floor() +
        (y / 400).floor() -
        32045;

    final l = jd - 1948440 + 10632;
    final n = ((l - 1) / 10631).floor();
    final remL = l - 10631 * n + 354;

    final j = (((10985 - remL) / 5316).floor()) *
            (((50 * remL) / 17719).floor()) +
        ((remL / 5670).floor()) *
            (((43 * remL) / 15238).floor());

    final nextL = remL -
        (((30 - j) / 15).floor()) *
            (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) *
            (((15238 * j) / 43).floor()) +
        29;

    final hMonth = ((24 * nextL) / 709).floor();
    final hDay = nextL - ((709 * hMonth) / 24).floor();
    final hYear = 30 * n + j - 30;

    const months = [
      'محرم',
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

    final mName =
        (hMonth >= 1 && hMonth <= 12) ? months[hMonth - 1] : '';

    return (hYear, hMonth, hDay, mName);
  }

  TodayHijriEvent _eventForHijriDay(
    int month,
    int day,
    String monthName,
  ) {
    for (final ev in _hijriEvents) {
      if (ev.hijriMonth == month && ev.hijriDay == day) {
        return ev;
      }
    }

    for (final ev in _hijriEvents) {
      if (ev.hijriMonth == month) {
        return TodayHijriEvent(
          hijriMonth: month,
          hijriDay: day,
          title: '$day $monthName • ${ev.title}',
          summary: ev.summary,
        );
      }
    }

    return TodayHijriEvent(
      hijriMonth: month,
      hijriDay: day,
      title: 'ذكرى اليوم الهجري ($day $monthName)',
      summary:
          'كان المسلمون يعمّرون أيام الشهور الهجرية بالذكر وتلاوة القرآن وطلب العلم وصلة الرحم.',
    );
  }

  String _formatTime(TimeOfDay tod) {
    final period = tod.hour >= 12 ? 'م' : 'ص';
    var h12 = tod.hour % 12;
    if (h12 == 0) h12 = 12;

    return '${h12.toString().padLeft(2, '0')}:'
        '${tod.minute.toString().padLeft(2, '0')} $period';
  }

  int _statValue(List<String> keys, {int fallback = 0}) {
    for (final k in keys) {
      final val = widget.stats[k];
      if (val != null && val > 0) return val;
    }
    for (final k in keys) {
      final val = widget.stats[k];
      if (val != null) return val;
    }
    return fallback;
  }

  void _openStatsSheet(Color primary, Color gold, Color cardColor, Color textColor, Color subColor) {
    final dhikrCount = _statValue(['adhkar', 'dhikr', 'totalAdhkar', 'total']);
    final tasbihCount = _statValue(['tasbih', 'subhanallah']);
    final istighfarCount = _statValue(['istighfar', 'astaghfirullah']);
    final storiesCount = _statValue(['stories', 'storyRead']);
    final wirdCount = _statValue(['wird', 'wirdCount']);
    final totalAll = dhikrCount + tasbihCount + istighfarCount + wirdCount;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.insights_rounded, color: primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'إحصائيات الذكر والتسبيح',
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                            fontSize: 17 * widget.appFontScale * widget.largeTextScale,
                            color: textColor,
                          ),
                        ),
                        Text(
                          'مجموع التفاعل اليومي: $totalAll',
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontSize: 12.5 * widget.appFontScale,
                            color: subColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildStatRowTile(
                icon: Icons.auto_awesome_rounded,
                color: primary,
                label: 'عدد الأذكار',
                value: dhikrCount,
                textColor: textColor,
              ),
              _buildStatRowTile(
                icon: Icons.fingerprint_rounded,
                color: gold,
                label: 'التسبيح',
                value: tasbihCount,
                textColor: textColor,
              ),
              _buildStatRowTile(
                icon: Icons.spa_rounded,
                color: const Color(0xFF0D9488),
                label: 'الاستغفار',
                value: istighfarCount,
                textColor: textColor,
              ),
              _buildStatRowTile(
                icon: Icons.menu_book_rounded,
                color: const Color(0xFF6366F1),
                label: 'الورد والقصص المقروءة',
                value: wirdCount + storiesCount,
                textColor: textColor,
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  widget.onOpenTasbih();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.fingerprint_rounded),
                label: Text(
                  'الانتقال إلى المسبحة الذكية',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatRowTile({
    required IconData icon,
    required Color color,
    required String label,
    required int value,
    required Color textColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: widget.fontFamily,
                fontWeight: FontWeight.w700,
                fontSize: 13.5 * widget.appFontScale,
                color: textColor,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$value',
              style: TextStyle(
                fontFamily: widget.fontFamily,
                fontWeight: FontWeight.bold,
                fontSize: 14 * widget.appFontScale,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openStorySheet(
    TodayStoryData story,
    Color primary,
    Color cardColor,
  ) async {
    await widget.onStoryRead();
    if (!mounted) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  story.title,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 18 * widget.appFontScale * widget.largeTextScale,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  story.fullText,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontSize: 14.5 * widget.appFontScale,
                    height: 1.8,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'الفائدة: ${story.lesson}',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5 * widget.appFontScale,
                      color: primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final isMorning = now.hour >= 3 && now.hour < 15;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primary = Theme.of(context).colorScheme.primary;
    final gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final hijri = _toHijri(now);
    final hijriFormatted = '${hijri.$3} ${hijri.$4} ${hijri.$1} هـ';
    final hijriEvent = _eventForHijriDay(hijri.$2, hijri.$3, hijri.$4);

    final dayIndex = DateUtils.dateOnly(now).millisecondsSinceEpoch ~/
        const Duration(days: 1).inMilliseconds;
    final todayStory = _stories[dayIndex % _stories.length];

    final dhikrCount = _statValue(['adhkar', 'dhikr', 'totalAdhkar', 'total']);
    final tasbihCount = _statValue(['tasbih', 'subhanallah']);
    final istighfarCount = _statValue(['istighfar', 'astaghfirullah']);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isMorning
                  ? [primary, gold.withOpacity(0.85)]
                  : [
                      const Color(0xFF134E4A),
                      const Color(0xFF1E293B),
                    ],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(22),
            border: widget.showOrnamentation
                ? Border.all(
                    color: Colors.white.withOpacity(0.32),
                    width: 1.4,
                  )
                : null,
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isMorning
                      ? Icons.wb_sunny_rounded
                      : Icons.nights_stay_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أذكاري',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize: 12.5 *
                            widget.appFontScale *
                            widget.smallTextScale,
                        fontWeight: FontWeight.bold,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                    Text(
                      isMorning
                          ? 'صباح الخير والبركة'
                          : 'مساء النور والسكينة',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize: 19.5 *
                            widget.appFontScale *
                            widget.largeTextScale,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // نافذة إحصائيات الذكر والتسبيح والاستغفار
        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.insights_rounded, color: primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'إحصائيات الذكر والتسبيح',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5 *
                              widget.appFontScale *
                              widget.largeTextScale,
                          color: textColor,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _openStatsSheet(
                        primary,
                        gold,
                        cardColor,
                        textColor,
                        subColor,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: Text(
                        'تفاصيل',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5 * widget.appFontScale,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildMiniStatCard(
                        label: 'الذكر',
                        count: dhikrCount,
                        color: primary,
                        icon: Icons.auto_awesome_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMiniStatCard(
                        label: 'تسبيح',
                        count: tasbihCount,
                        color: gold,
                        icon: Icons.fingerprint_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMiniStatCard(
                        label: 'استغفار',
                        count: istighfarCount,
                        color: const Color(0xFF0D9488),
                        icon: Icons.spa_rounded,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      color: gold,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تاريخ اليوم الهجري: $hijriFormatted',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5 *
                              widget.appFontScale *
                              widget.largeTextScale,
                          color: textColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18),
                Text(
                  'في مثل هذا التاريخ الهجري (${hijri.$3} ${hijri.$4}):',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 13 * widget.appFontScale,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hijriEvent.title,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * widget.appFontScale,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hijriEvent.summary,
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontSize: 13 * widget.appFontScale,
                    height: 1.65,
                    color: subColor,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.access_time_filled_rounded,
                      color: primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'أوقات الصلوات • $_locationLabel',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5 *
                              widget.appFontScale *
                              widget.largeTextScale,
                          color: textColor,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'تحديث المواقيت',
                      icon: _isRefreshingPrayers
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: primary,
                              ),
                            )
                          : Icon(
                              Icons.refresh_rounded,
                              color: primary,
                            ),
                      onPressed: _isRefreshingPrayers ? null : _loadPrayersAndLocation,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _prayerTimes.entries.map((entry) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: primary.withOpacity(0.22),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            entry.key,
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5 * widget.appFontScale,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatTime(entry.value),
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontSize: 12.5 * widget.appFontScale,
                              color: textColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.menu_book_rounded,
                      color: primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'أقسام الأذكار',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontWeight: FontWeight.bold,
                        fontSize: 15 * widget.appFontScale * widget.largeTextScale,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(
                    _adhkarSections.length,
                    (i) {
                      return ActionChip(
                        label: Text(
                          _adhkarSections[i],
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5 * widget.appFontScale,
                          ),
                        ),
                        onPressed: () => widget.onOpenAdhkarSection(i),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_stories_rounded,
                      color: gold,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'قصة اليوم: ${todayStory.title}',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize:
                              15.5 * widget.appFontScale * widget.largeTextScale,
                          color: gold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  todayStory.excerpt,
                  style: GoogleFonts.amiri(
                    fontSize: 19 * widget.appFontScale,
                    height: 1.7,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'فائدة: ${todayStory.lesson}',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontSize: 13 * widget.appFontScale,
                    color: subColor,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _openStorySheet(
                      todayStory,
                      primary,
                      cardColor,
                    ),
                    icon: const Icon(Icons.menu_book_rounded),
                    label: const Text('قراءة القصة كاملة'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStatCard({
    required String label,
    required int count,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.24)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            '$count',
            style: TextStyle(
              fontFamily: widget.fontFamily,
              fontWeight: FontWeight.bold,
              fontSize: 15 * widget.appFontScale,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontFamily: widget.fontFamily,
              fontWeight: FontWeight.w600,
              fontSize: 11.5 * widget.appFontScale,
              color: color.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }
}
