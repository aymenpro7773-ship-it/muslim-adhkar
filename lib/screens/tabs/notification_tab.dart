import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/adhan_service.dart';
import '../../services/azkari_hub_service.dart';
import '../../theme/app_theme.dart';

class NotificationConfigState {
  final bool notifEnabled;
  final int intervalMinutes; // من 5 دقائق ومضاعفاتها
  final int shapeIndex; // 0..4 (5 أشكال)
  final String placement; // أعلى الشاشة | وسط الشاشة | أسفل الشاشة
  final String colorName; // ذهبي | زمردي | فيروزي | كحلي
  final String iconShapeName; // هلال | نجمة | مسبحة | جرس | مسجد
  final String alertFontFamily; // Cairo | Amiri | Tajawal
  final double notifSizeScale; // حجم الإشعار
  final bool notifDecoration; // زخرفة الإشعار

  // ثالثاً: إشعار الورد (بدون خيار "لاحقاً")
  final bool wirdAlertEnabled;
  final TimeOfDay wirdStartTime;
  final TimeOfDay wirdEndTime;
  final int wirdDisplaySeconds; // مهلة بقاء الإشعار عند ظهوره بالثواني
  final String selectedWirdText;
  final List<String> customWirds;

  const NotificationConfigState({
    this.notifEnabled = true,
    this.intervalMinutes = 15,
    this.shapeIndex = 0,
    this.placement = 'وسط الشاشة',
    this.colorName = 'ذهبي',
    this.iconShapeName = 'هلال',
    this.alertFontFamily = 'Amiri',
    this.notifSizeScale = 1.0,
    this.notifDecoration = true,
    this.wirdAlertEnabled = true,
    this.wirdStartTime = const TimeOfDay(hour: 6, minute: 0),
    this.wirdEndTime = const TimeOfDay(hour: 23, minute: 0),
    this.wirdDisplaySeconds = 12,
    this.selectedWirdText =
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    this.customWirds = const [],
  });

  NotificationConfigState copyWith({
    bool? notifEnabled,
    int? intervalMinutes,
    int? shapeIndex,
    String? placement,
    String? colorName,
    String? iconShapeName,
    String? alertFontFamily,
    double? notifSizeScale,
    bool? notifDecoration,
    bool? wirdAlertEnabled,
    TimeOfDay? wirdStartTime,
    TimeOfDay? wirdEndTime,
    int? wirdDisplaySeconds,
    String? selectedWirdText,
    List<String>? customWirds,
  }) {
    return NotificationConfigState(
      notifEnabled: notifEnabled ?? this.notifEnabled,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      shapeIndex: shapeIndex ?? this.shapeIndex,
      placement: placement ?? this.placement,
      colorName: colorName ?? this.colorName,
      iconShapeName: iconShapeName ?? this.iconShapeName,
      alertFontFamily: alertFontFamily ?? this.alertFontFamily,
      notifSizeScale: notifSizeScale ?? this.notifSizeScale,
      notifDecoration: notifDecoration ?? this.notifDecoration,
      wirdAlertEnabled: wirdAlertEnabled ?? this.wirdAlertEnabled,
      wirdStartTime: wirdStartTime ?? this.wirdStartTime,
      wirdEndTime: wirdEndTime ?? this.wirdEndTime,
      wirdDisplaySeconds: wirdDisplaySeconds ?? this.wirdDisplaySeconds,
      selectedWirdText: selectedWirdText ?? this.selectedWirdText,
      customWirds: customWirds ?? this.customWirds,
    );
  }
}

class NotificationTab extends StatefulWidget {
  final String fontFamily;
  final double appFontScale;
  final NotificationConfigState config;
  final ValueChanged<NotificationConfigState> onConfigChanged;
  final void Function({
    required String title,
    required String body,
    required bool isWird,
    required int durationSeconds,
  }) onTriggerPrimarySimulation;
  final VoidCallback onRequestOverlayPermission;

