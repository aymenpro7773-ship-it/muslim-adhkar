import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../theme/app_theme.dart';

class AdhkarTextFileSpec {
  final String key;
  final String title;
  final String fileName;
  final List<String> candidatePaths;
  final String? audioTitle;
  final String? reciterName;
  final String? defaultAudioUrl;
  final String? localAudioAsset;

  const AdhkarTextFileSpec({
    required this.key,
    required this.title,
    required this.fileName,
    required this.candidatePaths,
    this.audioTitle,
    this.reciterName,
    this.defaultAudioUrl,
    this.localAudioAsset,
  });

  bool get hasDedicatedTopAudio =>
      audioTitle != null &&
      reciterName != null &&
      (defaultAudioUrl != null || localAudioAsset != null);
}

class AdhkarEntryRecord {
  final String id;
  final String fileKey;
  final String text;
  final int count;
  final String reward;
  final String? customAudioUrl;

  const AdhkarEntryRecord({
    required this.id,
    required this.fileKey,
    required this.text,
    required this.count,
    required this.reward,
    this.customAudioUrl,
  });

  AdhkarEntryRecord copyWith({
    String? id,
    String? fileKey,
    String? text,
    int? count,
    String? reward,
    String? customAudioUrl,
  }) {
    return AdhkarEntryRecord(
      id: id ?? this.id,
      fileKey: fileKey ?? this.fileKey,
      text: text ?? this.text,
      count: count ?? this.count,
      reward: reward ?? this.reward,
      customAudioUrl: customAudioUrl ?? this.customAudioUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileKey': fileKey,
        'text': text,
        'count': count,
        'reward': reward,
        'customAudioUrl': customAudioUrl,
      };

  factory AdhkarEntryRecord.fromJson(
    Map<String, dynamic> map,
    String fileKey,
  ) {
    return AdhkarEntryRecord(
      id: (map['id'] ?? '').toString(),
      fileKey: (map['fileKey'] ?? fileKey).toString(),
      text: (map['text'] ?? '').toString(),
      count: (map['count'] as num?)?.toInt() ?? 1,
      reward: (map['reward'] ?? '').toString(),
      customAudioUrl: map['customAudioUrl'] as String?,
    );
  }
}

class AdhkarTab extends StatefulWidget {
  final int initialCategoryIndex;
  final String fontFamily;
  final double appFontScale;
  final Future<void> Function() onDhikrDone;

  const AdhkarTab({
    super.key,
    required this.initialCategoryIndex,
    required this.fontFamily,
    required this.appFontScale,
    required this.onDhikrDone,
  });

  @override
  State<AdhkarTab> createState() => _AdhkarTabState();
}

class _AdhkarTabState extends State<AdhkarTab> {
  static const String _customEntriesKey =
      'azkari_custom_adhkar_entries_v1';

  static const String _customAudiosKey =
      'azkari_custom_adhkar_audios_v1';

