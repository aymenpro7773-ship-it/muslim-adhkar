import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/adhan_service.dart';
import '../../services/azkari_hub_service.dart';
import '../../services/notification_service.dart';

class NotificationConfigState {
  final bool notifEnabled;
  final int intervalMinutes; // من 5 دقائق ومضاعفاتها
  final int shapeIndex; // 0..4 (5 أشكال)
  final String placement; // أعلى الشاشة | وسط الشاشة | أسفل الشاشة
  final String colorName; // ذهبي | زمردي | فيروزي | كحلي
  final String iconShapeName; // هلال | نجمة | مسبحة | جرس | مسجد
  final String alertFontFamily; // Cairo | Amiri | Tajawal
  final double notifSizeScale; // من 0.85 إلى 1.15 (1.0 حجم واضح ومناسب)
  final bool notifDecoration; // زخرفة الإشعار

  // إشعار الورد (بدون خيار "لاحقاً" وبإنقاص العدد مع كل نقرة)
  final bool wirdAlertEnabled;
  final TimeOfDay wirdStartTime;
  final TimeOfDay wirdEndTime;
  final int wirdDisplaySeconds;
  final int wirdTargetCount;
  final int wirdRemainingCount;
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
    this.wirdTargetCount = 50,
    this.wirdRemainingCount = 50,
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
    int? wirdTargetCount,
    int? wirdRemainingCount,
    String? selectedWirdText,
    List<String>? customWirds,
  }) {
    final nextTarget = (wirdTargetCount ?? this.wirdTargetCount).clamp(1, 10000);
    final nextRem = (wirdRemainingCount ?? this.wirdRemainingCount)
        .clamp(0, nextTarget);

    return NotificationConfigState(
      notifEnabled: notifEnabled ?? this.notifEnabled,
      intervalMinutes: intervalMinutes ?? this.intervalMinutes,
      shapeIndex: shapeIndex ?? this.shapeIndex,
      placement: placement ?? this.placement,
      colorName: colorName ?? this.colorName,
      iconShapeName: iconShapeName ?? this.iconShapeName,
      alertFontFamily: alertFontFamily ?? this.alertFontFamily,
      notifSizeScale:
          (notifSizeScale ?? this.notifSizeScale).clamp(0.85, 1.15),
      notifDecoration: notifDecoration ?? this.notifDecoration,
      wirdAlertEnabled: wirdAlertEnabled ?? this.wirdAlertEnabled,
      wirdStartTime: wirdStartTime ?? this.wirdStartTime,
      wirdEndTime: wirdEndTime ?? this.wirdEndTime,
      wirdDisplaySeconds: wirdDisplaySeconds ?? this.wirdDisplaySeconds,
      wirdTargetCount: nextTarget,
      wirdRemainingCount: nextRem,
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

  static const List<int> _wirdCountOptions = [
    10,
    33,
    50,
    70,
    100,
    200,
    500,
    1000,
  ];

  static const List<String> _fiveShapes = [
    '1. إشعار عادي واضح بحواف ناعمة',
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

  static const List<String> _adhanAudioCandidates = [
    'audio/adhan.mp3',
    'audio/adhan_makkah.mp3',
    'audio/adhan_madinah.mp3',
    'audio/adhan_afasy.mp3',
    'audio/azan.mp3',
  ];

  final AudioPlayer _adhanAudioPlayer = AudioPlayer();
  StreamSubscription<WirdCountdownState>? _wirdSub;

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
    _loadSavedStateSilently();
    _adhanAudioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingAdhanAudio = false);
    });
    _wirdSub = NotificationService.wirdStateStream.listen((wirdState) {
      if (!mounted) return;
      final synced = widget.config.copyWith(
        wirdTargetCount: wirdState.targetCount,
        wirdRemainingCount: wirdState.remainingCount,
        selectedWirdText: wirdState.text.trim().isNotEmpty
            ? wirdState.text.trim()
            : widget.config.selectedWirdText,
      );
      widget.onConfigChanged(synced);
    });
  }

  @override
  void dispose() {
    _wirdSub?.cancel();
    _adhanAudioPlayer.stop();
    _adhanAudioPlayer.dispose();
    super.dispose();
  }

  double _normalizeAlertScale(double raw) {
    // إذا كان مخزناً بقيمة قديمة مثل 0.55 نرفعه إلى مقياس مريح يبدأ من 0.85
    if (raw < 0.85) {
      final mapped = 0.85 + ((raw - 0.55).clamp(0.0, 0.45) / 0.45) * 0.30;
      return mapped.clamp(0.85, 1.15);
    }
    return raw.clamp(0.85, 1.15);
  }

  IconData _iconForShapeName(String shapeName) {
    switch (shapeName) {
      case 'نجمة':
        return Icons.auto_awesome_rounded;
      case 'مسبحة':
        return Icons.blur_circular_rounded;
      case 'جرس':
        return Icons.notifications_active_rounded;
      case 'مسجد':
        return Icons.mosque_rounded;
      case 'هلال':
      default:
        return Icons.nights_stay_rounded;
    }
  }

  OverlayAnchorPosition _mapPlacementToAnchor(String placement) {
    if (placement == 'أعلى الشاشة') return OverlayAnchorPosition.top;
    if (placement == 'أسفل الشاشة') return OverlayAnchorPosition.bottom;
    return OverlayAnchorPosition.center;
  }

  Future<void> _pushToNotificationService(
    NotificationConfigState state,
  ) async {
    try {
      final currentCfg = await NotificationService.getSettingsConfig();
      final updatedCfg = currentCfg.copyWith(
        generalNotifications: state.notifEnabled,
        periodicNotifications: state.notifEnabled,
        intervalMinutes: state.intervalMinutes.clamp(5, 240),
        stylePreset:
            NotificationStylePreset.values[state.shapeIndex.clamp(0, 4)],
        anchorPosition: _mapPlacementToAnchor(state.placement),
        colorName: state.colorName,
        iconShapeName: state.iconShapeName,
        alertFontFamily: state.alertFontFamily,
        cardScaleFactor: _normalizeAlertScale(state.notifSizeScale),
        showOrnaments: state.notifDecoration,
        wirdNotifications: state.wirdAlertEnabled,
        wirdHour: state.wirdStartTime.hour,
        wirdMinute: state.wirdStartTime.minute,
        wirdTargetCount: state.wirdTargetCount.clamp(1, 10000),
      );
      await NotificationService.saveSettingsConfig(updatedCfg);
    } catch (_) {}
  }

  Future<void> _loadSavedStateSilently() async {
    final prayersMap = await AzkariHubService.loadPrayerTimes();
    final masterAdhan = await AdhanNotificationController.isMasterEnabled();
    final audioAdhan = await AdhanNotificationController.isAdhanAudioEnabled();
    final disabled = await AdhanNotificationController.getDisabledPrayers();

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    NotificationConfigState loaded = widget.config.copyWith(
      notifSizeScale: _normalizeAlertScale(widget.config.notifSizeScale),
    );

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

          final savedTarget =
              ((decoded['wirdTargetCount'] as int?) ?? loaded.wirdTargetCount)
                  .clamp(1, 10000);
          final savedRem = ((decoded['wirdRemainingCount'] as int?) ??
                  savedTarget)
              .clamp(0, savedTarget);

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
            notifSizeScale: _normalizeAlertScale(
              ((decoded['notifSizeScale'] as num?) ?? loaded.notifSizeScale)
                  .toDouble(),
            ),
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
            wirdTargetCount: savedTarget,
            wirdRemainingCount: savedRem,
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
    await _pushToNotificationService(loaded);
  }

  Future<void> _updateConfig(
    NotificationConfigState next, {
    bool syncToService = true,
  }) async {
    final normalized = next.copyWith(
      notifSizeScale: _normalizeAlertScale(next.notifSizeScale),
    );
    widget.onConfigChanged(normalized);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'notifEnabled': normalized.notifEnabled,
        'intervalMinutes': normalized.intervalMinutes,
        'shapeIndex': normalized.shapeIndex,
        'placement': normalized.placement,
        'colorName': normalized.colorName,
        'iconShapeName': normalized.iconShapeName,
        'alertFontFamily': normalized.alertFontFamily,
        'notifSizeScale': normalized.notifSizeScale,
        'notifDecoration': normalized.notifDecoration,
        'wirdAlertEnabled': normalized.wirdAlertEnabled,
        'wirdStartHour': normalized.wirdStartTime.hour,
        'wirdStartMinute': normalized.wirdStartTime.minute,
        'wirdEndHour': normalized.wirdEndTime.hour,
        'wirdEndMinute': normalized.wirdEndTime.minute,
        'wirdDisplaySeconds': normalized.wirdDisplaySeconds,
        'wirdTargetCount': normalized.wirdTargetCount,
        'wirdRemainingCount': normalized.wirdRemainingCount,
        'selectedWirdText': normalized.selectedWirdText,
        'customWirds': normalized.customWirds,
      }),
    );

    if (syncToService) {
      await _pushToNotificationService(normalized);
    }
  }

  Future<void> _onWirdTapDecrement(NotificationConfigState cfg) async {
    final int currentRem = cfg.wirdRemainingCount > 0
        ? cfg.wirdRemainingCount
        : cfg.wirdTargetCount;
    final int nextRem = currentRem > 0 ? currentRem - 1 : 0;

    final nextCfg = cfg.copyWith(wirdRemainingCount: nextRem);
    await _updateConfig(nextCfg, syncToService: false);

    try {
      await NotificationService.decrementWirdOnTap(
        openAlertCard: false,
        updateActiveAlert: true,
      );
    } catch (_) {}
  }

  Future<void> _onResetWirdCount(NotificationConfigState cfg) async {
    final nextCfg = cfg.copyWith(wirdRemainingCount: cfg.wirdTargetCount);
    await _updateConfig(nextCfg, syncToService: false);
    try {
      await NotificationService.resetWirdCountdown();
    } catch (_) {}
  }

  Future<void> _onChangeWirdTarget(
    NotificationConfigState cfg,
    int newTarget,
  ) async {
    final clampedTarget = newTarget.clamp(1, 10000);
    final nextCfg = cfg.copyWith(
      wirdTargetCount: clampedTarget,
      wirdRemainingCount: clampedTarget,
    );
    await _updateConfig(nextCfg, syncToService: true);
  }

  Future<void> _onTapDismissRegularNotification() async {
    try {
      NotificationService.dismissCurrentAlert();
      await NotificationService.hideOverlayCard();
    } catch (_) {}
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

  Future<void> _stopAdhanImmediately() async {
    try {
      await _adhanAudioPlayer.stop();
    } catch (_) {}
    try {
      await AdhanNotificationController.stopAdhanAudio();
    } catch (_) {}
    if (mounted) {
      setState(() => _playingAdhanAudio = false);
    }
  }

  Future<void> _toggleAdhanAudioFromAssets({bool simulateAlert = false}) async {
    if (_playingAdhanAudio && !simulateAlert) {
      await _stopAdhanImmediately();
      return;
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
    const navyBg = Color(0xFF0E1626);
    const navyCard = Color(0xFF162136);
    const navyField = Color(0xFF1D2B45);
    const textPrimary = Color(0xFFFFFFFF);
    const textSecondary = Color(0xFFB8C7DE);

    final cfg = widget.config;
    // مقياس خاص بالإشعار فقط دون تغيير حجم واجهة التطبيق
    final alertScale = _normalizeAlertScale(cfg.notifSizeScale);
    final uiScale = widget.appFontScale;
    final selectedIcon = _iconForShapeName(cfg.iconShapeName);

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
          if (_playingAdhanAudio) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade900.withOpacity(0.9),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.redAccent.withOpacity(0.7)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.volume_up_rounded, color: Colors.white),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'الأذان قيد التشغيل الآن',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontWeight: FontWeight.bold,
                        fontSize: 14 * uiScale,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.red.shade900,
                    ),
                    onPressed: _stopAdhanImmediately,
                    icon: const Icon(Icons.stop_rounded),
                    label: Text(
                      'إيقاف الأذان',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ==================== معاينة حية متناسقة مع الأيقونة والحجم والخط ====================
          Container(
            padding: EdgeInsets.all(14 * alertScale),
            decoration: BoxDecoration(
              color: navyCard,
              borderRadius: BorderRadius.circular(20 * alertScale),
              border: Border.all(
                color: accent.withOpacity(0.75),
                width: cfg.notifDecoration ? 2.0 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38 * alertScale,
                      height: 38 * alertScale,
                      decoration: BoxDecoration(
                        color: accent.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(12 * alertScale),
                        border: Border.all(color: accent.withOpacity(0.5)),
                      ),
                      child: Icon(
                        selectedIcon,
                        color: accent,
                        size: 22 * alertScale,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'بطاقة الذكر (${cfg.iconShapeName}) • ${(alertScale * 100).round()}% • ${cfg.placement}',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize: 13 * alertScale,
                          color: accent,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _onTapDismissRegularNotification,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          color: textSecondary,
                          size: 20 * alertScale,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10 * alertScale),
                InkWell(
                  onTap: _onTapDismissRegularNotification,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 14 * alertScale,
                      vertical: 14 * alertScale,
                    ),
                    decoration: BoxDecoration(
                      color: navyField,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          selectedIcon,
                          color: accent,
                          size: 24 * alertScale,
                        ),
                        SizedBox(width: 10 * alertScale),
                        Expanded(
                          child: Text(
                            safeWird,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: cfg.alertFontFamily,
                              fontWeight: FontWeight.w700,
                              fontSize: 16.5 * alertScale,
                              height: 1.65,
                              color: textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ==================== إعدادات الإشعار ====================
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
                      fontSize: 15 * uiScale,
                      color: textPrimary,
                    ),
                  ),
                  value: cfg.notifEnabled,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(notifEnabled: v)),
                ),
                const SizedBox(height: 8),

                _labeledBox(
                  label: 'الوقت / التكرار (من 5 دقائق ومضاعفاتها)',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  fontScale: uiScale,
                  child: DropdownButton<int>(
                    value: safeInterval,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * uiScale,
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

                _labeledBox(
                  label: 'شكل الإشعار (5 أشكال)',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  fontScale: uiScale,
                  child: DropdownButton<int>(
                    value: cfg.shapeIndex.clamp(0, 4),
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * uiScale,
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

                _labeledBox(
                  label: 'مكان ظهور الإشعار',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  fontScale: uiScale,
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
                      fontSize: 14 * uiScale,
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

                _labeledBox(
                  label: 'لون الإشعار',
                  bg: navyField,
                  borderColor: accent.withOpacity(0.75),
                  fontScale: uiScale,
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
                      fontSize: 14 * uiScale,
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

                Row(
                  children: [
                    Expanded(
                      child: _labeledBox(
                        label: 'شكل الأيقونة',
                        bg: navyField,
                        borderColor: Colors.white.withOpacity(0.14),
                        fontScale: uiScale,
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
                            fontSize: 13 * uiScale,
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
                        fontScale: uiScale,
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
                            fontSize: 13 * uiScale,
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
                      fontSize: 14 * uiScale,
                      color: textPrimary,
                    ),
                  ),
                  value: cfg.notifDecoration,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(notifDecoration: v)),
                ),

                Text(
                  'حجم الإشعار والخط والأيقونة: ${(alertScale * 100).round()}% (85% مناسب - 115% كبير)',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5 * uiScale,
                    color: textPrimary,
                  ),
                ),
                Slider(
                  activeColor: accent,
                  inactiveColor: Colors.white.withOpacity(0.16),
                  value: alertScale,
                  min: 0.85,
                  max: 1.15,
                  divisions: 6,
                  onChanged: (v) => _updateConfig(
                    cfg.copyWith(notifSizeScale: v.clamp(0.85, 1.15)),
                  ),
                ),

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
                    title: 'ذكر أذكاري',
                    body: safeWird,
                    isWird: false,
                    durationSeconds: cfg.wirdDisplaySeconds,
                  ),
                  icon: Icon(selectedIcon, color: accent),
                  label: Text(
                    'محاكاة ظهور الإشعار',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5 * uiScale,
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
                      fontSize: 14 * uiScale,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ==================== إشعار الورد ====================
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
                  'إشعار الورد (يتنقص العدد بكل نقرة)',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15 * uiScale,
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
                      fontSize: 13.5 * uiScale,
                      color: textPrimary,
                    ),
                  ),
                  value: cfg.wirdAlertEnabled,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(wirdAlertEnabled: v)),
                ),
                const SizedBox(height: 6),

                _labeledBox(
                  label: 'العدد المختار للورد',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  fontScale: uiScale,
                  child: DropdownButton<int>(
                    value: _wirdCountOptions.contains(cfg.wirdTargetCount)
                        ? cfg.wirdTargetCount
                        : _wirdCountOptions[2],
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * uiScale,
                      color: textPrimary,
                    ),
                    items: _wirdCountOptions
                        .map(
                          (cnt) => DropdownMenuItem<int>(
                            value: cnt,
                            child: Text('$cnt مرة'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        _onChangeWirdTarget(cfg, v);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: navyField,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accent.withOpacity(0.45)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'المتبقي في الورد: ${cfg.wirdRemainingCount} / ${cfg.wirdTargetCount}',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontWeight: FontWeight.bold,
                                fontSize: 15 * uiScale,
                                color: textPrimary,
                              ),
                            ),
                            Text(
                              'انقر لإنقاص العدد بمقدار 1 فقط',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontSize: 12 * uiScale,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: const Color(0xFF0B1220),
                        ),
                        onPressed: () => _onWirdTapDecrement(cfg),
                        child: Text(
                          'تسبيح (-1)',
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'إعادة ضبط العدد',
                        onPressed: () => _onResetWirdCount(cfg),
                        icon: Icon(Icons.refresh_rounded, color: accent),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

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

                Text(
                  'مهلة بقاء الورد عند ظهوره: ${cfg.wirdDisplaySeconds} ثانية',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 13 * uiScale,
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

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'اختر ورد اليوم أو أضف ورداً من عندك:',
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontWeight: FontWeight.bold,
                        fontSize: 12.5 * uiScale,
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
                  fontScale: uiScale,
                  child: DropdownButton<String>(
                    value: safeWird,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontSize: 13 * uiScale,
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
                    title:
                        'الورد • متبقي ${cfg.wirdRemainingCount} من ${cfg.wirdTargetCount}',
                    body: safeWird,
                    isWird: true,
                    durationSeconds: cfg.wirdDisplaySeconds,
                  ),
                  icon: Icon(selectedIcon),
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

          // ==================== التحكم بالأذان ====================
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
                    fontSize: 15 * uiScale,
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
                                fontSize: 14 * uiScale,
                                color: textPrimary,
                              ),
                            ),
                            Text(
                              'الوقت: ${_formatClock12(nextPrayer.$2)} • ${nextPrayer.$3}',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontSize: 12 * uiScale,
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
                                fontSize: 12 * uiScale,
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
    required double fontScale,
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
              fontSize: 11.5 * fontScale,
              color: const Color(0xFFB8C7DE),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