  const NotificationTab({
    super.key,
    required this.fontFamily,
    required this.appFontScale,
    required this.config,
    required this.onConfigChanged,
    required this.onTriggerPrimarySimulation,
    required this.onRequestOverlayPermission,
  });

  @override
  State<NotificationTab> createState() => _NotificationTabState();
}

class _NotificationTabState extends State<NotificationTab> {
  static const String _storageKey = 'azkari_notif_tab_state_v1';

  // من 5 دقائق ومضاعفاتها
  static const List<int> _minuteMultiples = [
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
    180,
  ];

  // 5 أشكال للإشعار
  static const List<String> _fiveShapes = [
    '1. أبيض أسطواني بحواف نيون',
    '2. بطاقة مزخرفة بإطار مزدوج',
    '3. شريط أنيق مدمج',
    '4. نافذة جانبية مزخرفة',
    '5. بطاقة ذكر موسّعة',
  ];

  static const List<String> _colorOptions = [
    'ذهبي',
    'زمردي',
    'فيروزي',
    'كحلي',
  ];

  static const List<String> _iconShapeOptions = [
    'هلال',
    'نجمة',
    'مسبحة',
    'جرس',
    'مسجد',
  ];

  static const List<String> _placementOptions = [
    'أعلى الشاشة',
    'وسط الشاشة',
    'أسفل الشاشة',
  ];

  static const List<String> _alertFontOptions = [
    'Amiri',
    'Cairo',
    'Tajawal',
  ];

