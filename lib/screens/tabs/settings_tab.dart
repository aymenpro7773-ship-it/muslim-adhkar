import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/adhan_service.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';

class AppSettingsState {
  final String themeMode; // 'light' | 'dark' | 'system'
  final String fontFamily; // 'Cairo' | 'Amiri' | 'Tajawal'
  final double appFontScale; // الحجم لكل التطبيق
  final double largeTextScale; // حجم الخط الكبير
  final double smallTextScale; // حجم الخط الصغير
  final bool showOrnamentation; // إظهار الزخارف / بدونها

  final TimeOfDay morningAdhkarTime; // زمن ظهور أذكار الصباح
  final TimeOfDay eveningAdhkarTime; // زمن ظهور أذكار المساء
  final TimeOfDay wirdTime; // وقت الورد
  final int repeatIntervalMinutes; // زمن التكرار (من 5 د ومضاعفاتها)

  final bool notifSoundEnabled; // تفعيل الصوت للإشعار
  final bool notifVibrationEnabled; // تفعيل الاهتزاز للإشعار
  final bool adhanNotificationEnabled; // تفعيل الإشعار للأذان وكل ما يتعلق به

  const AppSettingsState({
    this.themeMode = 'dark',
    this.fontFamily = 'Amiri',
    this.appFontScale = 1.0,
    this.largeTextScale = 1.12,
    this.smallTextScale = 0.92,
    this.showOrnamentation = true,
    this.morningAdhkarTime = const TimeOfDay(hour: 6, minute: 0),
    this.eveningAdhkarTime = const TimeOfDay(hour: 16, minute: 30),
    this.wirdTime = const TimeOfDay(hour: 9, minute: 0),
    this.repeatIntervalMinutes = 15,
    this.notifSoundEnabled = true,
    this.notifVibrationEnabled = true,
    this.adhanNotificationEnabled = true,
  });

  AppSettingsState copyWith({
    String? themeMode,
    String? fontFamily,
    double? appFontScale,
    double? largeTextScale,
    double? smallTextScale,
    bool? showOrnamentation,
    TimeOfDay? morningAdhkarTime,
    TimeOfDay? eveningAdhkarTime,
    TimeOfDay? wirdTime,
    int? repeatIntervalMinutes,
    bool? notifSoundEnabled,
    bool? notifVibrationEnabled,
    bool? adhanNotificationEnabled,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      fontFamily: fontFamily ?? this.fontFamily,
      appFontScale: appFontScale ?? this.appFontScale,
      largeTextScale: largeTextScale ?? this.largeTextScale,
      smallTextScale: smallTextScale ?? this.smallTextScale,
      showOrnamentation: showOrnamentation ?? this.showOrnamentation,
      morningAdhkarTime: morningAdhkarTime ?? this.morningAdhkarTime,
      eveningAdhkarTime: eveningAdhkarTime ?? this.eveningAdhkarTime,
      wirdTime: wirdTime ?? this.wirdTime,
      repeatIntervalMinutes: repeatIntervalMinutes ?? this.repeatIntervalMinutes,
      notifSoundEnabled: notifSoundEnabled ?? this.notifSoundEnabled,
      notifVibrationEnabled: notifVibrationEnabled ?? this.notifVibrationEnabled,
      adhanNotificationEnabled:
          adhanNotificationEnabled ?? this.adhanNotificationEnabled,
    );
  }
}

class SettingsTab extends StatefulWidget {
  final AppSettingsState state;
  final ValueChanged<AppSettingsState> onStateChanged;
  final VoidCallback onOpenDetailedSettings;

