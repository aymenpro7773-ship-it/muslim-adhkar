import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const AndroidNotificationChannel _periodChannel =
      AndroidNotificationChannel(
    'azkari_period_channel_v1',
    'أذكار الصباح والمساء',
    description: 'تنبيهات أذكار الصباح وأذكار المساء اليومية',
    importance: Importance.high,
    playSound: true,
  );

  static const AndroidNotificationChannel _periodicDhikrChannel =
      AndroidNotificationChannel(
    'azkari_periodic_channel_v1',
    'الأذكار الدورية',
    description: 'تذكير دوري بالأذكار والتسبيح والاستغفار',
    importance: Importance.high,
    playSound: true,
  );

  static const AndroidNotificationChannel _launcherChannel =
      AndroidNotificationChannel(
    'azkari_launcher_channel_v1',
    'تشغيل أذكاري والصوت',
    description: 'إشعار سريع لفتح تطبيق أذكاري وتشغيل الأذكار والرقية',
    importance: Importance.low,
    playSound: false,
  );

  static const int _morningId = 101;
  static const int _eveningId = 102;
  static const int _persistentLauncherId = 200;
  static const int _periodicBaseId = 300;

  static const List<String> _periodicAdhkar = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ',
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'الْحَمْدُ لِلَّهِ حَمْدًا كَثِيرًا طَيِّبًا مُبَارَكًا فِيهِ',
  ];

  static Future<void> init() async {
    if (_initialized) return;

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

    await _plugin.initialize(initSettings);

    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();
      await androidPlugin.createNotificationChannel(_periodChannel);
      await androidPlugin.createNotificationChannel(_periodicDhikrChannel);
      await androidPlugin.createNotificationChannel(_launcherChannel);
    }

    _initialized = true;
    await rescheduleAll();
  }

  static Future<void> showImmediateTestNotification({
    String title = 'أذكار الصباح',
    String body = 'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ',
  }) async {
    if (!_initialized) {
      await init();
    }
    const AndroidNotificationDetails details = AndroidNotificationDetails(
      'azkari_period_channel_v1',
      'أذكار الصباح والمساء',
      channelDescription: 'تنبيهات أذكار الصباح وأذكار المساء اليومية',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(''),
    );
    await _plugin.show(
      999,
      title,
      body,
      const NotificationDetails(android: details),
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
      'azkari_launcher_channel_v1',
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
    final bool periodicEnabled = prefs.getBool('periodicNotifications') ?? true;
    final bool backgroundEnabled = prefs.getBool('backgroundWorkEnabled') ?? true;
    final int morningHour = prefs.getInt('morningHour') ?? 8;
    final int morningMinute = prefs.getInt('morningMinute') ?? 0;
    final int eveningHour = prefs.getInt('eveningHour') ?? 17;
    final int eveningMinute = prefs.getInt('eveningMinute') ?? 0;
    final int intervalMinutes =
        (prefs.getInt('intervalMinutes') ?? 10).clamp(1, 240);

    await _plugin.cancel(_morningId);
    await _plugin.cancel(_eveningId);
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

    if (morningEnabled) {
      final tz.TZDateTime morningDate =
          _nextInstanceOfTime(morningHour, morningMinute);
      const AndroidNotificationDetails morningDetails =
          AndroidNotificationDetails(
        'azkari_period_channel_v1',
        'أذكار الصباح والمساء',
        channelDescription: 'تنبيهات أذكار الصباح وأذكار المساء اليومية',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(
          'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.',
        ),
      );
      try {
        await _plugin.zonedSchedule(
          _morningId,
          'أذكار الصباح',
          'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ — حان وقت أذكار الصباح',
          morningDate,
          const NotificationDetails(android: morningDetails),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {}
    }

    if (eveningEnabled) {
      final tz.TZDateTime eveningDate =
          _nextInstanceOfTime(eveningHour, eveningMinute);
      const AndroidNotificationDetails eveningDetails =
          AndroidNotificationDetails(
        'azkari_period_channel_v1',
        'أذكار الصباح والمساء',
        channelDescription: 'تنبيهات أذكار الصباح وأذكار المساء اليومية',
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(
          'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.',
        ),
      );
      try {
        await _plugin.zonedSchedule(
          _eveningId,
          'أذكار المساء',
          'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ — حان وقت أذكار المساء',
          eveningDate,
          const NotificationDetails(android: eveningDetails),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (_) {}
    }

    if (periodicEnabled) {
      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      const AndroidNotificationDetails periodicDetails =
          AndroidNotificationDetails(
        'azkari_periodic_channel_v1',
        'الأذكار الدورية',
        channelDescription: 'تذكير دوري بالأذكار والتسبيح والاستغفار',
        importance: Importance.high,
        priority: Priority.high,
      );
      for (int i = 1; i <= 12; i++) {
        final tz.TZDateTime triggerTime =
            now.add(Duration(minutes: intervalMinutes * i));
        final String dhikrText =
            _periodicAdhkar[(i - 1) % _periodicAdhkar.length];
        try {
          await _plugin.zonedSchedule(
            _periodicBaseId + i,
            'ذكر كل $intervalMinutes دقائق',
            dhikrText,
            triggerTime,
            const NotificationDetails(android: periodicDetails),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (_) {}
      }
    }
  }
}
