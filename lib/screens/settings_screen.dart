import 'dart:async';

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
  AzkariSettingsConfig _config = const AzkariSettingsConfig();
  bool _loading = true;
  bool _adhanMasterEnabled = true;
  bool _adhanAudioEnabled = true;
  Set<String> _disabledPrayers = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cfg = await NotificationService.getSettingsConfig();
    final adhanMaster = await AdhanNotificationController.isMasterEnabled();
    final adhanAudio = await AdhanNotificationController.isAdhanAudioEnabled();
    final disabledSet = await AdhanNotificationController.getDisabledPrayers();
    if (!mounted) return;
    setState(() {
      _config = cfg;
      _adhanMasterEnabled = adhanMaster;
      _adhanAudioEnabled = adhanAudio;
      _disabledPrayers = disabledSet;
      _loading = false;
    });
  }

  Future<void> _save(AzkariSettingsConfig next) async {
    setState(() => _config = next);
    await NotificationService.saveSettingsConfig(next);
  }

  Future<void> _pickTime({
    required TimeOfDay initial,
    required ValueChanged<TimeOfDay> onSelected,
  }) async {
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primary = isDark ? AppColors.darkPrimary : AppColors.primaryEmerald;
    final Color gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final Color cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final Color textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final Color subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final morningTime = TimeOfDay(
      hour: _config.morningHour,
      minute: _config.morningMinute,
    );
    final eveningTime = TimeOfDay(
      hour: _config.eveningHour,
      minute: _config.eveningMinute,
    );
    final wirdTime = TimeOfDay(
      hour: _config.wirdHour,
      minute: _config.wirdMinute,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'إعدادات المظهر والخطوط والتنبيهات',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          actions: [
            IconButton(
              tooltip: 'استعادة الإعدادات الافتراضية',
              icon: const Icon(Icons.restore),
              onPressed: () => _save(const AzkariSettingsConfig()),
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
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('تلقائي مع النظام'),
                      selected: _config.themeMode == 'system',
                      onSelected: (_) =>
                          _save(_config.copyWith(themeMode: 'system')),
                    ),
                    ChoiceChip(
                      label: const Text('أبيض (نهاري)'),
                      selected: _config.themeMode == 'light',
                      onSelected: (_) =>
                          _save(_config.copyWith(themeMode: 'light')),
                    ),
                    ChoiceChip(
                      label: const Text('داكن'),
                      selected: _config.themeMode == 'dark',
                      onSelected: (_) =>
                          _save(_config.copyWith(themeMode: 'dark')),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'نوع الخط العربي',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _config.fontFamily,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'Amiri', child: Text('خط أميري (Amiri)')),
                    DropdownMenuItem(value: 'Cairo', child: Text('خط كايرو (Cairo)')),
                    DropdownMenuItem(value: 'Tajawal', child: Text('خط تجوال (Tajawal)')),
                  ],
                  onChanged: (v) {
                    if (v != null) _save(_config.copyWith(fontFamily: v));
                  },
                ),
                const SizedBox(height: 14),
                _sliderTile(
                  label: 'حجم الخط الكلي للتطبيق',
                  value: _config.appFontScale,
                  min: 0.80,
                  max: 1.45,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  onChanged: (v) => _save(_config.copyWith(appFontScale: v)),
                ),
                _sliderTile(
                  label: 'حجم الخط الكبير (عناوين وأذكار)',
                  value: _config.largeTextScale,
                  min: 0.85,
                  max: 1.60,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  onChanged: (v) => _save(_config.copyWith(largeTextScale: v)),
                ),
                _sliderTile(
                  label: 'حجم الخط الصغير (تفاصيل وعدادات)',
                  value: _config.smallTextScale,
                  min: 0.80,
                  max: 1.35,
                  textColor: textColor,
                  subtextColor: subtextColor,
                  onChanged: (v) => _save(_config.copyWith(smallTextScale: v)),
                ),
                SwitchListTile(
                  title: const Text('إظهار الزخارف واللمسات الإيمانية'),
                  value: _config.showOrnamentation,
                  onChanged: (v) =>
                      _save(_config.copyWith(showOrnamentation: v)),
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
                    onSelected: (t) => _save(
                      _config.copyWith(morningHour: t.hour, morningMinute: t.minute),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('وقت أذكار المساء'),
                  subtitle: Text(eveningTime.format(context)),
                  trailing: const Icon(Icons.schedule),
                  onTap: () => _pickTime(
                    initial: eveningTime,
                    onSelected: (t) => _save(
                      _config.copyWith(eveningHour: t.hour, eveningMinute: t.minute),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('وقت الورد اليومي المستقل'),
                  subtitle: Text(wirdTime.format(context)),
                  trailing: const Icon(Icons.schedule),
                  onTap: () => _pickTime(
                    initial: wirdTime,
                    onSelected: (t) => _save(
                      _config.copyWith(wirdHour: t.hour, wirdMinute: t.minute),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: _config.periodicIntervalMinutes,
                  decoration: const InputDecoration(
                    labelText: 'زمن التكرار الدوري للتذكير',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('متوقف (مناسبات وأوقات محددة فقط)')),
                    DropdownMenuItem(value: 15, child: Text('كل 15 دقيقة')),
                    DropdownMenuItem(value: 30, child: Text('كل 30 دقيقة')),
                    DropdownMenuItem(value: 60, child: Text('كل ساعة')),
                    DropdownMenuItem(value: 120, child: Text('كل ساعتين')),
                    DropdownMenuItem(value: 180, child: Text('كل 3 ساعات')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _save(_config.copyWith(periodicIntervalMinutes: v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _config.notificationColorPreset,
                  decoration: const InputDecoration(
                    labelText: 'لون الإشعار والبطاقة المنبثقة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'emerald', child: Text('زمردي فاخر')),
                    DropdownMenuItem(value: 'gold', child: Text('ذهبي دافئ')),
                    DropdownMenuItem(value: 'night', child: Text('ليلي هادئ')),
                    DropdownMenuItem(value: 'neon_white', child: Text('أبيض بحواف نيون')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _save(_config.copyWith(notificationColorPreset: v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _config.notificationPosition,
                  decoration: const InputDecoration(
                    labelText: 'مكان ظهور الإشعار على الشاشة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'top', child: Text('أعلى الشاشة')),
                    DropdownMenuItem(value: 'center', child: Text('منتصف الشاشة')),
                    DropdownMenuItem(value: 'bottom', child: Text('أسفل الشاشة')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _save(_config.copyWith(notificationPosition: v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _config.notificationShape,
                  decoration: const InputDecoration(
                    labelText: 'شكل الإشعار والبطاقة المنبثقة',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'rounded_card', child: Text('بطاقة مستديرة')),
                    DropdownMenuItem(value: 'cylindrical_neon', child: Text('أسطواني بحواف نيون')),
                    DropdownMenuItem(value: 'circle_badge', child: Text('دائري مختصر')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _save(_config.copyWith(notificationShape: v));
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            _sectionCard(
              title: 'تنبيهات الأوقات والمناسبات الدينية',
              icon: Icons.event_available_outlined,
              primary: primary,
              cardColor: cardColor,
              textColor: textColor,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.wb_sunny_outlined, color: gold),
                  title: const Text('أذكار الصباح'),
                  subtitle: Text(
                    'مضبوطة على ${morningTime.format(context)} — اضغط لتغيير الوقت',
                  ),
                  onTap: () => _pickTime(
                    initial: morningTime,
                    onSelected: (t) => _save(
                      _config.copyWith(morningHour: t.hour, morningMinute: t.minute),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.nights_stay_outlined, color: gold),
                  title: const Text('أذكار المساء'),
                  subtitle: Text(
                    'مضبوطة على ${eveningTime.format(context)} — اضغط لتغيير الوقت',
                  ),
                  onTap: () => _pickTime(
                    initial: eveningTime,
                    onSelected: (t) => _save(
                      _config.copyWith(eveningHour: t.hour, eveningMinute: t.minute),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.auto_stories_outlined, color: primary),
                  title: const Text('الورد اليومي'),
                  subtitle: Text(
                    'مضبوطة على ${wirdTime.format(context)} — اضغط لتغيير الوقت',
                  ),
                  onTap: () => _pickTime(
                    initial: wirdTime,
                    onSelected: (t) => _save(
                      _config.copyWith(wirdHour: t.hour, wirdMinute: t.minute),
                    ),
                  ),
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
                  subtitle: const Text('يعمل في الخلفية مع إمكانية الإلغاء من الإشعار'),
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
                                await AdhanNotificationController.getDisabledPrayers();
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
                    style: GoogleFonts.cairo(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: textColor,
                    ),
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
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  color: textColor,
                ),
              ),
            ),
            Text(
              '${(value * 100).round()}%',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: subtextColor,
              ),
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
