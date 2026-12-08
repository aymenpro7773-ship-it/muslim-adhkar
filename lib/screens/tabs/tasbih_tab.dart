import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/azkari_hub_service.dart';
import '../../theme/app_theme.dart';

class TasbihPresetOption {
  final String id;
  final String label;
  final String dhikrText;
  final String after33Dhikr;

  const TasbihPresetOption({
    required this.id,
    required this.label,
    required this.dhikrText,
    required this.after33Dhikr,
  });
}

class TasbihTab extends StatefulWidget {
  final String fontFamily;
  final double appFontScale;
  final ValueChanged<int> onTasbihUpdated;

  const TasbihTab({
    super.key,
    required this.fontFamily,
    required this.appFontScale,
    required this.onTasbihUpdated,
  });

  @override
  State<TasbihTab> createState() => _TasbihTabState();
}

class _TasbihTabState extends State<TasbihTab>
    with SingleTickerProviderStateMixin {
  static const String _defaultAfter33 =
      'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير';

  static const String _perOptionCountsKey = 'tasbih_per_option_counts_v1';
  static const String _selectedOptionIdKey = 'tasbih_selected_option_id_v1';

  static const List<TasbihPresetOption> _options = [
    TasbihPresetOption(
      id: 'tasbih_subhan_bihamdihi',
      label: 'تسبيح (سبحان الله وبحمده)',
      dhikrText: 'سبحان الله وبحمده، سبحان الله العظيم',
      after33Dhikr: _defaultAfter33,
    ),
    TasbihPresetOption(
      id: 'istighfar_azim',
      label: 'استغفار (أستغفر الله العظيم)',
      dhikrText:
          'أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه',
      after33Dhikr: 'رب اغفر لي وتب علي إنك أنت التواب الغفور',
    ),
    TasbihPresetOption(
      id: 'tahmid_lillah',
      label: 'حمد (الحمد لله رب العالمين)',
      dhikrText: 'الحمد لله رب العالمين حمدا كثيرا طيبا مباركا فيه',
      after33Dhikr: _defaultAfter33,
    ),
    TasbihPresetOption(
      id: 'takbir_kabira',
      label: 'تكبير (الله أكبر كبيرا)',
      dhikrText: 'الله أكبر كبيرا والحمد لله كثيرا',
      after33Dhikr:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير',
    ),
    TasbihPresetOption(
      id: 'salawat_nabi',
      label: 'صلاة على النبي ﷺ',
      dhikrText:
          'اللهم صل وسلم وبارك على نبينا محمد وعلى آله وصحبه أجمعين',
      after33Dhikr: 'صلى الله عليه وسلم تسليما كثيرا',
    ),
    TasbihPresetOption(
      id: 'hawqalah',
      label: 'حوقلة (لا حول ولا قوة إلا بالله)',
      dhikrText: 'لا حول ولا قوة إلا بالله',
      after33Dhikr: _defaultAfter33,
    ),
    TasbihPresetOption(
      id: 'tawakkul_hasbi',
      label: 'توكل (حسبي الله ونعم الوكيل)',
      dhikrText: 'حسبي الله ونعم الوكيل',
      after33Dhikr:
          'حسبي الله لا إله إلا هو عليه توكلت وهو رب العرش العظيم',
    ),
    TasbihPresetOption(
      id: 'istighfar_tawbah',
      label: 'استغفار وتوبة (أستغفر الله العظيم وأتوب إليه)',
      dhikrText: 'أستغفر الله العظيم وأتوب إليه',
      after33Dhikr: 'رب اغفر لي وتب علي إنك أنت التواب الرحيم',
    ),
    TasbihPresetOption(
      id: 'tahlil_la_ilaha',
      label: 'تهليل (لا إله إلا الله وحده لا شريك له)',
      dhikrText:
          'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير',
      after33Dhikr:
          'سبحان الله وبحمده، عدد خلقه، ورضا نفسه، وزنة عرشه، ومداد كلماته',
    ),
    TasbihPresetOption(
      id: 'baqiyat_salihat',
      label: 'الباقيات الصالحات',
      dhikrText: 'سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر',
      after33Dhikr: _defaultAfter33,
    ),
    TasbihPresetOption(
      id: 'tasbih_adada_khalqihi',
      label: 'تسبيح وتنزيه (سبحان الله وبحمده عدد خلقه)',
      dhikrText:
          'سبحان الله وبحمده، عدد خلقه، ورضا نفسه، وزنة عرشه، ومداد كلماته',
      after33Dhikr: _defaultAfter33,
    ),
    TasbihPresetOption(
      id: 'istighfar_afu',
      label: 'استغفار وسؤال عفو (اللهم إنك عفو تحب العفو فاعف عني)',
      dhikrText: 'اللهم إنك عفو تحب العفو فاعف عني',
      after33Dhikr: 'رب اغفر لي ولوالدي وللمؤمنين يوم يقوم الحساب',
    ),
  ];

  static const List<int> _targetChoices = [33, 100, 1000];

  late final AnimationController _beadAnimController;
  TasbihPresetOption _selectedOption = _options.first;
  Map<String, int> _optionCounts = <String, int>{};
  int _target = 33;
  bool _clickSoundEnabled = true;
  bool _lightHapticEnabled = true;
  bool _reached33Banner = false;
  double _beadRotation = 0.0;

  String get _activeFont => 'Arial';

  int get _currentOptionCount => _optionCounts[_selectedOption.id] ?? 0;

  @override
  void initState() {
    super.initState();
    _beadAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _loadInitialState();
  }

  @override
  void dispose() {
    _beadAnimController.dispose();
    super.dispose();
  }

  Future<void> _persistOptionCounts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_perOptionCountsKey, json.encode(_optionCounts));
    await prefs.setString(_selectedOptionIdKey, _selectedOption.id);
  }

  Future<void> _loadInitialState() async {
    final prefs = await SharedPreferences.getInstance();
    final savedPhrase = await AzkariHubService.getTasbihPhrase();
    final savedTotal = await AzkariHubService.getTasbihCount();

    final Map<String, int> loadedMap = <String, int>{};
    final rawMap = prefs.getString(_perOptionCountsKey);
    if (rawMap != null && rawMap.isNotEmpty) {
      try {
        final decoded = json.decode(rawMap);
        if (decoded is Map) {
          decoded.forEach((key, value) {
            final parsed =
                value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
            if (parsed >= 0) {
              loadedMap[key.toString()] = parsed;
            }
          });
        }
      } catch (_) {}
    }

    TasbihPresetOption matched = _options.first;
    final savedId = prefs.getString(_selectedOptionIdKey);
    if (savedId != null && savedId.isNotEmpty) {
      matched = _options.firstWhere(
        (opt) => opt.id == savedId,
        orElse: () => _options.first,
      );
    } else if (savedPhrase.isNotEmpty) {
      matched = _options.firstWhere(
        (opt) => opt.dhikrText == savedPhrase || opt.label == savedPhrase,
        orElse: () => _options.first,
      );
    }

    if (!loadedMap.containsKey(matched.id) && savedTotal > 0) {
      loadedMap[matched.id] = savedTotal;
    }

    if (!mounted) return;
    final currentCount = loadedMap[matched.id] ?? 0;
    setState(() {
      _optionCounts = loadedMap;
      _selectedOption = matched;
      _beadRotation = (currentCount % 33) * (2 * math.pi / 33);
      _reached33Banner = currentCount > 0 && currentCount % 33 == 0;
    });
  }

  void _playLightClickFeedback({required bool isMilestone33}) {
    if (_lightHapticEnabled) {
      if (isMilestone33) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }

    if (_clickSoundEnabled) {
      SystemSound.play(
        isMilestone33 ? SystemSoundType.alert : SystemSoundType.click,
      );
    }
  }

  Future<void> _onBeadTap() async {
    final nextOptionCount = _currentOptionCount + 1;
    final updatedMap = Map<String, int>.from(_optionCounts)
      ..[_selectedOption.id] = nextOptionCount;

    await AzkariHubService.setTasbihPhrase(_selectedOption.dhikrText);
    final totalCount = await AzkariHubService.incrementTasbih(
      phrase: _selectedOption.dhikrText,
    );

    final isNow33 = nextOptionCount > 0 && nextOptionCount % 33 == 0;
    _playLightClickFeedback(isMilestone33: isNow33);
    _beadAnimController.forward(from: 0.0);

    if (!mounted) return;
    setState(() {
      _optionCounts = updatedMap;
      _beadRotation += (2 * math.pi / 33);
      _reached33Banner = isNow33;
    });
    await _persistOptionCounts();
    widget.onTasbihUpdated(totalCount);
  }

  Future<void> _resetCounter() async {
    if (_lightHapticEnabled) {
      HapticFeedback.mediumImpact();
    }
    final updatedMap = Map<String, int>.from(_optionCounts)
      ..[_selectedOption.id] = 0;

    await AzkariHubService.resetTasbih();
    if (!mounted) return;
    setState(() {
      _optionCounts = updatedMap;
      _beadRotation = 0.0;
      _reached33Banner = false;
    });
    await _persistOptionCounts();
    widget.onTasbihUpdated(0);
  }

  Future<void> _onOptionSelected(TasbihPresetOption nextOption) async {
    final nextCount = _optionCounts[nextOption.id] ?? 0;
    setState(() {
      _selectedOption = nextOption;
      _beadRotation = (nextCount % 33) * (2 * math.pi / 33);
      _reached33Banner = nextCount > 0 && nextCount % 33 == 0;
    });
    await AzkariHubService.setTasbihPhrase(nextOption.dhikrText);
    await _persistOptionCounts();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final count = _currentOptionCount;
    final currentInCycle =
        count == 0 ? 0 : (count % _target == 0 ? _target : count % _target);
    final progress = (count % _target) / _target;
    final completed33Sets = count ~/ 33;

    final completedBeadColor =
        Color.lerp(primary, Colors.black, isDark ? 0.25 : 0.35) ?? primary;
    final remainingBeadColor = isDark
        ? Colors.white.withOpacity(0.18)
        : primary.withOpacity(0.18);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<TasbihPresetOption>(
                  value: _selectedOption,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'اختر ما تريد (تسبيح / استغفار / ذكر)',
                    labelStyle: TextStyle(fontFamily: _activeFont),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: _options
                      .map(
                        (opt) => DropdownMenuItem<TasbihPresetOption>(
                          value: opt,
                          child: Text(
                            opt.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: _activeFont,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5 * widget.appFontScale,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    _onOptionSelected(val);
                  },
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _selectedOption.dhikrText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: _activeFont,
                      fontSize: 20 * widget.appFontScale,
                      height: 1.65,
                      color: textColor,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilterChip(
                        avatar: const Icon(Icons.volume_up_rounded, size: 18),
                        label: Text(
                          'طقة خفيفة',
                          style: TextStyle(fontFamily: _activeFont),
                        ),
                        selected: _clickSoundEnabled,
                        onSelected: (v) =>
                            setState(() => _clickSoundEnabled = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilterChip(
                        avatar: const Icon(Icons.vibration_rounded, size: 18),
                        label: Text(
                          'هز خفيف',
                          style: TextStyle(fontFamily: _activeFont),
                        ),
                        selected: _lightHapticEnabled,
                        onSelected: (v) =>
                            setState(() => _lightHapticEnabled = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _targetChoices
                      .map(
                        (t) => ChoiceChip(
                          label: Text(
                            'الهدف: $t',
                            style: TextStyle(fontFamily: _activeFont),
                          ),
                          selected: _target == t,
                          onSelected: (_) => setState(() => _target = t),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_reached33Banner || completed33Sets > 0)
          Card(
            color: gold.withOpacity(0.14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: gold, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: gold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _reached33Banner
                              ? 'أتممت 33 — يقال بعد الـ 33:'
                              : 'مجموع دورات الـ 33 المنجزة: $completed33Sets • ذكر بعد الـ 33:',
                          style: TextStyle(
                            fontFamily: _activeFont,
                            fontWeight: FontWeight.bold,
                            fontSize: 13 * widget.appFontScale,
                            color: gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _selectedOption.after33Dhikr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: _activeFont,
                      fontSize: 18 * widget.appFontScale,
                      height: 1.65,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: _onBeadTap,
            child: SizedBox(
              width: 268,
              height: 268,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    height: 260,
                    child: CircularProgressIndicator(
                      value: progress == 0 && count > 0 ? 1.0 : progress,
                      strokeWidth: 7,
                      color: gold,
                      backgroundColor: primary.withOpacity(0.15),
                    ),
                  ),
                  CustomPaint(
                    size: const Size(236, 236),
                    painter: _RealisticBeadRingPainter(
                      rotationAngle: _beadRotation,
                      completedCountInCycle: currentInCycle,
                      cycleTarget: _target,
                      completedBeadColor: completedBeadColor,
                      remainingBeadColor: remainingBeadColor,
                      activeMarkerColor: gold,
                      trackColor: isDark
                          ? Colors.white.withOpacity(0.10)
                          : Colors.black.withOpacity(0.08),
                    ),
                  ),
                  Container(
                    width: 174,
                    height: 174,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: cardColor,
                      border: Border.all(
                        color: primary.withOpacity(0.35),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withOpacity(0.14),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$count',
                          style: TextStyle(
                            fontFamily: _activeFont,
                            fontSize: 42 * widget.appFontScale,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        Text(
                          '$currentInCycle من $_target',
                          style: TextStyle(
                            fontFamily: _activeFont,
                            fontSize: 12.5 * widget.appFontScale,
                            fontWeight: FontWeight.w600,
                            color: subColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'اضغط للتسبيح',
                          style: TextStyle(
                            fontFamily: _activeFont,
                            fontSize: 11 * widget.appFontScale,
                            color: gold,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 3,
            ),
            onPressed: _resetCounter,
            icon: const Icon(Icons.restart_alt_rounded, size: 22),
            label: Text(
              'ابدأ من جديد',
              style: TextStyle(
                fontFamily: _activeFont,
                fontWeight: FontWeight.bold,
                fontSize: 15 * widget.appFontScale,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RealisticBeadRingPainter extends CustomPainter {
  final double rotationAngle;
  final int completedCountInCycle;
  final int cycleTarget;
  final Color completedBeadColor;
  final Color remainingBeadColor;
  final Color activeMarkerColor;
  final Color trackColor;

  const _RealisticBeadRingPainter({
    required this.rotationAngle,
    required this.completedCountInCycle,
    required this.cycleTarget,
    required this.completedBeadColor,
    required this.remainingBeadColor,
    required this.activeMarkerColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 8;

    final ringPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius, ringPaint);

    const int visibleBeads = 24;
    final safeTarget = cycleTarget <= 0 ? 33 : cycleTarget;
    final ratio = (completedCountInCycle / safeTarget).clamp(0.0, 1.0);
    final int darkBeadsCount =
        completedCountInCycle == 0 ? 0 : (ratio * visibleBeads).round().clamp(1, visibleBeads);

    for (int i = 0; i < visibleBeads; i++) {
      final theta = -math.pi / 2 + (2 * math.pi * i / visibleBeads);
      final bx = center.dx + radius * math.cos(theta);
      final by = center.dy + radius * math.sin(theta);

      final bool isDone = completedCountInCycle > 0 && i < darkBeadsCount;
      final bool isCurrentBead =
          completedCountInCycle > 0 && i == (darkBeadsCount - 1);

      final beadPaint = Paint()
        ..color = isCurrentBead
            ? activeMarkerColor
            : (isDone ? completedBeadColor : remainingBeadColor)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(
        Offset(bx, by),
        isCurrentBead ? 7.2 : 5.6,
        beadPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RealisticBeadRingPainter oldDelegate) {
    return oldDelegate.rotationAngle != rotationAngle ||
        oldDelegate.completedCountInCycle != completedCountInCycle ||
        oldDelegate.cycleTarget != cycleTarget ||
        oldDelegate.completedBeadColor != completedBeadColor ||
        oldDelegate.remainingBeadColor != remainingBeadColor ||
        oldDelegate.activeMarkerColor != activeMarkerColor ||
        oldDelegate.trackColor != trackColor;
  }
}