  const SettingsTab({
    super.key,
    required this.state,
    required this.onStateChanged,
    required this.onOpenDetailedSettings,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  static const String _prefsKey = 'azkari_settings_tab_state_v1';
  static const MethodChannel _platformChannel =
      MethodChannel('muslim_adhkar/overlay_channel');

  static const List<int> _multiplesOfFive = [
    5,
    10,
    15,
    20,
    25,
    30,
    35,
    40,
    45,
    50,
    55,
    60,
    90,
    120,
  ];

  static const List<String> _fonts = [
    'Amiri',
    'Cairo',
    'Tajawal',
  ];

  @override
  void initState() {
    super.initState();
    _loadPersisted();
  }

  Future<void> _syncToNotificationService(AppSettingsState st) async {
    try {
      final current = await NotificationService.getSettingsConfig();
      final updated = current.copyWith(
        fontFamily: st.fontFamily,
        appFontScale: st.appFontScale.clamp(0.85, 1.45),
        // حجم الإشعار مستقل ولا يتغير مع مؤشر حجم الخط
        cardScaleFactor: current.cardScaleFactor.clamp(0.8, 1.25),
        showOrnaments: st.showOrnamentation,
        soundEnabled: st.notifSoundEnabled,
        vibrationEnabled: st.notifVibrationEnabled,
        morningHour: st.morningAdhkarTime.hour,
        morningMinute: st.morningAdhkarTime.minute,
        eveningHour: st.eveningAdhkarTime.hour,
        eveningMinute: st.eveningAdhkarTime.minute,
        wirdHour: st.wirdTime.hour,
        wirdMinute: st.wirdTime.minute,
        intervalMinutes: st.repeatIntervalMinutes.clamp(1, 240),
        prayerTimesReminderEnabled: st.adhanNotificationEnabled,
      );
      await NotificationService.saveSettingsConfig(updated);
    } catch (_) {}
  }

  Future<void> _loadPersisted() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return;

      final loaded = widget.state.copyWith(
        themeMode: (map['themeMode'] as String?) ?? widget.state.themeMode,
        fontFamily: (map['fontFamily'] as String?) ?? widget.state.fontFamily,
        appFontScale: ((map['appFontScale'] as num?) ?? widget.state.appFontScale)
            .toDouble(),
        largeTextScale:
            ((map['largeTextScale'] as num?) ?? widget.state.largeTextScale)
                .toDouble(),
        smallTextScale:
            ((map['smallTextScale'] as num?) ?? widget.state.smallTextScale)
                .toDouble(),
        showOrnamentation: (map['showOrnamentation'] as bool?) ??
            widget.state.showOrnamentation,
        morningAdhkarTime: TimeOfDay(
          hour: (map['morningHour'] as int?) ??
              widget.state.morningAdhkarTime.hour,
          minute: (map['morningMinute'] as int?) ??
              widget.state.morningAdhkarTime.minute,
        ),
        eveningAdhkarTime: TimeOfDay(
          hour: (map['eveningHour'] as int?) ??
              widget.state.eveningAdhkarTime.hour,
          minute: (map['eveningMinute'] as int?) ??
              widget.state.eveningAdhkarTime.minute,
        ),
        wirdTime: TimeOfDay(
          hour: (map['wirdHour'] as int?) ?? widget.state.wirdTime.hour,
          minute: (map['wirdMinute'] as int?) ?? widget.state.wirdTime.minute,
        ),
        repeatIntervalMinutes: (map['repeatIntervalMinutes'] as int?) ??
            widget.state.repeatIntervalMinutes,
        notifSoundEnabled: (map['notifSoundEnabled'] as bool?) ??
            widget.state.notifSoundEnabled,
        notifVibrationEnabled: (map['notifVibrationEnabled'] as bool?) ??
            widget.state.notifVibrationEnabled,
        adhanNotificationEnabled: (map['adhanNotificationEnabled'] as bool?) ??
            widget.state.adhanNotificationEnabled,
      );
      if (mounted) widget.onStateChanged(loaded);
      await _syncToNotificationService(loaded);
    } catch (_) {}
  }

  Future<void> _saveState(AppSettingsState next) async {
    widget.onStateChanged(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode({
        'themeMode': next.themeMode,
        'fontFamily': next.fontFamily,
        'appFontScale': next.appFontScale,
        'largeTextScale': next.largeTextScale,
        'smallTextScale': next.smallTextScale,
        'showOrnamentation': next.showOrnamentation,
        'morningHour': next.morningAdhkarTime.hour,
        'morningMinute': next.morningAdhkarTime.minute,
        'eveningHour': next.eveningAdhkarTime.hour,
        'eveningMinute': next.eveningAdhkarTime.minute,
        'wirdHour': next.wirdTime.hour,
        'wirdMinute': next.wirdTime.minute,
        'repeatIntervalMinutes': next.repeatIntervalMinutes,
        'notifSoundEnabled': next.notifSoundEnabled,
        'notifVibrationEnabled': next.notifVibrationEnabled,
        'adhanNotificationEnabled': next.adhanNotificationEnabled,
      }),
    );
    await _syncToNotificationService(next);
  }

