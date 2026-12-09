import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HijriDateInfo {
  final int year;
  final int month;
  final int day;
  final String monthName;
  final int dayOffset;

  const HijriDateInfo({
    required this.year,
    required this.month,
    required this.day,
    required this.monthName,
    required this.dayOffset,
  });

  String get fullArabic => '$day $monthName $year هـ';

  String get shortNumeric =>
      '$year/${month.toString().padLeft(2, '0')}/${day.toString().padLeft(2, '0')} هـ';
}

class HijriDateHelper {
  HijriDateHelper._();

  static const String _offsetPrefKey = 'azkari_hijri_day_offset_v1';

  static Future<int> loadSavedOffset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_offsetPrefKey);
      return (saved ?? 0).clamp(-2, 2);
    } catch (_) {
      return 0;
    }
  }

  static Future<int> saveOffset(int offset) async {
    final clamped = offset.clamp(-2, 2);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_offsetPrefKey, clamped);
    } catch (_) {}
    return clamped;
  }

  static HijriDateInfo computeForDate({
    DateTime? gregorianDate,
    int dayOffset = 0,
  }) {
    final clampedOffset = dayOffset.clamp(-2, 2);
    final target = (gregorianDate ?? DateTime.now()).add(
      Duration(days: clampedOffset),
    );

    HijriCalendar.setLocal('ar');
    final h = HijriCalendar.fromDate(target);

    return HijriDateInfo(
      year: h.hYear,
      month: h.hMonth,
      day: h.hDay,
      monthName: h.longMonthName,
      dayOffset: clampedOffset,
    );
  }
}