  // الملفات النصية الأحد عشر والصوتيات الأربعة
  static const List<AdhkarTextFileSpec> _elevenTextFiles = [
    AdhkarTextFileSpec(
      key: 'morning',
      title: 'أذكار الصباح',
      fileName: 'morning_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/morning_adhkar.txt',
        'assets/texts/morning_adhkar.txt',
        'assets/data/morning_adhkar.txt',
      ],
      audioTitle: 'تشغيل صوت أذكار الصباح',
      reciterName: 'الشيخ العفاسي',
      defaultAudioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
      localAudioAsset: 'audio/morning_afasy.mp3',
    ),
    AdhkarTextFileSpec(
      key: 'evening',
      title: 'أذكار المساء',
      fileName: 'evening_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/evening_adhkar.txt',
        'assets/texts/evening_adhkar.txt',
        'assets/data/evening_adhkar.txt',
      ],
      audioTitle: 'تشغيل صوت أذكار المساء',
      reciterName: 'الشيخ العفاسي',
      defaultAudioUrl: 'https://server8.mp3quran.net/afs/113.mp3',
      localAudioAsset: 'audio/evening_afasy.mp3',
    ),
    AdhkarTextFileSpec(
      key: 'ruqyah',
      title: 'الرقية الشرعية',
      fileName: 'ruqyah_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/ruqyah_adhkar.txt',
        'assets/texts/ruqyah_adhkar.txt',
        'assets/data/ruqyah_adhkar.txt',
      ],
      audioTitle: 'تشغيل الرقية الشرعية',
      reciterName: 'الشيخ طارق محمد',
      defaultAudioUrl: 'https://server12.mp3quran.net/maher/114.mp3',
      localAudioAsset: 'audio/ruqyah_tariq.mp3',
    ),
    AdhkarTextFileSpec(
      key: 'friday_kahf',
      title: 'الجمعة وسورة الكهف',
      fileName: 'friday_kahf_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/friday_kahf_adhkar.txt',
        'assets/texts/friday_kahf_adhkar.txt',
        'assets/data/friday_kahf_adhkar.txt',
      ],
      audioTitle: 'تشغيل الجمعة / سورة الكهف',
      reciterName: 'الشيخ محمد ديبروف',
      defaultAudioUrl: 'https://server8.mp3quran.net/018.mp3',
      localAudioAsset: 'audio/friday_dibrov.mp3',
    ),
    AdhkarTextFileSpec(
      key: 'after_prayer',
      title: 'أذكار بعد الصلاة',
      fileName: 'after_prayer_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/after_prayer_adhkar.txt',
        'assets/texts/after_prayer_adhkar.txt',
        'assets/data/after_prayer_adhkar.txt',
      ],
    ),
    AdhkarTextFileSpec(
      key: 'sleep_wake',
      title: 'النوم والاستيقاظ',
      fileName: 'sleep_wake_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/sleep_wake_adhkar.txt',
        'assets/texts/sleep_wake_adhkar.txt',
        'assets/data/sleep_wake_adhkar.txt',
      ],
    ),
    AdhkarTextFileSpec(
      key: 'quran_prophetic',
      title: 'أدعية قرآنية ونبوية',
      fileName: 'quran_prophetic_duas.txt',
      candidatePaths: [
        'assets/adhkar/quran_prophetic_duas.txt',
        'assets/texts/quran_prophetic_duas.txt',
        'assets/data/quran_prophetic_duas.txt',
      ],
    ),
    AdhkarTextFileSpec(
      key: 'enter_exit',
      title: 'دخول وخروج المنزل والمسجد',
      fileName: 'enter_exit_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/enter_exit_adhkar.txt',
        'assets/texts/enter_exit_adhkar.txt',
        'assets/data/enter_exit_adhkar.txt',
      ],
    ),
    AdhkarTextFileSpec(
      key: 'food_travel',
      title: 'الطعام والسفر',
      fileName: 'food_travel_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/food_travel_adhkar.txt',
        'assets/texts/food_travel_adhkar.txt',
        'assets/data/food_travel_adhkar.txt',
      ],
    ),
    AdhkarTextFileSpec(
      key: 'istighfar_tasbih',
      title: 'الاستغفار والتسبيح',
      fileName: 'istighfar_tasbih_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/istighfar_tasbih_adhkar.txt',
        'assets/texts/istighfar_tasbih_adhkar.txt',
        'assets/data/istighfar_tasbih_adhkar.txt',
      ],
    ),
    AdhkarTextFileSpec(
      key: 'general',
      title: 'أذكار متنوعة',
      fileName: 'general_adhkar.txt',
      candidatePaths: [
        'assets/adhkar/general_adhkar.txt',
        'assets/texts/general_adhkar.txt',
        'assets/data/general_adhkar.txt',
      ],
    ),
  ];

  final AudioPlayer _player = AudioPlayer();

  int _selectedIndex = 0;
  bool _loading = true;

  Map<String, bool> _fileLinkedStatus = {};
  Map<String, String> _resolvedFilePaths = {};

  Map<String, List<AdhkarEntryRecord>> _entriesByFileKey = {};

  Map<String, String> _customAudioUrlsByFileKey = {};

  String? _playingKey;

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.initialCategoryIndex
        .clamp(0, _elevenTextFiles.length - 1)
        .toInt();

    _loadAllElevenFilesAndOverrides();

    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() => _playingKey = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant AdhkarTab oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialCategoryIndex !=
        widget.initialCategoryIndex) {
      setState(() {
        _selectedIndex = widget.initialCategoryIndex
            .clamp(0, _elevenTextFiles.length - 1)
            .toInt();
      });
    }
  }

  @override
  void dispose() {
    _player.stop();
    _player.dispose();
    super.dispose();
  }

  List<AdhkarEntryRecord> _parseTextFileContent(
    String rawText,
    String fileKey,
  ) {
    final blocks = rawText
        .split(RegExp(r'\n\s*\n+|---+\s*\n'))
        .map((b) => b.trim())
        .where((b) => b.isNotEmpty)
        .toList();

    final parsed = <AdhkarEntryRecord>[];

    for (int i = 0; i < blocks.length; i++) {
      final lines = blocks[i]
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

      if (lines.isEmpty) continue;

      int count = 1;
      String reward = '';

      final bodyLines = <String>[];

      for (final line in lines) {
        final countMatch = RegExp(
          r'^(?:العدد|التكرار|عدد)\s*[:：]\s*(\d+)',
        ).firstMatch(line);

        if (countMatch != null) {
          count = int.tryParse(countMatch.group(1) ?? '1') ?? 1;
          continue;
        }

        if (line.startsWith('الفضل') ||
            line.startsWith('المصدر') ||
            line.startsWith('فائدة')) {
          reward = reward.isEmpty ? line : '$reward • $line';
          continue;
        }

        bodyLines.add(line);
      }

      final text = bodyLines.join('\n').trim();

      if (text.isNotEmpty) {
        parsed.add(
          AdhkarEntryRecord(
            id: '${fileKey}_txt_$i',
            fileKey: fileKey,
            text: text,
            count: count < 1 ? 1 : count,
            reward: reward,
          ),
        );
      }
    }

    return parsed;
  }

  Future<List<AdhkarEntryRecord>> _loadFallbackFromJson(
    AdhkarTextFileSpec spec,
  ) async {
    try {
      final rawJson =
          await rootBundle.loadString('assets/data/adhkar.json');

      final decoded = jsonDecode(rawJson);

      if (decoded is! List) return const [];

      final matches = <AdhkarEntryRecord>[];

      for (int i = 0; i < decoded.length; i++) {
        final row = decoded[i];

        if (row is! Map<String, dynamic>) continue;

        final cat = (row['category'] ?? '').toString();
        final text = (row['text'] ?? '').toString().trim();

        if (text.isEmpty) continue;

        if (_matchesSpecCategory(spec.key, cat)) {
          matches.add(
            AdhkarEntryRecord(
              id: '${spec.key}_json_$i',
              fileKey: spec.key,
              text: text,
              count: (row['count'] as num?)?.toInt() ?? 1,
              reward: (row['reward'] ?? '').toString(),
            ),
          );
        }
      }

      return matches;
    } catch (_) {
      return const [];
    }
  }

  bool _matchesSpecCategory(String key, String category) {
    switch (key) {
      case 'morning':
        return category.contains('الصباح');

      case 'evening':
        return category.contains('المساء');

      case 'ruqyah':
        return category.contains('الرقية');

      case 'friday_kahf':
        return category.contains('الجمعة') ||
            category.contains('الكهف');

      case 'after_prayer':
        return category.contains('الصلاة');

      case 'sleep_wake':
        return category.contains('النوم') ||
            category.contains('الاستيقاظ');

      case 'quran_prophetic':
        return category.contains('قرآنية') ||
            category.contains('أدعية');

      case 'enter_exit':
        return category.contains('دخول') ||
            category.contains('خروج');

      case 'food_travel':
        return category.contains('الطعام') ||
            category.contains('السفر');

      case 'istighfar_tasbih':
        return category.contains('الاستغفار') ||
            category.contains('التسبيح');

      case 'general':
      default:
        return true;
    }
  }

  Future<void> _loadAllElevenFilesAndOverrides() async {
    setState(() => _loading = true);

    final prefs = await SharedPreferences.getInstance();

    final customEntriesRaw = prefs.getString(_customEntriesKey);
    final customAudiosRaw = prefs.getString(_customAudiosKey);

    final customEntriesByKey =
        <String, List<AdhkarEntryRecord>>{};

    if (customEntriesRaw != null && customEntriesRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(customEntriesRaw);

        if (decoded is Map) {
          decoded.forEach((k, v) {
            final keyStr = k.toString();

            if (v is List) {
              final listForKey = <AdhkarEntryRecord>[];

              for (final item in v) {
                if (item is Map) {
                  listForKey.add(
                    AdhkarEntryRecord.fromJson(
                      Map<String, dynamic>.from(item),
                      keyStr,
                    ),
                  );
                }
              }

              customEntriesByKey[keyStr] = listForKey;
            }
          });
        }
      } catch (_) {}
    }

    final customAudios = <String, String>{};

    if (customAudiosRaw != null && customAudiosRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(customAudiosRaw);

        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (v != null && v.toString().trim().isNotEmpty) {
              customAudios[k.toString()] = v.toString().trim();
            }
          });
        }
      } catch (_) {}
    }

    final statusMap = <String, bool>{};
    final pathMap = <String, String>{};

    final entriesMap = <String, List<AdhkarEntryRecord>>{};

    for (final spec in _elevenTextFiles) {
      String? loadedContent;

      String matchedPath = spec.candidatePaths.first;

      for (final p in spec.candidatePaths) {
        try {
          final txt = await rootBundle.loadString(p);

          if (txt.trim().isNotEmpty) {
            loadedContent = txt;
            matchedPath = p;
            break;
          }
        } catch (_) {}
      }

      List<AdhkarEntryRecord> baseList;

      if (loadedContent != null) {
        statusMap[spec.key] = true;
        pathMap[spec.key] = matchedPath;

        baseList = _parseTextFileContent(
          loadedContent,
          spec.key,
        );
      } else {
        statusMap[spec.key] = false;

        pathMap[spec.key] =
            '${spec.fileName} (غير مربوط بملف نصي بعد)';

        baseList = await _loadFallbackFromJson(spec);
      }

      final customForKey =
          customEntriesByKey[spec.key] ?? const [];

      entriesMap[spec.key] = [
        ...baseList,
        ...customForKey,
      ];
    }

    if (!mounted) return;

    setState(() {
      _fileLinkedStatus = statusMap;
      _resolvedFilePaths = pathMap;
      _entriesByFileKey = entriesMap;
      _customAudioUrlsByFileKey = customAudios;
      _loading = false;
    });
  }

  // تم إصلاح خطأ بناء القائمة هنا
  Future<void> _persistCustomEntries() async {
    final prefs = await SharedPreferences.getInstance();

    final savedMap = <String, dynamic>{};

    _entriesByFileKey.forEach((key, list) {
      final serializedItems = <Map<String, dynamic>>[];

      for (final entry in list) {
        if (entry.id.startsWith('custom_')) {
          serializedItems.add(entry.toJson());
        }
      }

      if (serializedItems.isNotEmpty) {
        savedMap[key] = serializedItems;
      }
    });

    await prefs.setString(
      _customEntriesKey,
      jsonEncode(savedMap),
    );
  }

  Future<void> _persistCustomAudios() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _customAudiosKey,
      jsonEncode(_customAudioUrlsByFileKey),
    );
  }

  Future<void> _toggleDedicatedTopAudio(
    AdhkarTextFileSpec spec,
  ) async {
    if (!spec.hasDedicatedTopAudio) return;

    final key = 'top_${spec.key}';

    if (_playingKey == key) {
      await _player.stop();

      if (mounted) {
        setState(() => _playingKey = null);
      }

      return;
    }

    final overrideUrl = _customAudioUrlsByFileKey[spec.key];

    try {
      await _player.stop();

      if (overrideUrl != null && overrideUrl.isNotEmpty) {
        await _player.play(UrlSource(overrideUrl));
      } else if (spec.localAudioAsset != null) {
        await _player.play(
          AssetSource(spec.localAudioAsset!),
        );
      } else if (spec.defaultAudioUrl != null) {
        await _player.play(
          UrlSource(spec.defaultAudioUrl!),
        );
      }

      if (mounted) {
        setState(() => _playingKey = key);
      }
    } catch (_) {
      if (spec.defaultAudioUrl != null) {
        try {
          await _player.play(
            UrlSource(spec.defaultAudioUrl!),
          );

          if (mounted) {
            setState(() => _playingKey = key);
          }

          return;
        } catch (_) {}
      }

      if (!mounted) return;

      setState(() => _playingKey = null);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تعذر تشغيل صوت ${spec.title} '
            '(${spec.reciterName}) — تحقق من الملف أو الاتصال',
          ),
        ),
      );
    }
  }

  Future<void> _openAddOrEditDhikrDialog(
    AdhkarTextFileSpec spec, {
    AdhkarEntryRecord? existing,
  }) async {
    final textCtrl = TextEditingController(
      text: existing?.text ?? '',
    );

    final countCtrl = TextEditingController(
      text: (existing?.count ?? 1).toString(),
    );

    final rewardCtrl = TextEditingController(
      text: existing?.reward ?? '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            existing == null
                ? 'إضافة ذكر إلى (${spec.title})'
                : 'تعديل الذكر في (${spec.title})',
            style: TextStyle(
              fontFamily: widget.fontFamily,
              fontWeight: FontWeight.bold,
              fontSize: 16 * widget.appFontScale,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: textCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'نص الذكر',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: countCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'عدد التكرار',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rewardCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'الفضل أو المصدر (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;

    final cleanText = textCtrl.text.trim();

    if (cleanText.isEmpty) return;

    final parsedCount =
        int.tryParse(countCtrl.text.trim()) ?? 1;

    final safeCount = parsedCount < 1 ? 1 : parsedCount;

    final cleanReward = rewardCtrl.text.trim();

    final currentList = List<AdhkarEntryRecord>.from(
      _entriesByFileKey[spec.key] ?? const [],
    );

    if (existing == null) {
      currentList.add(
        AdhkarEntryRecord(
          id: 'custom_${spec.key}_${DateTime.now().millisecondsSinceEpoch}',
          fileKey: spec.key,
          text: cleanText,
          count: safeCount,
          reward: cleanReward,
        ),
      );
    } else {
      final idx = currentList.indexWhere(
        (e) => e.id == existing.id,
      );

      if (idx != -1) {
        final target = currentList[idx];

        currentList[idx] = target.copyWith(
          id: target.id.startsWith('custom_')
              ? target.id
              : 'custom_${target.id}_${DateTime.now().millisecondsSinceEpoch}',
          text: cleanText,
          count: safeCount,
          reward: cleanReward,
        );
      }
    }

    setState(() {
      _entriesByFileKey[spec.key] = currentList;
    });

    await _persistCustomEntries();
  }

  Future<void> _openAudioUrlDialog(
    AdhkarTextFileSpec spec,
  ) async {
    final urlCtrl = TextEditingController(
      text: _customAudioUrlsByFileKey[spec.key] ??
          spec.defaultAudioUrl ??
          '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('ربط/تعديل صوت (${spec.title})'),
          content: TextField(
            controller: urlCtrl,
            decoration: const InputDecoration(
              labelText: 'رابط الصوت (MP3) أو اتركه للملف الافتراضي',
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
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;

    final val = urlCtrl.text.trim();

    setState(() {
      if (val.isEmpty) {
        _customAudioUrlsByFileKey.remove(spec.key);
      } else {
        _customAudioUrlsByFileKey[spec.key] = val;
      }
    });

    await _persistCustomAudios();
  }

  void _showLinkVerificationSheet(
    BuildContext context,
    Color primary,
  ) {
    final linkedCount =
        _fileLinkedStatus.values.where((isLinked) => isLinked).length;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'فحص صحة ربط الـ 11 ملفاً نصياً والصوتيات الأربعة',
                style: TextStyle(
                  fontFamily: widget.fontFamily,
                  fontWeight: FontWeight.bold,
                  fontSize: 15.5 * widget.appFontScale,
                  color: primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'الملفات النصية المرتبطة فعلياً: '
                '$linkedCount من ${_elevenTextFiles.length}',
                style: TextStyle(
                  fontFamily: widget.fontFamily,
                  fontSize: 13,
                ),
              ),
              const Divider(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _elevenTextFiles.length,
                  itemBuilder: (_, idx) {
                    final spec = _elevenTextFiles[idx];

                    final linked =
                        _fileLinkedStatus[spec.key] ?? false;

                    final countItems =
                        (_entriesByFileKey[spec.key] ?? const []).length;

                    final audioInfo = spec.hasDedicatedTopAudio
                        ? 'صوت: ${spec.reciterName}'
                        : 'بدون صوت افتراضي';

                    return ListTile(
                      dense: true,
                      leading: Icon(
                        linked
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        color: linked ? Colors.green : Colors.orange,
                      ),
                      title: Text(
                        '${idx + 1}. ${spec.title} '
                        '(${spec.fileName})',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                        ),
                      ),
                      subtitle: Text(
                        'الأذكار: $countItems • $audioInfo',
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          fontSize: 11.5,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final primary = Theme.of(context).colorScheme.primary;

    final gold = isDark
        ? AppColors.darkGold
        : AppColors.warmGold;

    final cardColor = Theme.of(context).cardColor;

    final textColor = isDark
        ? AppColors.darkText
        : AppColors.lightText;

    final subColor = isDark
        ? AppColors.darkSubtext
        : AppColors.lightSubtext;

    final safeIdx = _selectedIndex
        .clamp(0, _elevenTextFiles.length - 1)
        .toInt();

    final activeSpec = _elevenTextFiles[safeIdx];

    final entries =
        _entriesByFileKey[activeSpec.key] ?? const [];

    final isFileLinked =
        _fileLinkedStatus[activeSpec.key] ?? false;

    final resolvedPath =
        _resolvedFilePaths[activeSpec.key] ?? activeSpec.fileName;

    final topAudioKey = 'top_${activeSpec.key}';

    final isTopPlaying = _playingKey == topAudioKey;

    return Column(
      children: [
        SizedBox(
          height: 52,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            scrollDirection: Axis.horizontal,
            itemCount: _elevenTextFiles.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final spec = _elevenTextFiles[i];

              return ChoiceChip(
                label: Text(
                  '${i + 1}. ${spec.title}',
                  style: TextStyle(
                    fontFamily: widget.fontFamily,
                    fontSize: 12 * widget.appFontScale,
                  ),
                ),
                selected: i == safeIdx,
                onSelected: (_) {
                  setState(() => _selectedIndex = i);
                },
              );
            },
          ),
        ),

        Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: primary.withOpacity(0.22),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    isFileLinked
                        ? Icons.link_rounded
                        : Icons.link_off_rounded,
                    size: 18,
                    color: isFileLinked
                        ? Colors.green
                        : gold,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'الملف: $resolvedPath',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: widget.fontFamily,
                        fontSize: 11.5 * widget.appFontScale,
                        color: subColor,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        _showLinkVerificationSheet(context, primary),
                    icon: const Icon(
                      Icons.verified_outlined,
                      size: 16,
                    ),
                    label: const Text('فحص الربط'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        _openAddOrEditDhikrDialog(activeSpec),
                    icon: const Icon(
                      Icons.add_rounded,
                      size: 17,
                    ),
                    label: const Text('إضافة'),
                  ),
                ],
              ),

              if (activeSpec.hasDedicatedTopAudio) ...[
                const Divider(height: 14),
                Row(
                  children: [
                    Icon(
                      Icons.headphones_rounded,
                      color: gold,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeSpec.audioTitle!,
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontWeight: FontWeight.bold,
                              fontSize:
                                  13 * widget.appFontScale,
                              color: textColor,
                            ),
                          ),
                          Text(
                            'القارئ: ${activeSpec.reciterName}',
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontSize:
                                  11.5 * widget.appFontScale,
                              color: gold,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'تعديل رابط الصوت',
                      icon: Icon(
                        Icons.edit_note_rounded,
                        color: primary,
                      ),
                      onPressed: () =>
                          _openAudioUrlDialog(activeSpec),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isTopPlaying
                            ? Colors.red.shade700
                            : primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          _toggleDedicatedTopAudio(activeSpec),
                      icon: Icon(
                        isTopPlaying
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        isTopPlaying ? 'إيقاف' : 'تشغيل',
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : entries.isEmpty
                  ? Center(
                      child: Text(
                        'لا توجد أذكار مسجلة في هذا الملف حالياً، '
                        'يمكنك الضغط على «إضافة».',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: widget.fontFamily,
                          color: subColor,
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        12,
                        4,
                        12,
                        16,
                      ),
                      itemCount: entries.length,
                      itemBuilder: (_, idx) {
                        final item = entries[idx];

                        return Card(
                          color: cardColor,
                          margin: const EdgeInsets.only(
                            bottom: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  item.text,
                                  style: GoogleFonts.amiri(
                                    fontSize:
                                        19.5 * widget.appFontScale,
                                    height: 1.75,
                                    color: textColor,
                                  ),
                                ),

                                if (item.reward.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    item.reward,
                                    style: TextStyle(
                                      fontFamily: widget.fontFamily,
                                      fontSize:
                                          12 * widget.appFontScale,
                                      color: subColor,
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 10),

                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'التكرار: ${item.count}',
                                      style: TextStyle(
                                        fontFamily: widget.fontFamily,
                                        fontWeight: FontWeight.bold,
                                        color: primary,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        TextButton.icon(
                                          onPressed: () =>
                                              _openAddOrEditDhikrDialog(
                                            activeSpec,
                                            existing: item,
                                          ),
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                          ),
                                          label: const Text('تعديل'),
                                        ),
                                        TextButton.icon(
                                          onPressed:
                                              widget.onDhikrDone,
                                          icon: const Icon(
                                            Icons.check_circle_outline,
                                            size: 18,
                                          ),
                                          label: const Text('تم'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