  Future<void> _pickClock({
    required TimeOfDay initial,
    required ValueChanged<TimeOfDay> onSelected,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  String _fmt12(TimeOfDay t) {
    final period = t.hour >= 12 ? 'م' : 'ص';
    var h12 = t.hour % 12;
    if (h12 == 0) h12 = 12;
    return '${h12.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} $period';
  }

  Future<void> _requestAccessPermission() async {
    try {
      await _platformChannel.invokeMethod('requestOverlayPermission');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'افتح إعدادات الهاتف > التطبيقات > أذكاري > الظهور فوق التطبيقات / الإشعارات',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final safeRepeat = _multiplesOfFive.contains(st.repeatIntervalMinutes)
        ? st.repeatIntervalMinutes
        : 15;

    final largeSize = 16 * st.appFontScale * st.largeTextScale;
    final smallSize = 11.5 * st.appFontScale * st.smallTextScale;
    final bodySize = 14 * st.appFontScale;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: st.showOrnamentation
                ? BorderSide(color: gold.withOpacity(0.45), width: 1.2)
                : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'المظهر والخطوط والأحجام لكل التطبيق',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: largeSize,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text('أبيض',
                          style: TextStyle(fontFamily: st.fontFamily)),
                      selected: st.themeMode == 'light',
                      onSelected: (_) =>
                          _saveState(st.copyWith(themeMode: 'light')),
                    ),
                    ChoiceChip(
                      label: Text('داكن',
                          style: TextStyle(fontFamily: st.fontFamily)),
                      selected: st.themeMode == 'dark',
                      onSelected: (_) =>
                          _saveState(st.copyWith(themeMode: 'dark')),
                    ),
                    ChoiceChip(
                      label: Text('تلقائي',
                          style: TextStyle(fontFamily: st.fontFamily)),
                      selected: st.themeMode == 'system',
                      onSelected: (_) =>
                          _saveState(st.copyWith(themeMode: 'system')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value:
                      _fonts.contains(st.fontFamily) ? st.fontFamily : 'Amiri',
                  decoration: InputDecoration(
                    labelText: 'خط التطبيق بالكامل',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: _fonts
                      .map(
                        (f) => DropdownMenuItem<String>(
                          value: f,
                          child: Text(
                            f,
                            style: TextStyle(fontFamily: f, fontSize: bodySize),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) _saveState(st.copyWith(fontFamily: v));
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'حجم التطبيق العام: ${(st.appFontScale * 100).round()}%',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: bodySize,
                    color: textColor,
                  ),
                ),
                Slider(
                  activeColor: primary,
                  value: st.appFontScale.clamp(0.8, 1.45),
                  min: 0.8,
                  max: 1.45,
                  onChanged: (v) => _saveState(st.copyWith(appFontScale: v)),
                ),
                Text(
                  'حجم الخط الكبير: ${(st.largeTextScale * 100).round()}%',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: largeSize,
                    color: gold,
                  ),
                ),
                Slider(
                  activeColor: gold,
                  value: st.largeTextScale.clamp(0.9, 1.5),
                  min: 0.9,
                  max: 1.5,
                  onChanged: (v) => _saveState(st.copyWith(largeTextScale: v)),
                ),
                Text(
                  'حجم الخط الصغير: ${(st.smallTextScale * 100).round()}%',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontSize: smallSize,
                    color: subColor,
                  ),
                ),
                Slider(
                  activeColor: primary,
                  value: st.smallTextScale.clamp(0.75, 1.25),
                  min: 0.75,
                  max: 1.25,
                  onChanged: (v) => _saveState(st.copyWith(smallTextScale: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: gold,
                  title: Text(
                    st.showOrnamentation
                        ? 'إظهار الزخارف (مفعّل)'
                        : 'بدون زخارف',
                    style: TextStyle(
                      fontFamily: st.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: bodySize,
                      color: textColor,
                    ),
                  ),
                  value: st.showOrnamentation,
                  onChanged: (v) =>
                      _saveState(st.copyWith(showOrnamentation: v)),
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
            side: st.showOrnamentation
                ? BorderSide(color: primary.withOpacity(0.35), width: 1.1)
                : BorderSide.none,
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'مواعيد الأذكار والورد والتنبيهات (تعمل خارج التطبيق أيضاً)',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: largeSize,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.wb_sunny_rounded, color: gold),
                  title: Text(
                    'زمن ظهور أذكار الصباح',
                    style:
                        TextStyle(fontFamily: st.fontFamily, fontSize: bodySize),
                  ),
                  trailing: TextButton(
                    onPressed: () => _pickClock(
                      initial: st.morningAdhkarTime,
                      onSelected: (t) =>
                          _saveState(st.copyWith(morningAdhkarTime: t)),
                    ),
                    child: Text(
                      _fmt12(st.morningAdhkarTime),
                      style: TextStyle(
                        fontFamily: st.fontFamily,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.nights_stay_rounded, color: primary),
                  title: Text(
                    'زمن ظهور أذكار المساء',
                    style:
                        TextStyle(fontFamily: st.fontFamily, fontSize: bodySize),
                  ),
                  trailing: TextButton(
                    onPressed: () => _pickClock(
                      initial: st.eveningAdhkarTime,
                      onSelected: (t) =>
                          _saveState(st.copyWith(eveningAdhkarTime: t)),
                    ),
                    child: Text(
                      _fmt12(st.eveningAdhkarTime),
                      style: TextStyle(
                        fontFamily: st.fontFamily,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.auto_awesome_rounded, color: gold),
                  title: Text(
                    'وقت الورد',
                    style:
                        TextStyle(fontFamily: st.fontFamily, fontSize: bodySize),
                  ),
                  trailing: TextButton(
                    onPressed: () => _pickClock(
                      initial: st.wirdTime,
                      onSelected: (t) => _saveState(st.copyWith(wirdTime: t)),
                    ),
                    child: Text(
                      _fmt12(st.wirdTime),
                      style: TextStyle(
                        fontFamily: st.fontFamily,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  value: safeRepeat,
                  decoration: InputDecoration(
                    labelText: 'زمن التكرار (من 5 دقائق ومضاعفاتها)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: _multiplesOfFive
                      .map(
                        (m) => DropdownMenuItem<int>(
                          value: m,
                          child: Text('كل $m دقيقة'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      _saveState(st.copyWith(repeatIntervalMinutes: v));
                    }
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: primary,
                  title: Text(
                    'تفعيل الصوت للإشعار',
                    style:
                        TextStyle(fontFamily: st.fontFamily, fontSize: bodySize),
                  ),
                  value: st.notifSoundEnabled,
                  onChanged: (v) =>
                      _saveState(st.copyWith(notifSoundEnabled: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: primary,
                  title: Text(
                    'تفعيل الاهتزاز للإشعار',
                    style:
                        TextStyle(fontFamily: st.fontFamily, fontSize: bodySize),
                  ),
                  value: st.notifVibrationEnabled,
                  onChanged: (v) =>
                      _saveState(st.copyWith(notifVibrationEnabled: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: gold,
                  title: Text(
                    'تفعيل الإشعار للأذان وكل ما يتعلق به',
                    style: TextStyle(
                      fontFamily: st.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: bodySize,
                    ),
                  ),
                  value: st.adhanNotificationEnabled,
                  onChanged: (v) async {
                    await _saveState(st.copyWith(adhanNotificationEnabled: v));
                    await AdhanNotificationController.setMasterEnabled(v);
                    await AdhanNotificationController.setAdhanAudioEnabled(v);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Column(
            children: [
              ListTile(
                leading:
                    Icon(Icons.admin_panel_settings_rounded, color: primary),
                title: Text(
                  'صلاحية الوصول',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: bodySize,
                  ),
                ),
                subtitle: Text(
                  'تفعيل الظهور فوق التطبيقات وخارج التطبيق عند حلول الوقت',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontSize: smallSize,
                    color: subColor,
                  ),
                ),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: _requestAccessPermission,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.tune_rounded, color: gold),
                title: Text(
                  'الإعدادات التفصيلية',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: bodySize,
                  ),
                ),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: widget.onOpenDetailedSettings,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.share_rounded, color: primary),
                title: Text(
                  'شارك التطبيق',
                  style: TextStyle(
                    fontFamily: st.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: bodySize,
                  ),
                ),
                trailing: const Icon(Icons.chevron_left_rounded),
                onTap: () => Share.share(
                  'تطبيق أذكاري — للأذكار اليومية، المسبحة، القبلة، والإشعارات.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
