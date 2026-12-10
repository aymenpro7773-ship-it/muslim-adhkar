import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/adhan_service.dart';
import '../../services/azkari_hub_service.dart';
import '../../services/notification_service.dart';

class NotificationConfigState {
  final bool notifEnabled;
  final int intervalMinutes; // من 5 دقائق ومضاعفاتها
  final int shapeIndex; // 0: دائري | 1: أسطواني | 2: أيقونة مربعة | 3: منسدل | 4: ينزل بخيط
  final String placement; // أعلى الشاشة | وسط الشاشة | أسفل الشاشة
  final String sidePlacement; // يمين | وسط | يسار
  final String colorName; // لون الحواف الحالي: ذهبي | زمردي | فيروزي | كحلي
  final int templateColorValue; // لون القالب
  final int textColorValue; // لون الخط
  final String iconShapeName; // هلال | نجمة | مسبحة | جرس | مسجد
  final String alertFontFamily; // Amiri | Cairo | Tajawal | Scheherazade New
  final double notifSizeScale; // يبدأ بمقاس مقبول (0.72) حتى 1.0
  final bool notifDecoration; // زخرفة الإشعار
  final bool wordByWordHighlight; // تلوين الكلمات كلمة بكلمة أثناء القراءة

  // إشعار الورد (يتناقص مع كل نقرة وينتقل للتالي عند الانتهاء)
  final bool wirdAlertEnabled;
  final TimeOfDay wirdStartTime;
  final TimeOfDay wirdEndTime;
  final int wirdDisplaySeconds;
  final int wirdTargetCount;
  final int wirdRemainingCount;
  final String selectedWirdText;
  final List<String> orderedWirds;
  final List<String> customWirds;

  const NotificationConfigState({
    this.notifEnabled = true,
    this.intervalMinutes = 15,
    this.shapeIndex = 1,
    this.placement = 'أعلى الشاشة',
    this.sidePlacement = 'وسط',
    this.colorName = 'ذهبي',
    this.templateColorValue = 0xFF162136,
    this.textColorValue = 0xFFF3F6FB,
    this.iconShapeName = 'هلال',
    this.alertFontFamily = 'Amiri',
    this.notifSizeScale = 0.72,
    this.notifDecoration = true,
    this.wordByWordHighlight = true,
    this.wirdAlertEnabled = true,
    this.wirdStartTime = const TimeOfDay(hour: 6, minute: 0),
    this.wirdEndTime = const TimeOfDay(hour: 23, minute: 0),
    this.wirdDisplaySeconds = 12,
    this.wirdTargetCount = 50,
    this.wirdRemainingCount = 50,
    this.selectedWirdText =
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    this.orderedWirds = const [],
    this.customWirds = const [],
  });

