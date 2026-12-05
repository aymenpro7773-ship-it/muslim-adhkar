import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../services/azkari_hub_service.dart';
import '../data/adhkar/wird_items.dart';
import '../data/adhkar/adhkar_my_notifications.dart';
import '../data/stories_data.dart';

class AzkariCompleteTabScreen extends StatefulWidget {
  final int initialTabIndex;
  const AzkariCompleteTabScreen({super.key, this.initialTabIndex = 0});

  @override
  State<AzkariCompleteTabScreen> createState() => _AzkariCompleteTabScreenState();
}

class _AzkariCompleteTabScreenState extends State<AzkariCompleteTabScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  AzkariSettingsConfig _config = const AzkariSettingsConfig();
  WirdCountdownState? _wirdState;
  CompassMotionState _compassState =
      AzkariHubService.updateCompassWithPhoneMotion(headingDegrees: 0);
  int _tasbihCount = 0;
  String _tasbihPhrase = 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';
  Map<String, int> _totals = const {
    'adhkarCompleted': 0,
    'tasbihCount': 0,
    'wirdCompleted': 0,
    'storiesRead': 0,
    'activeDays': 1,
  };
  List<DailyActivityRecord> _history = const [];
  final Map<String, TimeOfDay> _prayers =
      Map<String, TimeOfDay>.from(AzkariHubService.defaultPrayerTimesForToday());

  StreamSubscription<AzkariSettingsConfig>? _cfgSub;
  StreamSubscription<WirdCountdownState>? _wirdSub;
  StreamSubscription<CompassMotionState>? _compassSub;
  StreamSubscription<List<DailyActivityRecord>>? _historySub;

  static const List<String> _availableFonts = [
    'Cairo',
    'Amiri',
    'Tajawal',
    'Almarai',
  ];

  static const List<String> audioEnabledCategories = [
    'أذكار الصباح',
    'أذكار المساء',
    'أذكار بعد الصلاة',
    'أدعية مأثورة',
    'الرقية الشرعية',
    'الجمعة',
    'الاستخارة',
    'دعاء السفر',
  ];

  static const List<String> textOnlyCategories = [
    'الأوراد',
    'تنبيهات الأذكار',
    'القصص والعبر',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 4),
    );
    _loadAll();

    _cfgSub = NotificationService.settingsStream.listen((cfg) {
      if (mounted) setState(() => _config = cfg);
    });
    _wirdSub = NotificationService.wirdStateStream.listen((st) {
      if (mounted) setState(() => _wirdState = st);
    });
    _compassSub = AzkariHubService.compassStream.listen((st) {
      if (mounted) setState(() => _compassState = st);
    });
    _historySub = AzkariHubService.historyStream.listen((list) {
      if (mounted) {
        setState(() => _history = list);
        _refreshTotals();
      }
    });
  }

  Future<void> _loadAll() async {
    final cfg = await NotificationService.getSettingsConfig();
    final wird = await NotificationService.ensureWirdCountdownInitialized();
    final tCount = await AzkariHubService.getTasbihCount();
    final tPhrase = await AzkariHubService.getTasbihPhrase();
    final hist = await AzkariHubService.loadHistory();
    final tot = await AzkariHubService.getTotalStats();
    if (!mounted) return;
    setState(() {
      _config = cfg;
      _wirdState = wird;
      _tasbihCount = tCount;
      _tasbihPhrase = tPhrase;
      _history = hist;
      _totals = tot;
    });
  }

  Future<void> _refreshTotals() async {
    final tot = await AzkariHubService.getTotalStats();
    if (mounted) setState(() => _totals = tot);
  }

  Future<void> _updateConfig(AzkariSettingsConfig next) async {
    setState(() => _config = next);
    await NotificationService.saveSettingsConfig(next);
  }

  @override
  void dispose() {
    _cfgSub?.cancel();
    _wirdSub?.cancel();
    _compassSub?.cancel();
    _historySub?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = NotificationPalette.fromPreset(_config.stylePreset);
    final double scale = _config.appFontScale;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: palette.surfaceStart,
        appBar: AppBar(
          backgroundColor: palette.primaryColor,
          foregroundColor: Colors.white,
          title: Text(
            'أذكاري — التحكم والشكل والبوصلة',
            style: TextStyle(
              fontFamily: _config.fontFamily,
              fontSize: 16 * scale,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: palette.secondaryColor,
            tabs: const [
              Tab(text: 'الشكل والإشعارات'),
              Tab(text: 'البوصلة والصلاة'),
              Tab(text: 'المسبحة والورد'),
              Tab(text: 'الإحصائيات والتاريخ'),
              Tab(text: 'الخط والإعدادات'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildStyleAndNotificationsTab(palette, scale),
            _buildCompassAndPrayerTab(palette, scale),
            _buildTasbihAndWirdTab(palette, scale),
            _buildStatsAndHistoryTab(palette, scale),
            _buildFontsAndSettingsTab(palette, scale),
          ],
        ),
      ),
    );
  }

  Widget _buildStyleAndNotificationsTab(
      NotificationPalette palette, double scale) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اختيار قالب الإشعار والواجهة (بدون نمط أسود)',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentedButton<NotificationStylePreset>(
                  segments: const [
                    ButtonSegment(
                      value: NotificationStylePreset.feminineFloral,
                      label: Text('قالب بناتي'),
                      icon: Icon(Icons.spa_rounded),
                    ),
                    ButtonSegment(
                      value: NotificationStylePreset.masculineRoyal,
                      label: Text('قالب رجالي'),
                      icon: Icon(Icons.shield_moon_rounded),
                    ),
                  ],
                  selected: {_config.stylePreset},
                  onSelectionChanged: (s) {
                    _updateConfig(_config.copyWith(stylePreset: s.first));
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  '${palette.ornamentGlyph}  ${palette.styleLabel}',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontSize: 12.5 * scale,
                    color: palette.mutedTextColor,
                  ),
                ),
                SwitchListTile(
                  title: const Text('إظهار الزخارف في الإشعار والبطاقة'),
                  value: _config.showOrnaments,
                  onChanged: (v) =>
                      _updateConfig(_config.copyWith(showOrnaments: v)),
                ),
                SwitchListTile(
                  title: const Text('ظهور البطاقة فوق التطبيقات'),
                  value: _config.showAboveApps,
                  onChanged: (v) =>
                      _updateConfig(_config.copyWith(showAboveApps: v)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مكان ظهور الإشعار وحجمه',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<OverlayAnchorPosition>(
                  value: _config.anchorPosition,
                  decoration: const InputDecoration(labelText: 'الموضع الرأسي'),
                  items: const [
                    DropdownMenuItem(
                        value: OverlayAnchorPosition.top,
                        child: Text('أعلى الشاشة')),
                    DropdownMenuItem(
                        value: OverlayAnchorPosition.center,
                        child: Text('وسط الشاشة')),
                    DropdownMenuItem(
                        value: OverlayAnchorPosition.bottom,
                        child: Text('أسفل الشاشة')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(_config.copyWith(anchorPosition: v));
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<OverlaySideAlignment>(
                  value: _config.sideAlignment,
                  decoration:
                      const InputDecoration(labelText: 'المحاذاة الجانبية'),
                  items: const [
                    DropdownMenuItem(
                        value: OverlaySideAlignment.right, child: Text('يمين')),
                    DropdownMenuItem(
                        value: OverlaySideAlignment.center,
                        child: Text('منتصف')),
                    DropdownMenuItem(
                        value: OverlaySideAlignment.left, child: Text('يسار')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(_config.copyWith(sideAlignment: v));
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<OverlayCardSize>(
                  value: _config.cardSize,
                  decoration: const InputDecoration(labelText: 'حجم البطاقة'),
                  items: const [
                    DropdownMenuItem(
                        value: OverlayCardSize.compact, child: Text('مدمج')),
                    DropdownMenuItem(
                        value: OverlayCardSize.standard, child: Text('قياسي')),
                    DropdownMenuItem(
                        value: OverlayCardSize.large, child: Text('كبير')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(_config.copyWith(cardSize: v));
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اختبار أنواع الإشعارات',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () =>
                          NotificationService.showMorningAdhkarAlertNow(),
                      icon: const Icon(Icons.wb_sunny_rounded),
                      label: const Text('إشعار الصباح'),
                    ),
                    FilledButton.icon(
                      onPressed: () =>
                          NotificationService.showEveningAdhkarAlertNow(),
                      icon: const Icon(Icons.nights_stay_rounded),
                      label: const Text('إشعار المساء'),
                    ),
                    FilledButton.icon(
                      onPressed: () => NotificationService.showWirdAlertNow(),
                      icon: const Icon(Icons.timer_rounded),
                      label: const Text('إشعار الورد (تنازلي + لاحقاً)'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          NotificationService.showDismissibleRegularNotification(
                        title: 'أذكاري',
                        body: myNotificationAdhkarList.first.text,
                        routeTarget: '/my_adhkar',
                      ),
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: const Text('إشعار عادي (يختفي عند النقر)'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompassAndPrayerTab(NotificationPalette palette, double scale) {
    final double angleRad = _compassState.needleAngleDeg * math.pi / 180.0;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Text(
                  'بوصلة القبلة التفاعلية مع حركة الهاتف (لأي جهاز)',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: 170,
                  height: 170,
                  child: Transform.rotate(
                    angle: angleRad,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: palette.primaryColor,
                          width: 3,
                        ),
                      ),
                      child: Icon(
                        Icons.navigation_rounded,
                        size: 72,
                        color: palette.secondaryColor,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'اتجاه القبلة: ${_compassState.qiblaBearingDeg.toStringAsFixed(1)}° | زاوية المؤشر: ${_compassState.needleAngleDeg.toStringAsFixed(1)}°',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontSize: 13 * scale,
                  ),
                ),
                Text(
                  _compassState.statusMessage,
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontSize: 12 * scale,
                    color: palette.mutedTextColor,
                  ),
                ),
                const SizedBox(height: 10),
                Slider(
                  min: 0,
                  max: 360,
                  value: _compassState.rawHeadingDeg.clamp(0, 360),
                  onChanged: (deg) {
                    AzkariHubService.updateCompassWithPhoneMotion(
                      headingDegrees: deg,
                      accelX: 0.35,
                      accelY: 0.25,
                      accelZ: 9.85,
                    );
                  },
                ),
                FilledButton.icon(
                  onPressed: () {
                    AzkariHubService.updateCompassWithPhoneMotion(
                      headingDegrees: (_compassState.rawHeadingDeg + 30) % 360,
                      accelX: 0.6,
                      accelY: 0.4,
                      accelZ: 10.1,
                    );
                  },
                  icon: const Icon(Icons.screen_rotation_rounded),
                  label: const Text('محاكاة حركة الهاتف وتحديث الاتجاه'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تذكير أوقات الصلوات الخمس',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                SwitchListTile(
                  title: const Text('تفعيل تذكير أوقات الصلوات'),
                  value: _config.prayerTimesReminderEnabled,
                  onChanged: (v) async {
                    await _updateConfig(
                        _config.copyWith(prayerTimesReminderEnabled: v));
                    await AzkariHubService.syncPrayerReminders(
                        customTimes: _prayers);
                  },
                ),
                ..._prayers.entries.map((e) {
                  final timeStr =
                      '${e.value.hour.toString().padLeft(2, '0')}:${e.value.minute.toString().padLeft(2, '0')}';
                  return ListTile(
                    leading: const Icon(Icons.access_time_rounded),
                    title: Text('صلاة ${e.key}'),
                    trailing: Text(
                      timeStr,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: e.value,
                      );
                      if (picked != null) {
                        setState(() => _prayers[e.key] = picked);
                        await AzkariHubService.syncPrayerReminders(
                            customTimes: _prayers);
                      }
                    },
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTasbihAndWirdTab(NotificationPalette palette, double scale) {
    final rem = _wirdState?.remainingCount ?? 0;
    final target = _wirdState?.targetCount ?? 33;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Text(
                  'الورد اليومي (عد تنازلي مع كل نقرة — نص فقط)',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _wirdState?.text ?? initialWirdItems.first.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontSize: 15 * scale,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'المتبقي تنازلياً: $rem من $target',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 16 * scale,
                    color: palette.secondaryColor,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () async {
                        final next =
                            await NotificationService.decrementWirdOnTap();
                        if (mounted) setState(() => _wirdState = next);
                      },
                      icon: const Icon(Icons.exposure_minus_1_rounded),
                      label: const Text('تسبيحة (-1)'),
                    ),
                    OutlinedButton(
                      onPressed: () =>
                          NotificationService.snoozeWirdReminder(minutes: 15),
                      child: const Text('لاحقاً (15 د)'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final reset =
                            await NotificationService.resetWirdCountdown();
                        if (mounted) setState(() => _wirdState = reset);
                      },
                      child: const Text('إعادة ضبط'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Text(
                  'المسبحة الإلكترونية',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _tasbihPhrase,
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontSize: 15 * scale,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$_tasbihCount',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontSize: 28 * scale,
                    fontWeight: FontWeight.bold,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () async {
                        final c = await AzkariHubService.incrementTasbih(
                            phrase: _tasbihPhrase);
                        if (mounted) setState(() => _tasbihCount = c);
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('سبّح (+1)'),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () async {
                        await AzkariHubService.resetTasbih();
                        if (mounted) setState(() => _tasbihCount = 0);
                      },
                      child: const Text('تصفير'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsAndHistoryTab(NotificationPalette palette, double scale) {
    final todayStory = StoriesListenerHub.storyOfToday();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الإحصائيات العامة',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text('إجمالي التسبيحات: ${_totals['tasbihCount'] ?? 0}'),
                Text('إجمالي القصص المقروءة: ${_totals['storiesRead'] ?? 0}'),
                Text('عدد الأيام النشطة: ${_totals['activeDays'] ?? 1}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'قصة اليوم (${todayStory.title}) — نص فقط',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 6),
                Text(todayStory.summary),
                const SizedBox(height: 6),
                Text(
                  'العبرة: ${todayStory.lesson}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: palette.secondaryColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'سجل التاريخ اليومي',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                ..._history.map<Widget>((dynamic item) {
                  final DailyActivityRecord rec = item is DailyActivityRecord
                      ? item
                      : (item is Map
                          ? DailyActivityRecord(
                              dateKey: (item['dateKey'] ?? '').toString(),
                              tasbihCount:
                                  (item['tasbihCount'] as num?)?.toInt() ?? 0,
                              storiesRead:
                                  (item['storiesRead'] as num?)?.toInt() ?? 0,
                            )
                          : const DailyActivityRecord(dateKey: ''));
                  return ListTile(
                    title: Text('التاريخ: ${rec.dateKey}'),
                    subtitle: Text(
                        'تسبيح: ${rec.tasbihCount} • قصص: ${rec.storiesRead}'),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFontsAndSettingsTab(NotificationPalette palette, double scale) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اختيار الخط وحجم الخط للتطبيق',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _availableFonts.contains(_config.fontFamily)
                      ? _config.fontFamily
                      : 'Cairo',
                  decoration: const InputDecoration(labelText: 'نوع الخط'),
                  items: _availableFonts
                      .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(_config.copyWith(fontFamily: v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'حجم الخط للتطبيق: ${_config.appFontScale.toStringAsFixed(2)}x',
                  style: TextStyle(fontFamily: _config.fontFamily),
                ),
                Slider(
                  min: 0.85,
                  max: 1.45,
                  divisions: 12,
                  value: _config.appFontScale.clamp(0.85, 1.45),
                  onChanged: (v) {
                    _updateConfig(_config.copyWith(appFontScale: v));
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  'مثال معاينة النص بالحجم والخط المختار: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontSize: 15 * scale,
                    color: palette.textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ضبط المسموع (للأقسام الصوتية فقط)',
                  style: TextStyle(
                    fontFamily: _config.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5 * scale,
                    color: palette.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                ...audioEnabledCategories.map(
                  (cat) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.volume_up_rounded),
                    title: Text(cat),
                    trailing: const Text('مسموع + نص'),
                  ),
                ),
                const Divider(),
                ...textOnlyCategories.map(
                  (cat) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.article_outlined),
                    title: Text(cat),
                    trailing: const Text('نص فقط'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
