import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/adhan_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _prefsKey = 'azkari_user_prefs_v2';

  bool _loading = true;

  // المظهر والخطوط
  String _themeMode = 'system';
  String _fontFamily = 'Cairo';
  double _appFontScale = 1.0;
  double _largeTextScale = 1.05;
  double _smallTextScale = 0.95;
  bool _showOrnamentation = true;

  // أوقات وتخصيص الإشعارات
  int _morningHour = 6;
  int _morningMinute = 0;
  int _eveningHour = 17;
  int _eveningMinute = 0;
  int _wirdHour = 8;
  int _wirdMinute = 0;
  int _periodicIntervalMinutes = 60;
  String _notificationColorPreset = 'neon_white';
  String _notificationPosition = 'top';
  String _notificationShape = 'cylindrical_neon';
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;

  // إعدادات الأذان
  bool _adhanMasterEnabled = true;
  bool _adhanAudioEnabled = true;
  Set<String> _disabledPrayers = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  NotificationStylePreset _mapPresetFromString(String value) {
    switch (value) {
      case 'neon_white':
        return NotificationStylePreset.masculineEmeraldSand;
      case 'emerald':
        return NotificationStylePreset.masculineRoyal;
      case 'gold':
        return NotificationStylePreset.feminineRoseGold;
      case 'night':
        return NotificationStylePreset.customTheme;
      default:
        return NotificationStylePreset.masculineEmeraldSand;
    }
  }

  String _mapPresetToString(NotificationStylePreset preset) {
    switch (preset) {
      case NotificationStylePreset.masculineEmeraldSand:
        return 'neon_white';
      case NotificationStylePreset.masculineRoyal:
        return 'emerald';
      case NotificationStylePreset.feminineRoseGold:
        return 'gold';
      case NotificationStylePreset.customTheme:
        return 'night';
      case NotificationStylePreset.feminineFloral:
        return 'gold';
    }
  }

  OverlayAnchorPosition _mapAnchorFromString(String value) {
    switch (value) {
      case 'center':
        return OverlayAnchorPosition.center;
      case 'bottom':
        return OverlayAnchorPosition.bottom;
      case 'top':
      default:
        return OverlayAnchorPosition.top;
    }
  }

  String _mapAnchorToString(OverlayAnchorPosition anchor) {
    switch (anchor) {
      case OverlayAnchorPosition.center:
        return 'center';
      case OverlayAnchorPosition.bottom:
        return 'bottom';
      case OverlayAnchorPosition.top:
        return 'top';
    }
  }

  OverlayCardSize _mapCardSizeFromShape(String shape) {
    switch (shape) {
      case 'circle_badge':
        return OverlayCardSize.compact;
      case 'rounded_card':
        return OverlayCardSize.large;
      case 'cylindrical_neon':
      default:
        return OverlayCardSize.standard;
    }
  }

  String _mapShapeFromCardSize(OverlayCardSize size) {
    switch (size) {
      case OverlayCardSize.compact:
        return 'circle_badge';
      case OverlayCardSize.large:
        return 'rounded_card';
      case OverlayCardSize.standard:
        return 'cylindrical_neon';
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final serviceCfg = await NotificationService.getSettingsConfig();

    _fontFamily = serviceCfg.fontFamily;
    _appFontScale = serviceCfg.appFontScale;
    _showOrnamentation = serviceCfg.showOrnaments;
    _morningHour = serviceCfg.morningHour;
    _morningMinute = serviceCfg.morningMinute;
    _eveningHour = serviceCfg.eveningHour;
    _eveningMinute = serviceCfg.eveningMinute;
    _wirdHour = serviceCfg.wirdHour;
    _wirdMinute = serviceCfg.wirdMinute;
    _periodicIntervalMinutes = serviceCfg.intervalMinutes;
    _notificationColorPreset = _mapPresetToString(serviceCfg.stylePreset);
    _notificationPosition = _mapAnchorToString(serviceCfg.anchorPosition);
    _notificationShape = _mapShapeFromCardSize(serviceCfg.cardSize);

    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw);
        if (map is Map<String, dynamic>) {
          _themeMode = (map['themeMode'] as String?) ?? 'system';
          _fontFamily = (map['fontFamily'] as String?) ?? _fontFamily;
          _appFontScale =
              ((map['appFontScale'] as num?) ?? _appFontScale).toDouble();
          _largeTextScale = ((map['largeTextScale'] as num?) ?? 1.05).toDouble();
          _smallTextScale = ((map['smallTextScale'] as num?) ?? 0.95).toDouble();
          _showOrnamentation =
              (map['showOrnamentation'] as bool?) ?? _showOrnamentation;
          _morningHour = (map['morningHour'] as int?) ?? _morningHour;
          _morningMinute = (map['morningMinute'] as int?) ?? _morningMinute;
          _eveningHour = (map['eveningHour'] as int?) ?? _eveningHour;
          _eveningMinute = (map['eveningMinute'] as int?) ?? _eveningMinute;
          _wirdHour = (map['wirdHour'] as int?) ?? _wirdHour;
          _wirdMinute = (map['wirdMinute'] as int?) ?? _wirdMinute;
          _periodicIntervalMinutes =
              (map['periodicIntervalMinutes'] as int?) ??
                  _periodicIntervalMinutes;
          _notificationColorPreset =
              (map['notificationColorPreset'] as String?) ??
                  _notificationColorPreset;
          _notificationPosition =
              (map['notificationPosition'] as String?) ?? _notificationPosition;
          _notificationShape =
              (map['notificationShape'] as String?) ?? _notificationShape;
          _soundEnabled = (map['soundEnabled'] as bool?) ?? true;
          _vibrationEnabled = (map['vibrationEnabled'] as bool?) ?? true;
        }
      } catch (_) {}
    }

    final adhanMaster = await AdhanNotificationController.isMasterEnabled();
    final adhanAudio = await AdhanNotificationController.isAdhanAudioEnabled();
    final disabledSet = await AdhanNotificationController.getDisabledPrayers();

    if (!mounted) return;
    setState(() {
      _adhanMasterEnabled = adhanMaster;
      _adhanAudioEnabled = adhanAudio;
      _disabledPrayers = disabledSet;
      _loading = false;
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'themeMode': _themeMode,
      'fontFamily': _fontFamily,
      'appFontScale': _appFontScale,
      'largeTextScale': _largeTextScale,
      'smallTextScale': _smallTextScale,
      'showOrnamentation': _showOrnamentation,
      'morningHour': _morningHour,
      'morningMinute': _morningMinute,
      'eveningHour': _eveningHour,
      'eveningMinute': _eveningMinute,
      'wirdHour': _wirdHour,
      'wirdMinute': _wirdMinute,
      'periodicIntervalMinutes': _periodicIntervalMinutes,
      'notificationColorPreset': _notificationColorPreset,
      'notificationPosition': _notificationPosition,
      'notificationShape': _notificationShape,
      'soundEnabled': _soundEnabled,
      'vibrationEnabled': _vibrationEnabled,
    };
    await prefs.setString(_prefsKey, jsonEncode(payload));

    final currentServiceCfg = await NotificationService.getSettingsConfig();
    final isNightPreset = _notificationColorPreset == 'night';

    final updatedCfg = currentServiceCfg.copyWith(
      stylePreset: _mapPresetFromString(_notificationColorPreset),
      anchorPosition: _mapAnchorFromString(_notificationPosition),
      cardSize: _mapCardSizeFromShape(_notificationShape),
      showOrnaments: _showOrnamentation,
      fontFamily: _fontFamily,
      appFontScale: _appFontScale,
      morningHour: _morningHour,
      morningMinute: _morningMinute,
      eveningHour: _eveningHour,
      eveningMinute: _eveningMinute,
      wirdHour: _wirdHour,
      wirdMinute: _wirdMinute,
      periodicNotifications: _periodicIntervalMinutes > 0,
      intervalMinutes:
          _periodicIntervalMinutes > 0 ? _periodicIntervalMinutes : 60,
      customPrimaryColor: isNightPreset ? 0xFF38BDF8 : 0xFF0F766E,
      customSecondaryColor: isNightPreset ? 0xFFF59E0B : 0xFFD97706,
      customSurfaceStartColor: isNightPreset ? 0xFF1E293B : 0xFFFFFFFF,
      customSurfaceEndColor: isNightPreset ? 0xFF0F172A : 0xFFF0FDFA,
      customBorderColor: isNightPreset ? 0xFF64748B : 0xFF2DD4BF,
      customTextColor: isNightPreset ? 0xFFF8FAFC : 0xFF102A27,
    );

    await NotificationService.saveSettingsConfig(updatedCfg);
  }

  Future<void> _triggerAdhanSimulation() async {
    await AdhanNotificationController.triggerAdhanAlert(
      prayerName: 'الظهر',
      scheduledTimeLabel: '12:00',
    );
  }

  Future<void> _resetDefaults() async {
    setState(() {
      _themeMode = 'system';
      _fontFamily = 'Cairo';
      _appFontScale = 1.0;
      _largeTextScale = 1.05;
      _smallTextScale = 0.95;
      _showOrnamentation = true;
      _morningHour = 6;
      _morningMinute = 0;
      _eveningHour = 17;
      _eveningMinute = 0;
      _wirdHour = 8;
      _wirdMinute = 0;
      _periodicIntervalMinutes = 60;
      _notificationColorPreset = 'neon_white';
      _notificationPosition = 'top';
      _notificationShape = 'cylindrical_neon';
      _soundEnabled = true;
      _vibrationEnabled = true;
    });
    await _savePrefs();
  }

  Future<void> _pickTime({
    required TimeOfDay initial,
    required void Function(int hour, int minute) onPicked,
  }) async {
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    setState(() => onPicked(picked.hour, picked.minute));
    await _savePrefs();
  }

  TextStyle _font(
    double size, {
    FontWeight weight = FontWeight.normal,
    Color? color,
  }) {
    final scaled = size * _appFontScale;
    switch (_fontFamily) {
      case 'Amiri':
        return GoogleFonts.amiri(
          fontSize: scaled,
          fontWeight: weight,
          color: color,
        );
      case 'Tajawal':
        return GoogleFonts.tajawal(
          fontSize: scaled,
          fontWeight: weight,
          color: color,
        );
      default:
        return GoogleFonts.cairo(
          fontSize: scaled,
          fontWeight: weight,
          color: color,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary =
        isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final morningTime = TimeOfDay(hour: _morningHour, minute: _morningMinute);
    final eveningTime = TimeOfDay(hour: _eveningHour, minute: _eveningMinute);
    final wirdTime = TimeOfDay(hour: _wirdHour, minute: _wirdMinute);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'إعدادات المظهر والخطوط والتنبيهات',
            style: _font(17, weight: FontWeight.bold, color: Colors.white),
          ),
          actions: [
            IconButton(
              tooltip: 'تجربة إشعار الأذان',
              icon: const Icon(Icons.notifications_active),
              onPressed: _triggerAdhanSimulation,
            ),
            IconButton(
              tooltip: 'استعادة الإعدادات الافتراضية',
              icon: const Icon(Icons.restore),
              onPressed: _resetDefaults,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _sectionCard(
              title: 'المظهر والخطوط والزخارف',
              icon: Icons.palette_outlined,
              primary: primary,
              cardColor: cardColor,
              textColor: textColor,
              children: [
                Text(
                  'وضع التطبيق',
                  style: _font(14, weight: FontWeight.w700, color: textColor),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('تلقائي مع النظام'),
                      selected: _themeMode == 'system',
                      onSelected: (_) async {
                        setState(() => _themeMode = 'system');
                        await _savePrefs();
                      },
                    ),
                    ChoiceChip(
                      label: const Text('أبيض (نهاري)'),
                      selected: _themeMode == 'light',
                      onSelected: (_) async {
                        setState(() => _themeMode = 'light');
                        await _savePrefs();
                      },
                    ),
                    ChoiceChip(
                      label: const Text('داكن'),
                      selected: _themeMode == 'dark',
                      onSelected: (_) async {
                        setState(() => _themeMode = 'dark');
                        await _savePrefs();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'نوع الخط العربي',
                  style: _font(14, weight: FontWeight.w700, color: textColor),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _fontFamily,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'Amiri', child: Text('خط أميري (Amiri)')),
                    DropdownMenuItem(value: 'Cairo', child: Text('خط كايرو (Cairo)')),
                    DropdownMenuItem(value: 'Tajawal', child: Text('خط تجوال (Tajawal)')),
                  ],
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _fontFamily = v);
                    await _savePrefs();
                  },
                ),
                const SizedBox(height: 14),
                _sliderTile(
                  label: 'حجم الخط الكلي للتطبيق',
                  value: _appFontScale,
                  min: 0.80,
                  max: 1.45,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  onChanged: (v) async {
                    setState(() => _appFontScale = v);
                    await _savePrefs();
                  },
                ),
                _sliderTile(
                  label: 'حجم الخط الكبير (عناوين وأذكار)',
                  value: _largeTextScale,
                  min: 0.85,
                  max: 1.60,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  onChanged: (v) async {
                    setState(() => _largeTextScale = v);
                    await _savePrefs();
                  },
                ),
                _sliderTile(
                  label: 'حجم الخط الصغير (تفاصيل وعدادات)',
                  value: _smallTextScale,
                  min: 0.80,
                  max: 1.35,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  onChanged: (v) async {
                    setState(() => _smallTextScale = v);
                    await _savePrefs();
                  },
                ),
                SwitchListTile(
                  title: const Text('إظهار الزخارف واللمسات الإيمانية'),
                  value: _showOrnamentation,
                  onChanged: (v) async {
                    setState(() => _showOrnamentation = v);
                    await _savePrefs();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            _sectionCard(
              title: 'زمن ووقت ولون ومكان وشكل الإشعارات',
              icon: Icons.notifications_active_outlined,
              primary: gold,
              cardColor: cardColor,
              textColor: textColor,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('وقت أذكار الصباح'),
                  subtitle: Text(morningTime.format(context)),
                  trailing: const Icon(Icons.schedule),
                  onTap: () => _pickTime(
                    initial: morningTime,
                    onPicked: (h, m) {
                      _morningHour = h;
                      _morningMinute = m;
                    },
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('وقت أذكار المساء'),
                  subtitle: Text(eveningTime.format(context)),
                  trailing: const Icon(Icons.schedule),
                  onTap: () => _pickTime(
                    initial: eveningTime,
                    onPicked: (h, m) {
                      _eveningHour = h;
                      _eveningMinute = m;
                    },
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('وقت الورد اليومي المستقل'),
                  subtitle: Text(wirdTime.format(context)),
                  trailing: const Icon(Icons.schedule),
                  onTap: () => _pickTime(
                    initial: wirdTime,
                    onPicked: (h, m) {
                      _wirdHour = h;
                      _wirdMinute = m;
                    },
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: _periodicIntervalMinutes,
                  decoration: const InputDecoration(
                    labelText: 'زمن التكرار الدوري للتذكير',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('متوقف (أوقات محددة فقط)')),
                    DropdownMenuItem(value: 15, child: Text('كل 15 دقيقة')),
                    DropdownMenuItem(value: 30, child: Text('كل 30 دقيقة')),
                    DropdownMenuItem(value: 60, child: Text('كل ساعة')),
                    DropdownMenuItem(value: 120, child: Text('كل ساعتين')),
                    DropdownMenuItem(value: 180, child: Text('كل 3 ساعات')),
                  ],
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _periodicIntervalMinutes = v);
                    await _savePrefs();
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _notificationColorPreset,
                  decoration: const InputDecoration(
                    labelText: 'لون الإشعار والبطاقة المنبثقة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'neon_white', child: Text('أبيض بحواف نيون')),
                    DropdownMenuItem(value: 'emerald', child: Text('زمردي فاخر')),
                    DropdownMenuItem(value: 'gold', child: Text('ذهبي دافئ')),
                    DropdownMenuItem(value: 'night', child: Text('ليلي هادئ')),
                  ],
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _notificationColorPreset = v);
                    await _savePrefs();
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _notificationPosition,
                  decoration: const InputDecoration(
                    labelText: 'مكان ظهور الإشعار على الشاشة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'top', child: Text('أعلى الشاشة')),
                    DropdownMenuItem(value: 'center', child: Text('منتصف الشاشة')),
                    DropdownMenuItem(value: 'bottom', child: Text('أسفل الشاشة')),
                  ],
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _notificationPosition = v);
                    await _savePrefs();
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _notificationShape,
                  decoration: const InputDecoration(
                    labelText: 'شكل الإشعار والبطاقة المنبثقة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'cylindrical_neon',
                      child: Text('أسطواني بحواف نيون'),
                    ),
                    DropdownMenuItem(
                      value: 'rounded_card',
                      child: Text('بطاقة مستديرة'),
                    ),
                    DropdownMenuItem(
                      value: 'circle_badge',
                      child: Text('دائري مختصر'),
                    ),
                  ],
                  onChanged: (v) async {
                    if (v == null) return;
                    setState(() => _notificationShape = v);
                    await _savePrefs();
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('تفعيل الصوت'),
                  value: _soundEnabled,
                  onChanged: (v) async {
                    setState(() => _soundEnabled = v);
                    await _savePrefs();
                  },
                ),
                SwitchListTile(
                  title: const Text('تفعيل الاهتزاز'),
                  value: _vibrationEnabled,
                  onChanged: (v) async {
                    setState(() => _vibrationEnabled = v);
                    await _savePrefs();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            _sectionCard(
              title: 'إشعارات الأذان وملف الصوت (adhan_call.mp3)',
              icon: Icons.mosque_rounded,
              primary: primary,
              cardColor: cardColor,
              textColor: textColor,
              children: [
                SwitchListTile(
                  title: const Text('تفعيل إشعار الأذان عند دخول وقت الصلاة'),
                  subtitle: const Text(
                    'يعمل في الخلفية مع إمكانية الإلغاء من الإشعار',
                  ),
                  value: _adhanMasterEnabled,
                  onChanged: (v) async {
                    await AdhanNotificationController.setMasterEnabled(v);
                    if (!mounted) return;
                    setState(() => _adhanMasterEnabled = v);
                  },
                ),
                SwitchListTile(
                  title: const Text('تشغيل صوت الأذان من مجلد الأوديو'),
                  subtitle: const Text(AdhanAudioRegistry.adhanAssetPath),
                  value: _adhanAudioEnabled,
                  onChanged: (v) async {
                    await AdhanNotificationController.setAdhanAudioEnabled(v);
                    if (!mounted) return;
                    setState(() => _adhanAudioEnabled = v);
                  },
                ),
                const Divider(height: 16),
                ...AdhanAudioRegistry.fivePrayers.map((prayer) {
                  final enabled =
                      _adhanMasterEnabled && !_disabledPrayers.contains(prayer);
                  return SwitchListTile(
                    dense: true,
                    title: Text('أذان $prayer'),
                    value: enabled,
                    onChanged: !_adhanMasterEnabled
                        ? null
                        : (v) async {
                            await AdhanNotificationController.setPrayerEnabled(
                              prayer,
                              v,
                            );
                            final nextDisabled =
                                await AdhanNotificationController
                                    .getDisabledPrayers();
                            if (!mounted) return;
                            setState(() => _disabledPrayers = nextDisabled);
                          },
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Color primary,
    required Color cardColor,
    required Color textColor,
    required List<Widget> children,
  }) {
    return Card(
      color: cardColor,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: _font(15.5, weight: FontWeight.bold, color: textColor),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _sliderTile({
    required String label,
    required double value,
    required double min,
    required double max,
    required Color textColor,
    required Color subtextColor,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: _font(13.5, weight: FontWeight.w600, color: textColor),
              ),
            ),
            Text(
              '${(value * 100).round()}%',
              style: _font(13, weight: FontWeight.bold, color: subtextColor),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