  static const List<String> _dailyWirdChoices = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ',
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
  ];

  // ملفات الأوديو المرتبطة بالأذان داخل مجلد أوديو المشروع
  static const List<String> _adhanAudioCandidates = [
    'audio/adhan.mp3',
    'audio/adhan_makkah.mp3',
    'audio/adhan_madinah.mp3',
    'audio/adhan_afasy.mp3',
    'audio/azan.mp3',
  ];

  final AudioPlayer _adhanAudioPlayer = AudioPlayer();
  bool _adhanEnabled = true;
  bool _adhanAudioEnabled = true;
  bool _playingAdhanAudio = false;
  String _activeAdhanSourceLabel = 'audio/adhan.mp3';
  Set<String> _disabledPrayers = <String>{};
  Map<String, TimeOfDay> _prayers =
      Map<String, TimeOfDay>.from(AzkariHubService.defaultPrayerTimesForToday());

  @override
  void initState() {
    super.initState();
    _loadSavedStateAndPrayers();
    _adhanAudioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingAdhanAudio = false);
    });
  }

  @override
  void dispose() {
    _adhanAudioPlayer.stop();
    _adhanAudioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadSavedStateAndPrayers() async {
    final prayersMap = await AzkariHubService.loadPrayerTimes();
    final masterAdhan = await AdhanNotificationController.isMasterEnabled();
    final audioAdhan = await AdhanNotificationController.isAdhanAudioEnabled();
    final disabled = await AdhanNotificationController.getDisabledPrayers();

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    NotificationConfigState loaded = widget.config;

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final customList = (decoded['customWirds'] is List)
              ? (decoded['customWirds'] as List)
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList()
              : loaded.customWirds;

          loaded = loaded.copyWith(
            notifEnabled:
                (decoded['notifEnabled'] as bool?) ?? loaded.notifEnabled,
            intervalMinutes:
                (decoded['intervalMinutes'] as int?) ?? loaded.intervalMinutes,
            shapeIndex: ((decoded['shapeIndex'] as int?) ?? loaded.shapeIndex)
                .clamp(0, 4),
            placement: (decoded['placement'] as String?) ?? loaded.placement,
            colorName: (decoded['colorName'] as String?) ?? loaded.colorName,
            iconShapeName:
                (decoded['iconShapeName'] as String?) ?? loaded.iconShapeName,
            alertFontFamily: (decoded['alertFontFamily'] as String?) ??
                loaded.alertFontFamily,
            notifSizeScale:
                ((decoded['notifSizeScale'] as num?) ?? loaded.notifSizeScale)
                    .toDouble(),
            notifDecoration: (decoded['notifDecoration'] as bool?) ??
                loaded.notifDecoration,
            wirdAlertEnabled: (decoded['wirdAlertEnabled'] as bool?) ??
                loaded.wirdAlertEnabled,
            wirdStartTime: TimeOfDay(
              hour: (decoded['wirdStartHour'] as int?) ??
                  loaded.wirdStartTime.hour,
              minute: (decoded['wirdStartMinute'] as int?) ??
                  loaded.wirdStartTime.minute,
            ),
            wirdEndTime: TimeOfDay(
              hour:
                  (decoded['wirdEndHour'] as int?) ?? loaded.wirdEndTime.hour,
              minute: (decoded['wirdEndMinute'] as int?) ??
                  loaded.wirdEndTime.minute,
            ),
            wirdDisplaySeconds: (decoded['wirdDisplaySeconds'] as int?) ??
                loaded.wirdDisplaySeconds,
            selectedWirdText: (decoded['selectedWirdText'] as String?) ??
                loaded.selectedWirdText,
            customWirds: customList,
          );
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _prayers = prayersMap;
      _adhanEnabled = masterAdhan;
      _adhanAudioEnabled = audioAdhan;
      _disabledPrayers = disabled;
    });
    widget.onConfigChanged(loaded);
  }

  Future<void> _updateConfig(NotificationConfigState next) async {
    widget.onConfigChanged(next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'notifEnabled': next.notifEnabled,
        'intervalMinutes': next.intervalMinutes,
        'shapeIndex': next.shapeIndex,
        'placement': next.placement,
        'colorName': next.colorName,
        'iconShapeName': next.iconShapeName,
        'alertFontFamily': next.alertFontFamily,
        'notifSizeScale': next.notifSizeScale,
        'notifDecoration': next.notifDecoration,
        'wirdAlertEnabled': next.wirdAlertEnabled,
        'wirdStartHour': next.wirdStartTime.hour,
        'wirdStartMinute': next.wirdStartTime.minute,
        'wirdEndHour': next.wirdEndTime.hour,
        'wirdEndMinute': next.wirdEndTime.minute,
        'wirdDisplaySeconds': next.wirdDisplaySeconds,
        'selectedWirdText': next.selectedWirdText,
        'customWirds': next.customWirds,
      }),
    );
  }

  Future<void> _pickTime({
    required TimeOfDay initial,
    required ValueChanged<TimeOfDay> onPicked,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null) {
      onPicked(picked);
    }
  }

  Future<void> _openAddCustomWirdDialog() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة ورد جديد من عندك'),
          content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'اكتب نص الورد أو الذكر',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ واختيار'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;
    final clean = ctrl.text.trim();
    if (clean.isEmpty) return;

    final updatedList = List<String>.from(widget.config.customWirds);
    if (!updatedList.contains(clean)) {
      updatedList.add(clean);
    }

    await _updateConfig(
      widget.config.copyWith(
        customWirds: updatedList,
        selectedWirdText: clean,
      ),
    );
  }

  (String prayerName, TimeOfDay time, String remaining) _nextPrayerInfo() {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;

    const order = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    for (final name in order) {
      final t = _prayers[name];
      if (t == null) continue;
      final mins = t.hour * 60 + t.minute;
      if (mins > nowMinutes) {
        final diff = mins - nowMinutes;
        final h = diff ~/ 60;
        final m = diff % 60;
        return (name, t, 'متبقي ${h}س و${m}د');
      }
    }

    final fajr = _prayers['الفجر'] ?? const TimeOfDay(hour: 5, minute: 0);
    final fajrMins = fajr.hour * 60 + fajr.minute;
    final diffTomorrow = (24 * 60 - nowMinutes) + fajrMins;
    final h = diffTomorrow ~/ 60;
    final m = diffTomorrow % 60;
    return ('الفجر', fajr, 'متبقي ${h}س و${m}د');
  }

  String _formatClock12(TimeOfDay t) {
    final suffix = t.hour >= 12 ? 'م' : 'ص';
    var h12 = t.hour % 12;
    if (h12 == 0) h12 = 12;
    return '${h12.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} $suffix';
  }

  Future<void> _toggleAdhanAudioFromAssets({bool simulateAlert = false}) async {
    if (_playingAdhanAudio && !simulateAlert) {
      await _adhanAudioPlayer.stop();
      await AdhanNotificationController.stopAdhanAudio();
      if (mounted) setState(() => _playingAdhanAudio = false);
      return;
    }

    final nextPrayer = _nextPrayerInfo();
    if (simulateAlert) {
      await AdhanNotificationController.triggerAdhanAlert(
        prayerName: nextPrayer.$1,
        scheduledTimeLabel: _formatClock12(nextPrayer.$2),
      );
    }

    if (!_adhanAudioEnabled) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إيقاف صوت الأذان من الإعدادات')),
      );
      return;
    }

    for (final assetPath in _adhanAudioCandidates) {
      try {
        await _adhanAudioPlayer.stop();
        await _adhanAudioPlayer.play(AssetSource(assetPath));
        if (!mounted) return;
        setState(() {
          _playingAdhanAudio = true;
          _activeAdhanSourceLabel = 'assets/$assetPath';
        });
        return;
      } catch (_) {}
    }

    try {
      await _adhanAudioPlayer.stop();
      await _adhanAudioPlayer.play(
        AssetSource(AdhanAudioRegistry.adhanPlayerSourcePath),
      );
      if (!mounted) return;
      setState(() {
        _playingAdhanAudio = true;
        _activeAdhanSourceLabel =
            'assets/${AdhanAudioRegistry.adhanPlayerSourcePath}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _playingAdhanAudio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'لم يُعثر على ملف صوت الأذان داخل مجلد أوديو (assets/audio/)',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // الإبقاء على الثيم الداكن/الكحلي كما هو في الصورتين المرفقتين[span_14](start_span)[span_14](end_span)[span_15](start_span)[span_15](end_span)
    const navyBg = Color(0xFF0E1626);
    const navyCard = Color(0xFF162136);
    const navyField = Color(0xFF1D2B45);
    const textPrimary = Color(0xFFF3F6FB);
    const textSecondary = Color(0xFF9FB0C9);

    final cfg = widget.config;
    final accent = cfg.colorName == 'زمردي'
        ? const Color(0xFF10B981)
        : cfg.colorName == 'فيروزي'
            ? const Color(0xFF14B8A6)
            : cfg.colorName == 'كحلي'
                ? const Color(0xFF3B82F6)
                : const Color(0xFFF5B014);

    final safeInterval = _minuteMultiples.contains(cfg.intervalMinutes)
        ? cfg.intervalMinutes
        : 15;

    final allWirds = <String>[
      ..._dailyWirdChoices,
      ...cfg.customWirds,
    ];
    final safeWird = allWirds.contains(cfg.selectedWirdText)
        ? cfg.selectedWirdText
        : allWirds.first;

    final nextPrayer = _nextPrayerInfo();

    return Container(
      color: navyBg,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          // ==================== أولاً وثانياً: الإشعار الأساسي (5 أشكال، ألوان، أيقونة، وقت، خط، مكان، حجم، محاكاة) ====================
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: navyCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: accent,
                  title: Text(
                    'تفعيل الإشعار والورد',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 16 * widget.appFontScale,
                      color: textPrimary,
                    ),
                  ),
                  value: cfg.notifEnabled,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(notifEnabled: v)),
                ),
                const SizedBox(height: 8),

                // وقت الظهور من 5 دقائق ومضاعفاتها
                _labeledBox(
                  label: 'الوقت / التكرار (من 5 دقائق ومضاعفاتها)',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  child: DropdownButton<int>(
                    value: safeInterval,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 15 * widget.appFontScale,
                      color: textPrimary,
                    ),
                    items: _minuteMultiples
                        .map(
                          (m) => DropdownMenuItem<int>(
                            value: m,
                            child: Text('كل $m دقيقة'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        _updateConfig(cfg.copyWith(intervalMinutes: v));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),

                // 5 أشكال للإشعار
                _labeledBox(
                  label: 'شكل الإشعار (5 أشكال)',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  child: DropdownButton<int>(
                    value: cfg.shapeIndex.clamp(0, 4),
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 15 * widget.appFontScale,
                      color: textPrimary,
                    ),
                    items: List.generate(
                      _fiveShapes.length,
                      (i) => DropdownMenuItem<int>(
                        value: i,
                        child: Text(_fiveShapes[i]),
                      ),
                    ),
                    onChanged: (v) {
                      if (v != null) {
                        _updateConfig(cfg.copyWith(shapeIndex: v));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),

                // مكان ظهور الإشعار
                _labeledBox(
                  label: 'مكان ظهور الإشعار',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  child: DropdownButton<String>(
                    value: _placementOptions.contains(cfg.placement)
                        ? cfg.placement
                        : _placementOptions[1],
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 15 * widget.appFontScale,
                      color: textPrimary,
                    ),
                    items: _placementOptions
                        .map(
                          (p) => DropdownMenuItem<String>(
                            value: p,
                            child: Text(p),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        _updateConfig(cfg.copyWith(placement: v));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),

                // لون الإشعار
                _labeledBox(
                  label: 'لون الإشعار',
                  bg: navyField,
                  borderColor: accent.withOpacity(0.75),
                  child: DropdownButton<String>(
                    value: _colorOptions.contains(cfg.colorName)
                        ? cfg.colorName
                        : _colorOptions.first,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 15 * widget.appFontScale,
                      color: textPrimary,
                    ),
                    items: _colorOptions
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(c),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        _updateConfig(cfg.copyWith(colorName: v));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),

                // شكل الأيقونة + الخط داخل الإشعار
                Row(
                  children: [
                    Expanded(
                      child: _labeledBox(
                        label: 'شكل الأيقونة',
                        bg: navyField,
                        borderColor: Colors.white.withOpacity(0.14),
                        child: DropdownButton<String>(
                          value: _iconShapeOptions.contains(cfg.iconShapeName)
                              ? cfg.iconShapeName
                              : _iconShapeOptions.first,
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          dropdownColor: navyField,
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                            fontSize: 14 * widget.appFontScale,
                            color: textPrimary,
                          ),
                          items: _iconShapeOptions
                              .map(
                                (ic) => DropdownMenuItem<String>(
                                  value: ic,
                                  child: Text(ic),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              _updateConfig(cfg.copyWith(iconShapeName: v));
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _labeledBox(
                        label: 'الخط في الإشعار',
                        bg: navyField,
                        borderColor: Colors.white.withOpacity(0.14),
                        child: DropdownButton<String>(
                          value: _alertFontOptions.contains(cfg.alertFontFamily)
                              ? cfg.alertFontFamily
                              : _alertFontOptions.first,
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          dropdownColor: navyField,
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                            fontSize: 14 * widget.appFontScale,
                            color: textPrimary,
                          ),
                          items: _alertFontOptions
                              .map(
                                (f) => DropdownMenuItem<String>(
                                  value: f,
                                  child: Text(f),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              _updateConfig(cfg.copyWith(alertFontFamily: v));
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: accent,
                  title: Text(
                    'زخرفة الإشعار',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 15 * widget.appFontScale,
                      color: textPrimary,
                    ),
                  ),
                  value: cfg.notifDecoration,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(notifDecoration: v)),
                ),

                Text(
                  'حجم الإشعار: ${(cfg.notifSizeScale * 100).round()}%',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 14 * widget.appFontScale,
                    color: textPrimary,
                  ),
                ),
                Slider(
                  activeColor: accent,
                  inactiveColor: Colors.white.withOpacity(0.16),
                  value: cfg.notifSizeScale.clamp(0.8, 1.4),
                  min: 0.8,
                  max: 1.4,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(notifSizeScale: v)),
                ),

                // محاكاة الإشعار المختار كإشعار رئيسي
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navyField,
                    foregroundColor: textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                      side: BorderSide(color: accent.withOpacity(0.45)),
                    ),
                  ),
                  onPressed: () => widget.onTriggerPrimarySimulation(
                    title: 'إشعار أذكاري • كل $safeInterval دقيقة',
                    body: safeWird,
                    isWird: false,
                    durationSeconds: cfg.wirdDisplaySeconds,
                  ),
                  icon: Icon(Icons.remove_red_eye_rounded, color: accent),
                  label: Text(
                    'محاكاة ظهور الإشعار',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 15 * widget.appFontScale,
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    side: BorderSide(color: Colors.white.withOpacity(0.18)),
                  ),
                  onPressed: widget.onRequestOverlayPermission,
                  icon: Icon(Icons.layers_rounded, color: accent),
                  label: Text(
                    'صلاحية الظهور فوق التطبيقات',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5 * widget.appFontScale,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ==================== ثالثاً: إشعار الورد (الوقت + المهلة + بدون "لاحقاً" + اختيار/إضافة ورد) ====================
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: navyCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'ثالثاً: إشعار الورد',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 16 * widget.appFontScale,
                    color: accent,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: accent,
                  title: Text(
                    'تفعيل إشعار الورد (بدون خيار لاحقاً)',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.w700,
                      fontSize: 14 * widget.appFontScale,
                      color: textPrimary,
                    ),
                  ),
                  value: cfg.wirdAlertEnabled,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(wirdAlertEnabled: v)),
                ),
                const SizedBox(height: 6),

                // متى / في أي وقت يظهر الورد
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          side: BorderSide(color: Colors.white.withOpacity(0.18)),
                        ),
                        onPressed: () => _pickTime(
                          initial: cfg.wirdStartTime,
                          onPicked: (t) =>
                              _updateConfig(cfg.copyWith(wirdStartTime: t)),
                        ),
                        icon: Icon(Icons.schedule_rounded, color: accent, size: 18),
                        label: Text(
                          'من: ${_formatClock12(cfg.wirdStartTime)}',
                          style: TextStyle(fontFamily: widget.fontFamily),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textPrimary,
                          side: BorderSide(color: Colors.white.withOpacity(0.18)),
                        ),
                        onPressed: () => _pickTime(
                          initial: cfg.wirdEndTime,
                          onPicked: (t) =>
                              _updateConfig(cfg.copyWith(wirdEndTime: t)),
                        ),
                        icon: Icon(Icons.schedule_rounded, color: accent, size: 18),
                        label: Text(
                          'إلى: ${_formatClock12(cfg.wirdEndTime)}',
                          style: TextStyle(fontFamily: widget.fontFamily),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // مهلة بقاء الإشعار عند ظهوره بالثواني
                Text(
                  'مهلة بقاء الورد عند ظهوره: ${cfg.wirdDisplaySeconds} ثانية',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5 * widget.appFontScale,
                    color: textPrimary,
                  ),
                ),
                Slider(
                  activeColor: accent,
                  inactiveColor: Colors.white.withOpacity(0.16),
                  value: cfg.wirdDisplaySeconds.clamp(5, 60).toDouble(),
                  min: 5,
                  max: 60,
                  divisions: 11,
                  onChanged: (v) => _updateConfig(
                    cfg.copyWith(wirdDisplaySeconds: v.round()),
                  ),
                ),
                const SizedBox(height: 4),

                // اختيار ورد اليوم أو إضافة ورد من عندك
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'اختر ورد اليوم أو أضف ورداً من عندك:',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontWeight: FontWeight.bold,
                        fontSize: 13 * widget.appFontScale,
                        color: textSecondary,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _openAddCustomWirdDialog,
                      icon: Icon(Icons.add_circle_outline, color: accent, size: 18),
                      label: Text(
                        'إضافة ورد',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          color: accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                _labeledBox(
                  label: 'الورد المختار',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  child: DropdownButton<String>(
                    value: safeWird,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontSize: 13.5 * widget.appFontScale,
                      color: textPrimary,
                    ),
                    items: allWirds
                        .map(
                          (w) => DropdownMenuItem<String>(
                            value: w,
                            child: Text(
                              w,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        _updateConfig(cfg.copyWith(selectedWirdText: v));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: const Color(0xFF0B1220),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => widget.onTriggerPrimarySimulation(
                    title: 'إشعار الورد (مهلة ${cfg.wirdDisplaySeconds}ث)',
                    body: safeWird,
                    isWird: true,
                    durationSeconds: cfg.wirdDisplaySeconds,
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    'محاكاة إشعار الورد الآن',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ==================== رابعاً: التحكم بالأذان + الموعد القادم + صوت الأوديو ====================
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: navyCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'الأذان ومكان الاستماع والمحاكاة',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 16 * widget.appFontScale,
                    color: textPrimary,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: accent,
                  title: Text(
                    'تفعيل الأذان',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      color: textPrimary,
                    ),
                  ),
                  value: _adhanEnabled,
                  onChanged: (v) async {
                    await AdhanNotificationController.setMasterEnabled(v);
                    if (mounted) setState(() => _adhanEnabled = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: accent,
                  title: Text(
                    'تشغيل صوت الأذان من ملف الأوديو',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      color: textPrimary,
                    ),
                  ),
                  value: _adhanAudioEnabled,
                  onChanged: (v) async {
                    await AdhanNotificationController.setAdhanAudioEnabled(v);
                    if (mounted) setState(() => _adhanAudioEnabled = v);
                  },
                ),
                const SizedBox(height: 6),

                // عرض الموعد القادم للصلاة وشكله
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: navyField,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accent.withOpacity(0.45)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: accent.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.mosque_rounded, color: accent),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الموعد القادم: ${nextPrayer.$1}',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5 * widget.appFontScale,
                                color: textPrimary,
                              ),
                            ),
                            Text(
                              'الوقت: ${_formatClock12(nextPrayer.$2)} • ${nextPrayer.$3}',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontSize: 12.5 * widget.appFontScale,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // أزرار الفروض الخمسة
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: AdhanAudioRegistry.fivePrayers.map((p) {
                    final activePrayer = !_disabledPrayers.contains(p);
                    return FilterChip(
                      label: Text(
                        p,
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          color: activePrayer ? navyBg : textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      selected: activePrayer,
                      selectedColor: accent,
                      backgroundColor: navyField,
                      onSelected: (sel) async {
                        await AdhanNotificationController.setPrayerEnabled(
                          p,
                          sel,
                        );
                        final d =
                            await AdhanNotificationController.getDisabledPrayers();
                        if (mounted) setState(() => _disabledPrayers = d);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // مشغل صوت الأوديو + محاكاة تشغيل الأذان
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: navyField,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _playingAdhanAudio
                                ? Icons.graphic_eq_rounded
                                : Icons.audiotrack_rounded,
                            color: accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _playingAdhanAudio
                                  ? 'يشتغل الآن: $_activeAdhanSourceLabel'
                                  : 'ملف الأذان: $_activeAdhanSourceLabel',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontSize: 12 * widget.appFontScale,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _playingAdhanAudio
                                  ? Colors.red.shade700
                                  : accent,
                              foregroundColor: _playingAdhanAudio
                                  ? Colors.white
                                  : const Color(0xFF0B1220),
                            ),
                            onPressed: () =>
                                _toggleAdhanAudioFromAssets(simulateAlert: false),
                            icon: Icon(
                              _playingAdhanAudio
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(_playingAdhanAudio ? 'إيقاف' : 'تشغيل'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: accent,
                          side: BorderSide(color: accent.withOpacity(0.55)),
                        ),
                        onPressed: () =>
                            _toggleAdhanAudioFromAssets(simulateAlert: true),
                        icon: const Icon(Icons.notifications_active_rounded),
                        label: Text(
                          'محاكاة تشغيل الأذان (${nextPrayer.$1})',
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _labeledBox({
    required String label,
    required Color bg,
    required Color borderColor,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: widget.fontFamily,
              fontSize: 11.5 * widget.appFontScale,
              color: const Color(0xFF9FB0C9),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
