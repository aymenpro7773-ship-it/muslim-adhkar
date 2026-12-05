import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AzkariSettingsConfig _config = const AzkariSettingsConfig();
  bool _loading = true;

  static const List<Map<String, dynamic>> _colorSwatches = [
    {'name': 'زمردي', 'value': 0xFF0F766E},
    {'name': 'فيروزي', 'value': 0xFF0891B2},
    {'name': 'أزرق سماوي', 'value': 0xFF0284C7},
    {'name': 'ذهبي دافئ', 'value': 0xFFD97706},
    {'name': 'وردي ناعم', 'value': 0xFFD85A8A},
    {'name': 'لافندر', 'value': 0xFF9D72C8},
    {'name': 'مرجاني', 'value': 0xFFE11D48},
    {'name': 'زيتوني', 'value': 0xFF4D7C0F},
  ];

  static const List<Map<String, dynamic>> _surfaceSwatches = [
    {'name': 'أبيض ناصع', 'value': 0xFFFFFFFF},
    {'name': 'نعناعي فاتح', 'value': 0xFFECFDF5},
    {'name': 'سماوي فاتح', 'value': 0xFFF0F9FF},
    {'name': 'كريمي دافئ', 'value': 0xFFFFFAF0},
    {'name': 'وردي فاتح', 'value': 0xFFFFF5F8},
    {'name': 'بنفسجي فاتح', 'value': 0xFFF7EEFF},
  ];

  static const List<String> _fontChoices = [
    'Cairo',
    'Amiri',
    'Tajawal',
    'Almarai',
    'Changa',
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final cfg = await NotificationService.getSettingsConfig();
    if (!mounted) return;
    setState(() {
      _config = cfg;
      _loading = false;
    });
  }

  Future<void> _updateConfig(AzkariSettingsConfig next) async {
    setState(() => _config = next);
    await NotificationService.saveSettingsConfig(next);
  }

  Future<void> _pickTime({
    required int initialHour,
    required int initialMinute,
    required void Function(int hour, int minute) onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
    );
    if (picked != null) {
      onPicked(picked.hour, picked.minute);
    }
  }

  String _formatTime(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final palette = NotificationPalette.fromConfig(_config);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F8F6),
        appBar: AppBar(
          backgroundColor: palette.primaryColor,
          foregroundColor: Colors.white,
          title: Text(
            'إعدادات المظهر والألوان والخطوط والزخارف',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          actions: [
            IconButton(
              tooltip: 'معاينة الإشعار',
              icon: const Icon(Icons.visibility_outlined),
              onPressed: () {
                NotificationService.triggerStyledAlert(
                  ActiveDhikrAlert(
                    id: 'preview_${DateTime.now().millisecondsSinceEpoch}',
                    routeTarget: '/home',
                    categoryTitle: 'معاينة التصميم',
                    title: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                    body: 'معاينة فورية للألوان والقالب والخط والزخارف وحجم البطاقة ومكانها.',
                    remainingWird: 33,
                    targetWird: 33,
                    allowLater: true,
                    dismissOnTap: false,
                  ),
                );
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            _sectionCard(
              title: 'القوالب الجاهزة (ألوان وتنسيقات)',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _presetChip('قالب زمردي وذهبي', NotificationStylePreset.masculineRoyal),
                  _presetChip('قالب أبيض وفيروزي', NotificationStylePreset.masculineEmeraldSand),
                  _presetChip('قالب وردي ولافندر', NotificationStylePreset.feminineFloral),
                  _presetChip('قالب كريمي وذهبي وردي', NotificationStylePreset.feminineRoseGold),
                  _presetChip('قالب مخصص حر', NotificationStylePreset.customTheme),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'الألوان',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('اللون الأساسي والحدود', style: GoogleFonts.cairo(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _colorSwatches.map((sw) {
                      final colorVal = sw['value'] as int;
                      final selected = _config.customPrimaryColor == colorVal;
                      return GestureDetector(
                        onTap: () => _updateConfig(
                          _config.copyWith(
                            stylePreset: NotificationStylePreset.customTheme,
                            customPrimaryColor: colorVal,
                            customBorderColor: colorVal,
                          ),
                        ),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Color(colorVal),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? const Color(0xFF102A27) : Colors.white,
                              width: selected ? 3 : 1.5,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text('لون خلفية البطاقة', style: GoogleFonts.cairo(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _surfaceSwatches.map((sw) {
                      final surfVal = sw['value'] as int;
                      final selected = _config.customSurfaceStartColor == surfVal;
                      return ChoiceChip(
                        selected: selected,
                        label: Text(sw['name'].toString()),
                        onSelected: (_) => _updateConfig(
                          _config.copyWith(
                            stylePreset: NotificationStylePreset.customTheme,
                            customSurfaceStartColor: surfVal,
                            customSurfaceEndColor: surfVal,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'الخطوط والزخارف',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    value: _fontChoices.contains(_config.fontFamily)
                        ? _config.fontFamily
                        : 'Cairo',
                    decoration: const InputDecoration(
                      labelText: 'نوع الخط',
                      border: OutlineInputBorder(),
                    ),
                    items: _fontChoices
                        .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        _updateConfig(_config.copyWith(fontFamily: val));
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'حجم الخط: ${_config.appFontScale.toStringAsFixed(2)}x',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                  ),
                  Slider(
                    min: 0.85,
                    max: 1.45,
                    divisions: 12,
                    value: _config.appFontScale,
                    onChanged: (v) => _updateConfig(_config.copyWith(appFontScale: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('إظهار الزخارف في البطاقة'),
                    value: _config.showOrnaments,
                    onChanged: (v) => _updateConfig(_config.copyWith(showOrnaments: v)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'حجم البطاقة ومكان الظهور',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'مقياس حجم البطاقة: ${_config.cardScaleFactor.toStringAsFixed(2)}x',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                  ),
                  Slider(
                    min: 0.75,
                    max: 1.5,
                    divisions: 15,
                    value: _config.cardScaleFactor,
                    onChanged: (v) => _updateConfig(_config.copyWith(cardScaleFactor: v)),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<OverlayAnchorPosition>(
                    value: _config.anchorPosition,
                    decoration: const InputDecoration(
                      labelText: 'الموضع الرأسي',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: OverlayAnchorPosition.top, child: Text('أعلى الشاشة')),
                      DropdownMenuItem(value: OverlayAnchorPosition.center, child: Text('وسط الشاشة')),
                      DropdownMenuItem(value: OverlayAnchorPosition.bottom, child: Text('أسفل الشاشة')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        _updateConfig(
                          _config.copyWith(anchorPosition: val, useCustomAlignment: false),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<OverlaySideAlignment>(
                    value: _config.sideAlignment,
                    decoration: const InputDecoration(
                      labelText: 'الموضع الأفقي',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: OverlaySideAlignment.right, child: Text('يمين')),
                      DropdownMenuItem(value: OverlaySideAlignment.center, child: Text('منتصف')),
                      DropdownMenuItem(value: OverlaySideAlignment.left, child: Text('يسار')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        _updateConfig(
                          _config.copyWith(sideAlignment: val, useCustomAlignment: false),
                        );
                      }
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('الظهور فوق التطبيقات الأخرى'),
                    value: _config.showAboveApps,
                    onChanged: (v) async {
                      await _updateConfig(_config.copyWith(showAboveApps: v));
                      if (v) {
                        await NotificationService.requestOverlayPermission();
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _sectionCard(
              title: 'أوقات الإشعارات',
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('وقت أذكار الصباح'),
                    subtitle: Text(_formatTime(_config.morningHour, _config.morningMinute)),
                    trailing: Switch(
                      value: _config.morningNotifications,
                      onChanged: (v) =>
                          _updateConfig(_config.copyWith(morningNotifications: v)),
                    ),
                    onTap: () => _pickTime(
                      initialHour: _config.morningHour,
                      initialMinute: _config.morningMinute,
                      onPicked: (h, m) => _updateConfig(
                        _config.copyWith(morningHour: h, morningMinute: m),
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('وقت أذكار المساء'),
                    subtitle: Text(_formatTime(_config.eveningHour, _config.eveningMinute)),
                    trailing: Switch(
                      value: _config.eveningNotifications,
                      onChanged: (v) =>
                          _updateConfig(_config.copyWith(eveningNotifications: v)),
                    ),
                    onTap: () => _pickTime(
                      initialHour: _config.eveningHour,
                      initialMinute: _config.eveningMinute,
                      onPicked: (h, m) => _updateConfig(
                        _config.copyWith(eveningHour: h, eveningMinute: m),
                      ),
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('وقت الورد اليومي'),
                    subtitle: Text(_formatTime(_config.wirdHour, _config.wirdMinute)),
                    trailing: Switch(
                      value: _config.wirdNotifications,
                      onChanged: (v) =>
                          _updateConfig(_config.copyWith(wirdNotifications: v)),
                    ),
                    onTap: () => _pickTime(
                      initialHour: _config.wirdHour,
                      initialMinute: _config.wirdMinute,
                      onPicked: (h, m) => _updateConfig(
                        _config.copyWith(wirdHour: h, wirdMinute: m),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'التكرار الدوري كل: ${_config.intervalMinutes} دقيقة',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                  ),
                  Slider(
                    min: 5,
                    max: 120,
                    divisions: 23,
                    value: _config.intervalMinutes.toDouble().clamp(5, 120),
                    onChanged: (v) => _updateConfig(
                      _config.copyWith(intervalMinutes: v.round()),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _presetChip(String label, NotificationStylePreset preset) {
    final selected = _config.stylePreset == preset;
    return ChoiceChip(
      selected: selected,
      label: Text(label, style: GoogleFonts.cairo(fontWeight: FontWeight.w600)),
      onSelected: (_) => _updateConfig(_config.copyWith(stylePreset: preset)),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: GoogleFonts.cairo(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F766E),
              ),
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