  NotificationConfigState copyWith({
    bool? notifEnabled,
    int? intervalMinutes,
    int? shapeIndex,
    String? placement,
    String? sidePlacement,
    String? colorName,
    int? templateColorValue,
    int? textColorValue,
    String? iconShapeName,
    String? alertFontFamily,
    double? notifSizeScale,
    bool? notifDecoration,
    bool? wordByWordHighlight,
    bool? wirdAlertEnabled,
    TimeOfDay? wirdStartTime,
    TimeOfDay? wirdEndTime,
    int? wirdDisplaySeconds,
    int? wirdTargetCount,
    int? wirdRemainingCount,
    String? selectedWirdText,
    List<String>? orderedWirds,
    List<String>? customWirds,
  }) {
    final nextTarget =
        (wirdTargetCount ?? this.wirdTargetCount).clamp(1, 10000);
    final nextRem =
        (wirdRemainingCount ?? this.wirdRemainingCount).clamp(0, nextTarget);

    return NotificationConfigState(
      notifEnabled: notifEnabled ?? this.notifEnabled,
      intervalMinutes:
          (intervalMinutes ?? this.intervalMinutes).clamp(5, 240),
      shapeIndex: (shapeIndex ?? this.shapeIndex).clamp(0, 4),
      placement: placement ?? this.placement,
      sidePlacement: sidePlacement ?? this.sidePlacement,
      colorName: colorName ?? this.colorName,
      templateColorValue: templateColorValue ?? this.templateColorValue,
      textColorValue: textColorValue ?? this.textColorValue,
      iconShapeName: iconShapeName ?? this.iconShapeName,
      alertFontFamily: alertFontFamily ?? this.alertFontFamily,
      notifSizeScale:
          (notifSizeScale ?? this.notifSizeScale).clamp(0.70, 1.0),
      notifDecoration: notifDecoration ?? this.notifDecoration,
      wordByWordHighlight: wordByWordHighlight ?? this.wordByWordHighlight,
      wirdAlertEnabled: wirdAlertEnabled ?? this.wirdAlertEnabled,
      wirdStartTime: wirdStartTime ?? this.wirdStartTime,
      wirdEndTime: wirdEndTime ?? this.wirdEndTime,
      wirdDisplaySeconds:
          (wirdDisplaySeconds ?? this.wirdDisplaySeconds).clamp(5, 60),
      wirdTargetCount: nextTarget,
      wirdRemainingCount: nextRem,
      selectedWirdText: selectedWirdText ?? this.selectedWirdText,
      orderedWirds: orderedWirds ?? this.orderedWirds,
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
  static const MethodChannel _adhanChannel =
      MethodChannel('muslim_adhkar/adhan_channel');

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
    '1. دائري',
    '2. أسطواني',
    '3. أيقونة مربعة',
    '4. إشعار منسدل',
    '5. إشعار جميل ينزل بخيط',
  ];

  static const List<String> _colorOptions = [
    'ذهبي',
    'زمردي',
    'فيروزي',
    'كحلي',
  ];

  static const List<(String label, int color)> _paletteColorChoices = [
    ('كحلي داكن', 0xFF162136),
    ('زمردي داكن', 0xFF0F2A22),
    ('عنابي دافئ', 0xFF2A141D),
    ('أبيض ناصع', 0xFFFFFFFF),
    ('كريمي هادئ', 0xFFFAF5E6),
  ];

  static const List<(String label, int color)> _textColorChoices = [
    ('أبيض نقي', 0xFFF3F6FB),
    ('أحمر قانٍ', 0xFFEF4444),
    ('ذهبي فاتح', 0xFFFACC15),
    ('فيروزي مشرق', 0xFF2DD4BF),
    ('داكن واضح', 0xFF102A27),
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

  static const List<String> _sideOptions = [
    'يمين',
    'وسط',
    'يسار',
  ];

  static const List<String> _alertFontOptions = [
    'Amiri',
    'Cairo',
    'Tajawal',
    'Scheherazade New',
  ];

  static const String _fridaySalawatWird =
      'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ وَعَلَى آلِهِ وَصَحْبِهِ أَجْمَعِينَ';

  static const List<String> _dailyWirdChoices = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    _fridaySalawatWird,
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ',
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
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
  Timer? _wordHighlightTimer;
  int _activeWordIndex = 0;

  bool _adhanEnabled = true;
  bool _adhanAudioEnabled = true;
  bool _playingAdhanAudio = false;
  String _activeAdhanSourceLabel = 'audio/adhan.mp3';
  Set<String> _disabledPrayers = <String>{};
  Map<String, TimeOfDay> _prayers =
      Map<String, TimeOfDay>.from(AzkariHubService.defaultPrayerTimesForToday());

  bool get _isFriday => DateTime.now().weekday == DateTime.friday;

  @override
  void initState() {
    super.initState();
    _loadSavedStateSilently();
    _startWordHighlightTicker();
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

  void _startWordHighlightTicker() {
    _wordHighlightTimer?.cancel();
    _wordHighlightTimer = Timer.periodic(const Duration(milliseconds: 450), (_) {
      if (!mounted || !widget.config.wordByWordHighlight) return;
      setState(() {
        _activeWordIndex = (_activeWordIndex + 1) % 50;
      });
    });
  }

  @override
  void dispose() {
    _wordHighlightTimer?.cancel();
    _wirdSub?.cancel();
    _adhanAudioPlayer.stop();
    _adhanAudioPlayer.dispose();
    super.dispose();
  }

  List<String> _buildOrderedWirdList(NotificationConfigState cfg) {
    final combined = <String>[];
    final seen = <String>{};

    void addIfUnique(String raw) {
      final clean = raw.trim();
      if (clean.isNotEmpty && seen.add(clean)) {
        combined.add(clean);
      }
    }

    for (final w in cfg.orderedWirds) {
      addIfUnique(w);
    }
    for (final w in _dailyWirdChoices) {
      addIfUnique(w);
    }
    for (final w in cfg.customWirds) {
      addIfUnique(w);
    }
    return combined;
  }

  OverlayAnchorPosition _mapPlacementToAnchor(String placement) {
    if (placement == 'أعلى الشاشة') return OverlayAnchorPosition.top;
    if (placement == 'أسفل الشاشة') return OverlayAnchorPosition.bottom;
    return OverlayAnchorPosition.center;
  }

  OverlaySideAlignment _mapSideToAlignment(String side) {
    if (side == 'يمين') return OverlaySideAlignment.right;
    if (side == 'يسار') return OverlaySideAlignment.left;
    return OverlaySideAlignment.center;
  }

  Future<void> _syncAdhanStateToNative({
    required bool masterEnabled,
    required bool audioEnabled,
    required Set<String> disabledPrayers,
  }) async {
    try {
      await _adhanChannel.invokeMethod<void>('syncAdhanSettings', {
        'masterEnabled': masterEnabled,
        'audioEnabled': audioEnabled,
        'disabledPrayers': disabledPrayers.toList(),
      });
    } catch (_) {}
  }

  Future<void> _pushToNotificationService(
    NotificationConfigState state,
  ) async {
    try {
      final orderedList = _buildOrderedWirdList(state);
      final currentCfg = await NotificationService.getSettingsConfig();
      final updatedCfg = currentCfg.copyWith(
        generalNotifications: state.notifEnabled,
        periodicNotifications: state.notifEnabled,
        intervalMinutes: state.intervalMinutes.clamp(5, 240),
        stylePreset:
            NotificationStylePreset.values[state.shapeIndex.clamp(0, 4)],
        anchorPosition: _mapPlacementToAnchor(state.placement),
        sideAlignment: _mapSideToAlignment(state.sidePlacement),
        colorName: state.colorName,
        customSurfaceStartColor: state.templateColorValue,
        customSurfaceEndColor: state.templateColorValue,
        customTextColor: state.textColorValue,
        iconShapeName: state.iconShapeName,
        alertFontFamily: state.alertFontFamily,
        cardScaleFactor: state.notifSizeScale.clamp(0.70, 1.0),
        showOrnaments: state.notifDecoration,
        wordByWordHighlight: state.wordByWordHighlight,
        wirdNotifications: state.wirdAlertEnabled,
        wirdHour: state.wirdStartTime.hour,
        wirdMinute: state.wirdStartTime.minute,
        wirdTargetCount: state.wirdTargetCount.clamp(1, 10000),
      );
      await NotificationService.saveSettingsConfig(updatedCfg);
      await NotificationService.syncWirdConfiguration(
        wirdText: state.selectedWirdText,
        targetCount: state.wirdTargetCount,
        remainingCount: state.wirdRemainingCount,
        orderedWirds: orderedList,
        displaySeconds: state.wirdDisplaySeconds,
        shapeIndex: state.shapeIndex,
        placement: state.placement,
        sidePlacement: state.sidePlacement,
        colorName: state.colorName,
        templateColorValue: state.templateColorValue,
        textColorValue: state.textColorValue,
        iconShapeName: state.iconShapeName,
        alertFontFamily: state.alertFontFamily,
        notifSizeScale: state.notifSizeScale,
        notifDecoration: state.notifDecoration,
        wordByWordHighlight: state.wordByWordHighlight,
      );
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
      notifSizeScale: widget.config.notifSizeScale.clamp(0.70, 1.0),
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

          final orderedList = (decoded['orderedWirds'] is List)
              ? (decoded['orderedWirds'] as List)
                  .map((e) => e.toString().trim())
                  .where((e) => e.isNotEmpty)
                  .toList()
              : loaded.orderedWirds;

          final savedTarget =
              ((decoded['wirdTargetCount'] as int?) ?? loaded.wirdTargetCount)
                  .clamp(1, 10000);
          final savedRem =
              ((decoded['wirdRemainingCount'] as int?) ?? savedTarget)
                  .clamp(0, savedTarget);

          loaded = loaded.copyWith(
            notifEnabled:
                (decoded['notifEnabled'] as bool?) ?? loaded.notifEnabled,
            intervalMinutes:
                (decoded['intervalMinutes'] as int?) ?? loaded.intervalMinutes,
            shapeIndex: ((decoded['shapeIndex'] as int?) ?? loaded.shapeIndex)
                .clamp(0, 4),
            placement: (decoded['placement'] as String?) ?? loaded.placement,
            sidePlacement:
                (decoded['sidePlacement'] as String?) ?? loaded.sidePlacement,
            colorName: (decoded['colorName'] as String?) ?? loaded.colorName,
            templateColorValue: (decoded['templateColorValue'] as int?) ??
                loaded.templateColorValue,
            textColorValue:
                (decoded['textColorValue'] as int?) ?? loaded.textColorValue,
            iconShapeName:
                (decoded['iconShapeName'] as String?) ?? loaded.iconShapeName,
            alertFontFamily: (decoded['alertFontFamily'] as String?) ??
                loaded.alertFontFamily,
            notifSizeScale: (((decoded['notifSizeScale'] as num?) ??
                        loaded.notifSizeScale)
                    .toDouble())
                .clamp(0.70, 1.0),
            notifDecoration: (decoded['notifDecoration'] as bool?) ??
                loaded.notifDecoration,
            wordByWordHighlight: (decoded['wordByWordHighlight'] as bool?) ??
                loaded.wordByWordHighlight,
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
            orderedWirds: orderedList,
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
    await _syncAdhanStateToNative(
      masterEnabled: masterAdhan,
      audioEnabled: audioAdhan,
      disabledPrayers: disabled,
    );
    await _pushToNotificationService(loaded);
  }

  Future<void> _updateConfig(
    NotificationConfigState next, {
    bool syncToService = true,
  }) async {
    final normalized = next.copyWith(
      notifSizeScale: next.notifSizeScale.clamp(0.70, 1.0),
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
        'sidePlacement': normalized.sidePlacement,
        'colorName': normalized.colorName,
        'templateColorValue': normalized.templateColorValue,
        'textColorValue': normalized.textColorValue,
        'iconShapeName': normalized.iconShapeName,
        'alertFontFamily': normalized.alertFontFamily,
        'notifSizeScale': normalized.notifSizeScale,
        'notifDecoration': normalized.notifDecoration,
        'wordByWordHighlight': normalized.wordByWordHighlight,
        'wirdAlertEnabled': normalized.wirdAlertEnabled,
        'wirdStartHour': normalized.wirdStartTime.hour,
        'wirdStartMinute': normalized.wirdStartTime.minute,
        'wirdEndHour': normalized.wirdEndTime.hour,
        'wirdEndMinute': normalized.wirdEndTime.minute,
        'wirdDisplaySeconds': normalized.wirdDisplaySeconds,
        'wirdTargetCount': normalized.wirdTargetCount,
        'wirdRemainingCount': normalized.wirdRemainingCount,
        'selectedWirdText': normalized.selectedWirdText,
        'orderedWirds': normalized.orderedWirds,
        'customWirds': normalized.customWirds,
      }),
    );

    if (syncToService) {
      await _pushToNotificationService(normalized);
    }
  }

  Future<void> _onWirdTapDecrement(NotificationConfigState cfg) async {
    final orderedWirds = _buildOrderedWirdList(cfg);
    final int currentRem = cfg.wirdRemainingCount > 0
        ? cfg.wirdRemainingCount
        : cfg.wirdTargetCount;

    NotificationConfigState nextCfg;
    if (currentRem > 1) {
      nextCfg = cfg.copyWith(wirdRemainingCount: currentRem - 1);
    } else {
      final currentIdx = orderedWirds.indexOf(cfg.selectedWirdText);
      final nextIdx =
          orderedWirds.isNotEmpty ? (currentIdx + 1) % orderedWirds.length : 0;
      final nextText =
          orderedWirds.isNotEmpty ? orderedWirds[nextIdx] : cfg.selectedWirdText;
      nextCfg = cfg.copyWith(
        selectedWirdText: nextText,
        wirdRemainingCount: cfg.wirdTargetCount,
      );
    }

    await _updateConfig(nextCfg, syncToService: true);

    try {
      await NotificationService.decrementWirdOnTap(
        openAlertCard: false,
        updateActiveAlert: true,
      );
    } catch (_) {}
  }

  Future<void> _onResetWirdCount(NotificationConfigState cfg) async {
    final nextCfg = cfg.copyWith(wirdRemainingCount: cfg.wirdTargetCount);
    await _updateConfig(nextCfg, syncToService: true);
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

  Future<void> _scheduleWirdLater(
    NotificationConfigState cfg, {
    required int minutes,
  }) async {
    await NotificationService.snoozeWirdReminder(minutes: minutes);
    if (!mounted) return;
    final label = minutes == 60 ? 'ساعة' : 'نصف ساعة';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم تأجيل الورد ليظهر بعد $label')),
    );
  }

  Future<void> _moveWirdInOrder(
    NotificationConfigState cfg,
    String wirdText, {
    required bool moveUp,
  }) async {
    final list = List<String>.from(_buildOrderedWirdList(cfg));
    final idx = list.indexOf(wirdText);
    if (idx < 0) return;
    final targetIdx = moveUp ? idx - 1 : idx + 1;
    if (targetIdx < 0 || targetIdx >= list.length) return;
    final item = list.removeAt(idx);
    list.insert(targetIdx, item);
    await _updateConfig(cfg.copyWith(orderedWirds: list), syncToService: true);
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

    final updatedCustom = List<String>.from(widget.config.customWirds);
    if (!updatedCustom.contains(clean)) {
      updatedCustom.add(clean);
    }

    final updatedOrdered =
        List<String>.from(_buildOrderedWirdList(widget.config));
    if (!updatedOrdered.contains(clean)) {
      updatedOrdered.add(clean);
    }

    await _updateConfig(
      widget.config.copyWith(
        customWirds: updatedCustom,
        orderedWirds: updatedOrdered,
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

  IconData _iconForShapeName(String name) {
    switch (name) {
      case 'نجمة':
        return Icons.star_rounded;
      case 'مسبحة':
        return Icons.blur_circular_rounded;
      case 'جرس':
        return Icons.notifications_active_rounded;
      case 'مسجد':
        return Icons.mosque_rounded;
      case 'هلال':
      default:
        return Icons.nightlight_round;
    }
  }

  Color _borderColorForName(String name) {
    switch (name) {
      case 'زمردي':
        return const Color(0xFF10B981);
      case 'فيروزي':
        return const Color(0xFF14B8A6);
      case 'كحلي':
        return const Color(0xFF3B82F6);
      case 'ذهبي':
      default:
        return const Color(0xFFF5B014);
    }
  }

  Widget _buildWordByWordText({
    required String text,
    required NotificationConfigState cfg,
    required double fontSize,
  }) {
    final baseColor = Color(cfg.textColorValue);
    if (!cfg.wordByWordHighlight) {
      return Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: cfg.alertFontFamily,
          fontSize: fontSize,
          height: 1.55,
          color: baseColor,
        ),
      );
    }

    final words =
        text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) {
      return const SizedBox.shrink();
    }
    final currentIdx = _activeWordIndex % words.length;

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 5,
      runSpacing: 4,
      children: List.generate(words.length, (i) {
        final isHighlighted = i == currentIdx;
        return Text(
          words[i],
          style: TextStyle(
            fontFamily: cfg.alertFontFamily,
            fontSize: fontSize,
            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
            height: 1.5,
            color: isHighlighted ? const Color(0xFFEF4444) : baseColor,
          ),
        );
      }),
    );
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
    const navyBg = Color(0xFF0E1626);
    const navyCard = Color(0xFF162136);
    const navyField = Color(0xFF1D2B45);
    const textPrimary = Color(0xFFF3F6FB);
    const textSecondary = Color(0xFF9FB0C9);

    final cfg = widget.config;
    final clampedScale = cfg.notifSizeScale.clamp(0.70, 1.0);
    // يكبر الإشعار والأيقونة والخط والقالب فقط دون تكبير كامل الصفحة
    final alertScale = clampedScale / 0.72;
    final alertFontSize = (14.5 * alertScale).clamp(13.0, 22.0);
    final alertIconSize = (20.0 * alertScale).clamp(18.0, 30.0);

    final borderAccent = _borderColorForName(cfg.colorName);
    final templateBg = Color(cfg.templateColorValue);
    final isLightTemplate = templateBg.computeLuminance() > 0.5;
    final cardSecondaryText =
        isLightTemplate ? const Color(0xFF475569) : textSecondary;

    final safeInterval = _minuteMultiples.contains(cfg.intervalMinutes)
        ? cfg.intervalMinutes
        : 15;

    final allWirds = _buildOrderedWirdList(cfg);
    final safeWird = allWirds.contains(cfg.selectedWirdText)
        ? cfg.selectedWirdText
        : allWirds.first;

    final nextPrayer = _nextPrayerInfo();

    final radiusForShape = cfg.shapeIndex == 0
        ? BorderRadius.circular(999)
        : cfg.shapeIndex == 1
            ? BorderRadius.circular(28)
            : cfg.shapeIndex == 2
                ? BorderRadius.circular(10)
                : cfg.shapeIndex == 3
                    ? const BorderRadius.vertical(bottom: Radius.circular(22))
                    : BorderRadius.circular(20);

    return Container(
      color: navyBg,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          // ==================== معاينة شكل الإشعار والورد ====================
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: navyCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (cfg.shapeIndex == 4)
                  Center(
                    child: Container(
                      width: 2,
                      height: 18,
                      color: borderAccent,
                    ),
                  ),
                Container(
                  padding: EdgeInsets.all(12 * alertScale.clamp(0.9, 1.35)),
                  decoration: BoxDecoration(
                    color: templateBg,
                    borderRadius: radiusForShape,
                    border: Border.all(
                      color: borderAccent,
                      width: cfg.notifDecoration ? 2.0 : 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _iconForShapeName(cfg.iconShapeName),
                            color: borderAccent,
                            size: alertIconSize,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${_fiveShapes[cfg.shapeIndex.clamp(0, 4)]} • ${cfg.placement} (${cfg.sidePlacement})',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontWeight: FontWeight.bold,
                                fontSize: 12 * widget.appFontScale,
                                color: borderAccent,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: _onTapDismissRegularNotification,
                            child: Icon(
                              Icons.close_rounded,
                              color: cardSecondaryText,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _onTapDismissRegularNotification,
                        child: _buildWordByWordText(
                          text: safeWird,
                          cfg: cfg,
                          fontSize: alertFontSize,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ==================== تفعيل الإشعار وإعداداته ====================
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
                  activeColor: borderAccent,
                  title: Text(
                    'تفعيل الإشعار',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 15 * widget.appFontScale,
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
                  fontScale: widget.appFontScale,
                  child: DropdownButton<int>(
                    value: safeInterval,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * widget.appFontScale,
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
                  label: 'شكل الإشعار (من ملف الأذكار)',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  fontScale: widget.appFontScale,
                  child: DropdownButton<int>(
                    value: cfg.shapeIndex.clamp(0, 4),
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * widget.appFontScale,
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

                Row(
                  children: [
                    Expanded(
                      child: _labeledBox(
                        label: 'مكان الظهور',
                        bg: navyField,
                        borderColor: Colors.white.withOpacity(0.14),
                        fontScale: widget.appFontScale,
                        child: DropdownButton<String>(
                          value: _placementOptions.contains(cfg.placement)
                              ? cfg.placement
                              : _placementOptions.first,
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          dropdownColor: navyField,
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5 * widget.appFontScale,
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
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _labeledBox(
                        label: 'الجانب',
                        bg: navyField,
                        borderColor: Colors.white.withOpacity(0.14),
                        fontScale: widget.appFontScale,
                        child: DropdownButton<String>(
                          value: _sideOptions.contains(cfg.sidePlacement)
                              ? cfg.sidePlacement
                              : _sideOptions[1],
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          dropdownColor: navyField,
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5 * widget.appFontScale,
                            color: textPrimary,
                          ),
                          items: _sideOptions
                              .map(
                                (s) => DropdownMenuItem<String>(
                                  value: s,
                                  child: Text(s),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              _updateConfig(cfg.copyWith(sidePlacement: v));
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                _labeledBox(
                  label: 'لون الحواف',
                  bg: navyField,
                  borderColor: borderAccent.withOpacity(0.75),
                  fontScale: widget.appFontScale,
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
                      fontSize: 14 * widget.appFontScale,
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
                        label: 'لون القالب',
                        bg: navyField,
                        borderColor: Colors.white.withOpacity(0.14),
                        fontScale: widget.appFontScale,
                        child: DropdownButton<int>(
                          value: _paletteColorChoices
                                  .any((e) => e.$2 == cfg.templateColorValue)
                              ? cfg.templateColorValue
                              : _paletteColorChoices.first.$2,
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          dropdownColor: navyField,
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                            fontSize: 13 * widget.appFontScale,
                            color: textPrimary,
                          ),
                          items: _paletteColorChoices
                              .map(
                                (item) => DropdownMenuItem<int>(
                                  value: item.$2,
                                  child: Text(item.$1),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              _updateConfig(
                                cfg.copyWith(templateColorValue: v),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _labeledBox(
                        label: 'لون الخط',
                        bg: navyField,
                        borderColor: Colors.white.withOpacity(0.14),
                        fontScale: widget.appFontScale,
                        child: DropdownButton<int>(
                          value: _textColorChoices
                                  .any((e) => e.$2 == cfg.textColorValue)
                              ? cfg.textColorValue
                              : _textColorChoices.first.$2,
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          dropdownColor: navyField,
                          style: TextStyle(
                            fontFamily: widget.fontFamily,
                            fontWeight: FontWeight.bold,
                            fontSize: 13 * widget.appFontScale,
                            color: textPrimary,
                          ),
                          items: _textColorChoices
                              .map(
                                (item) => DropdownMenuItem<int>(
                                  value: item.$2,
                                  child: Text(item.$1),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              _updateConfig(cfg.copyWith(textColorValue: v));
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _labeledBox(
                        label: 'شكل الأيقونة',
                        bg: navyField,
                        borderColor: Colors.white.withOpacity(0.14),
                        fontScale: widget.appFontScale,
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
                            fontSize: 13 * widget.appFontScale,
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
                        fontScale: widget.appFontScale,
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
                            fontSize: 13 * widget.appFontScale,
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
                  activeColor: borderAccent,
                  title: Text(
                    'زخرفة الإشعار',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * widget.appFontScale,
                      color: textPrimary,
                    ),
                  ),
                  value: cfg.notifDecoration,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(notifDecoration: v)),
                ),

                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: const Color(0xFFEF4444),
                  title: Text(
                    'تلوين الكلمات كلمة بكلمة أثناء القراءة',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5 * widget.appFontScale,
                      color: textPrimary,
                    ),
                  ),
                  value: cfg.wordByWordHighlight,
                  onChanged: (v) =>
                      _updateConfig(cfg.copyWith(wordByWordHighlight: v)),
                ),

                Text(
                  'حجم الإشعار والأيقونة والخط والقالب: ${(clampedScale * 100).round()}%',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5 * widget.appFontScale,
                    color: textPrimary,
                  ),
                ),
                Slider(
                  activeColor: borderAccent,
                  inactiveColor: Colors.white.withOpacity(0.16),
                  value: clampedScale,
                  min: 0.70,
                  max: 1.0,
                  onChanged: (v) => _updateConfig(
                    cfg.copyWith(notifSizeScale: v.clamp(0.70, 1.0)),
                  ),
                ),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: navyField,
                    foregroundColor: textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                      side: BorderSide(color: borderAccent.withOpacity(0.45)),
                    ),
                  ),
                  onPressed: () => widget.onTriggerPrimarySimulation(
                    title: 'إشعار أذكاري • كل $safeInterval دقيقة',
                    body: safeWird,
                    isWird: false,
                    durationSeconds: cfg.wirdDisplaySeconds,
                  ),
                  icon: Icon(Icons.remove_red_eye_rounded, color: borderAccent),
                  label: Text(
                    'محاكاة ظهور الإشعار',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5 * widget.appFontScale,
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
                  icon: Icon(Icons.layers_rounded, color: borderAccent),
                  label: Text(
                    'صلاحية الظهور فوق التطبيقات',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.bold,
                      fontSize: 14 * widget.appFontScale,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ==================== إشعار الورد (يتناقص مع كل نقرة) ====================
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
                  'إشعار الورد (يتناقص مع كل نقرة)',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontWeight: FontWeight.bold,
                    fontSize: 15 * widget.appFontScale,
                    color: borderAccent,
                  ),
                ),
                if (_isFriday) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: borderAccent.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderAccent.withOpacity(0.5)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.auto_awesome, color: borderAccent, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'اليوم الجمعة: يُستحب الإكثار من الصلاة على النبي ﷺ، ننصحك بجعلها وردك اليوم.',
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontSize: 12.5 * widget.appFontScale,
                              fontWeight: FontWeight.w700,
                              color: textPrimary,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => _updateConfig(
                            cfg.copyWith(
                              selectedWirdText: _fridaySalawatWird,
                              wirdRemainingCount: cfg.wirdTargetCount,
                            ),
                          ),
                          child: Text(
                            'اعتماد',
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              color: borderAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: borderAccent,
                  title: Text(
                    'تفعيل إشعار الورد المتناقص',
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5 * widget.appFontScale,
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
                  fontScale: widget.appFontScale,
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
                      fontSize: 14 * widget.appFontScale,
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

                // بطاقة الورد المتناقص مع دائرة العدد
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: templateBg,
                    borderRadius: radiusForShape,
                    border: Border.all(color: borderAccent, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildWordByWordText(
                              text: safeWird,
                              cfg: cfg,
                              fontSize: alertFontSize,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'انقر للتناقص (ينتقل تلقائياً للورد التالي عند الانتهاء)',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontSize: 11.5 * widget.appFontScale,
                                color: cardSecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      InkWell(
                        onTap: () => _onWirdTapDecrement(cfg),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 54,
                          height: 54,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: borderAccent.withOpacity(0.18),
                            border: Border.all(color: borderAccent, width: 2),
                          ),
                          child: Text(
                            '${cfg.wirdRemainingCount}',
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontWeight: FontWeight.bold,
                              fontSize: 15 * widget.appFontScale,
                              color: borderAccent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'إعادة ضبط العدد',
                        onPressed: () => _onResetWirdCount(cfg),
                        icon: Icon(Icons.refresh_rounded, color: borderAccent),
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
                        icon: Icon(Icons.schedule_rounded,
                            color: borderAccent, size: 18),
                        label: Text(
                          'وقت الظهور: ${_formatClock12(cfg.wirdStartTime)}',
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
                        icon: Icon(Icons.schedule_rounded,
                            color: borderAccent, size: 18),
                        label: Text(
                          'إلى: ${_formatClock12(cfg.wirdEndTime)}',
                          style: TextStyle(fontFamily: widget.fontFamily),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: borderAccent,
                          side: BorderSide(color: borderAccent.withOpacity(0.55)),
                        ),
                        onPressed: () => _scheduleWirdLater(cfg, minutes: 30),
                        child: Text(
                          'لاحقاً (بعد نصف ساعة)',
                          style: TextStyle(fontFamily: widget.fontFamily),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: borderAccent,
                          side: BorderSide(color: borderAccent.withOpacity(0.55)),
                        ),
                        onPressed: () => _scheduleWirdLater(cfg, minutes: 60),
                        child: Text(
                          'لاحقاً (بعد ساعة)',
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
                    fontSize: 13 * widget.appFontScale,
                    color: textPrimary,
                  ),
                ),
                Slider(
                  activeColor: borderAccent,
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
                        fontSize: 12.5 * widget.appFontScale,
                        color: textSecondary,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _openAddCustomWirdDialog,
                      icon: Icon(Icons.add_circle_outline,
                          color: borderAccent, size: 18),
                      label: Text(
                        'إضافة ورد',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          color: borderAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                _labeledBox(
                  label: 'قائمة الأوراد المنسدلة (اختر أو رتب)',
                  bg: navyField,
                  borderColor: Colors.white.withOpacity(0.14),
                  fontScale: widget.appFontScale,
                  child: DropdownButton<String>(
                    value: safeWird,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: navyField,
                    style: TextStyle(
                      fontFamily: widget.fontFamily,
                      fontSize: 13 * widget.appFontScale,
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
                        _updateConfig(
                          cfg.copyWith(
                            selectedWirdText: v,
                            wirdRemainingCount: cfg.wirdTargetCount,
                          ),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          _moveWirdInOrder(cfg, safeWird, moveUp: true),
                      icon: Icon(Icons.arrow_upward_rounded,
                          color: borderAccent, size: 18),
                      label: Text(
                        'نقل للأعلى',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          color: textPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          _moveWirdInOrder(cfg, safeWird, moveUp: false),
                      icon: Icon(Icons.arrow_downward_rounded,
                          color: borderAccent, size: 18),
                      label: Text(
                        'نقل للأسفل',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: borderAccent,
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
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    'محاكاة إشعار الورد المتناقص الآن',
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
                    fontSize: 15 * widget.appFontScale,
                    color: textPrimary,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: borderAccent,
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
                    if (!mounted) return;
                    setState(() => _adhanEnabled = v);
                    await _syncAdhanStateToNative(
                      masterEnabled: v,
                      audioEnabled: _adhanAudioEnabled,
                      disabledPrayers: _disabledPrayers,
                    );
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: borderAccent,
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
                    if (!mounted) return;
                    setState(() => _adhanAudioEnabled = v);
                    await _syncAdhanStateToNative(
                      masterEnabled: _adhanEnabled,
                      audioEnabled: v,
                      disabledPrayers: _disabledPrayers,
                    );
                  },
                ),
                const SizedBox(height: 6),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: navyField,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderAccent.withOpacity(0.45)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: borderAccent.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.mosque_rounded, color: borderAccent),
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
                                fontSize: 14 * widget.appFontScale,
                                color: textPrimary,
                              ),
                            ),
                            Text(
                              'الوقت: ${_formatClock12(nextPrayer.$2)} • ${nextPrayer.$3}',
                              style: TextStyle(
                                fontFamily: widget.fontFamily,
                                fontSize: 12 * widget.appFontScale,
                                color: borderAccent,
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
                      selectedColor: borderAccent,
                      backgroundColor: navyField,
                      onSelected: (sel) async {
                        await AdhanNotificationController.setPrayerEnabled(
                          p,
                          sel,
                        );
                        final d =
                            await AdhanNotificationController.getDisabledPrayers();
                        if (!mounted) return;
                        setState(() => _disabledPrayers = d);
                        await _syncAdhanStateToNative(
                          masterEnabled: _adhanEnabled,
                          audioEnabled: _adhanAudioEnabled,
                          disabledPrayers: d,
                        );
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
                            color: borderAccent,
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
                                  : borderAccent,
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
                          foregroundColor: borderAccent,
                          side: BorderSide(color: borderAccent.withOpacity(0.55)),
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
              color: const Color(0xFF9FB0C9),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
