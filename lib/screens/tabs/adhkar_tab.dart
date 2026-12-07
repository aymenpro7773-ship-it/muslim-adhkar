import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/adhkar/adhkar_bundle.dart';
import '../../services/notification_service.dart';
import '../../theme/app_theme.dart';

class AdhkarTextFileSpec {
  final String key;
  final String title;
  final String fileName;
  final String category;
  final String? audioTitle;
  final String? reciterName;
  final String? localAudioAsset;

  const AdhkarTextFileSpec({
    required this.key,
    required this.title,
    required this.fileName,
    required this.category,
    this.audioTitle,
    this.reciterName,
    this.localAudioAsset,
  });

  bool get hasDedicatedTopAudio =>
      audioTitle != null &&
      reciterName != null &&
      localAudioAsset != null;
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

  static const String _replacedEntriesKey =
      'azkari_replaced_adhkar_entries_v1';

  // كل قائمة مرتبطة بملفها الصوتي الخاص فقط (adhan_call.mp3 مستقل للأذان).
  static const List<AdhkarTextFileSpec> _adhkarFiles = [
    AdhkarTextFileSpec(
      key: 'morning',
      title: 'أذكار الصباح',
      category: 'أذكار الصباح',
      fileName: 'morning_adhkar.dart',
      audioTitle: 'أذكار الصباح',
      reciterName: 'مشاري العفاسي',
      localAudioAsset: 'audio/morning_adhkar.mp3',
    ),
    AdhkarTextFileSpec(
      key: 'evening',
      title: 'أذكار المساء',
      category: 'أذكار المساء',
      fileName: 'evening_adhkar.dart',
      audioTitle: 'أذكار المساء',
      reciterName: 'مشاري العفاسي',
      localAudioAsset: 'audio/evening_adhkar.mp3',
    ),
    AdhkarTextFileSpec(
      key: 'after_prayer',
      title: 'أذكار بعد الصلاة',
      category: 'أذكار بعد الصلاة',
      fileName: 'after_prayer_adhkar.dart',
    ),
    AdhkarTextFileSpec(
      key: 'ruqyah',
      title: 'الرقية الشرعية',
      category: 'الرقية الشرعية',
      fileName: 'ruqyah_adhkar.dart',
      audioTitle: 'الرقية الشرعية',
      reciterName: 'طارق محمد',
      localAudioAsset: 'audio/ruqyah.mp3',
    ),
    AdhkarTextFileSpec(
      key: 'friday_kahf',
      title: 'الكهف والجمعة',
      category: 'الكهف والجمعة',
      fileName: 'kahf_friday_adhkar.dart',
      audioTitle: 'سورة الكهف',
      reciterName: 'محمد ديبروف',
      localAudioAsset: 'audio/kahf_dibrov.mp3',
    ),
    AdhkarTextFileSpec(
      key: 'maathura',
      title: 'أدعية مأثورة',
      category: 'أدعية مأثورة',
      fileName: 'maathura_supplications.dart',
    ),
    AdhkarTextFileSpec(
      key: 'istikhara',
      title: 'الاستخارة',
      category: 'الاستخارة',
      fileName: 'istikhara_adhkar.dart',
    ),
    AdhkarTextFileSpec(
      key: 'travel',
      title: 'دعاء السفر',
      category: 'دعاء السفر',
      fileName: 'travel_adhkar.dart',
    ),
    AdhkarTextFileSpec(
      key: 'my_notifications',
      title: 'أذكاري',
      category: 'أذكاري',
      fileName: 'adhkar_my_notifications.dart',
    ),
  ];

  StreamSubscription<ExternalAudioSession?>? _audioSessionSub;

  int _selectedIndex = 0;

  bool _loading = true;
  bool _isPaused = false;

  Map<String, bool> _fileLinkedStatus = {};
  Map<String, String> _resolvedFilePaths = {};

  Map<String, List<AdhkarEntryRecord>> _entriesByFileKey = {};

  Map<String, String> _customAudioUrlsByFileKey = {};

  Map<String, List<AdhkarEntryRecord>> _unmappedLegacyEntries = {};

  Map<String, List<String>> _replacedBaseIds = {};

  String? _playingKey;

  void _syncFromExternalSession(ExternalAudioSession? session) {
    if (!mounted) return;
    if (session == null) {
      setState(() {
        _playingKey = null;
        _isPaused = false;
      });
      return;
    }

    final matchingSpec = _adhkarFiles.where(
      (s) => s.hasDedicatedTopAudio && s.audioTitle == session.title,
    );

    if (matchingSpec.isNotEmpty) {
      setState(() {
        _playingKey = 'top_${matchingSpec.first.key}';
        _isPaused = !session.isPlaying;
      });
    }
  }

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.initialCategoryIndex
        .clamp(0, _adhkarFiles.length - 1)
        .toInt();

    _loadAllAdhkar();
    _syncFromExternalSession(NotificationService.currentAudioSession);

    _audioSessionSub = NotificationService.audioSessionStream.listen(
      _syncFromExternalSession,
    );
  }

  @override
  void didUpdateWidget(covariant AdhkarTab oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialCategoryIndex !=
        widget.initialCategoryIndex) {
      setState(() {
        _selectedIndex = widget.initialCategoryIndex
            .clamp(0, _adhkarFiles.length - 1)
            .toInt();
      });
    }
  }

  @override
  void dispose() {
    _audioSessionSub?.cancel();
    super.dispose();
  }

  String _keyForCategory(String category) {
    for (final spec in _adhkarFiles) {
      if (spec.category == category) {
        return spec.key;
      }
    }

    return '';
  }

  Future<void> _loadAllAdhkar() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      final defaultBundle =
          AdhkarBundleRepository.buildDefaultBundle();

      final entriesMap = <String, List<AdhkarEntryRecord>>{};

      for (final spec in _adhkarFiles) {
        entriesMap[spec.key] = [];
      }

      for (final item in defaultBundle) {
        final key = _keyForCategory(item.category);

        if (key.isEmpty) continue;

        entriesMap[key]!.add(
          AdhkarEntryRecord(
            id: item.id,
            fileKey: key,
            text: item.text,
            count: item.count,
            reward: item.reward,
          ),
        );
      }

      final customEntriesByKey =
          <String, List<AdhkarEntryRecord>>{};

      final customEntriesRaw =
          prefs.getString(_customEntriesKey);

      if (customEntriesRaw != null &&
          customEntriesRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(customEntriesRaw);

          if (decoded is Map) {
            decoded.forEach((key, value) {
              if (value is! List) return;

              final list = <AdhkarEntryRecord>[];

              for (final item in value) {
                if (item is Map) {
                  list.add(
                    AdhkarEntryRecord.fromJson(
                      Map<String, dynamic>.from(item),
                      key.toString(),
                    ),
                  );
                }
              }

              customEntriesByKey[key.toString()] = list;
            });
          }
        } catch (_) {}
      }

      final unmapped = <String, List<AdhkarEntryRecord>>{};

      for (final entry in customEntriesByKey.entries) {
        final isKnown = _adhkarFiles.any(
          (spec) => spec.key == entry.key,
        );

        if (!isKnown) {
          unmapped[entry.key] = entry.value;
        }
      }

      for (final spec in _adhkarFiles) {
        final customItems =
            customEntriesByKey[spec.key] ?? [];

        entriesMap[spec.key]!.addAll(customItems);
      }

      final replaced = <String, List<String>>{};

      final replacedRaw = prefs.getString(_replacedEntriesKey);

      if (replacedRaw != null) {
        try {
          final decoded = jsonDecode(replacedRaw);

          if (decoded is Map) {
            decoded.forEach((key, value) {
              if (value is List) {
                replaced[key.toString()] =
                    value.map((e) => e.toString()).toList();
              }
            });
          }
        } catch (_) {}
      }

      for (final spec in _adhkarFiles) {
        final hiddenIds = replaced[spec.key] ?? [];

        entriesMap[spec.key]!.removeWhere(
          (entry) =>
              hiddenIds.contains(entry.id) &&
              !entry.id.startsWith('custom_'),
        );
      }

      final customAudios = <String, String>{};

      final customAudiosRaw = prefs.getString(_customAudiosKey);

      if (customAudiosRaw != null &&
          customAudiosRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(customAudiosRaw);

          if (decoded is Map) {
            decoded.forEach((key, value) {
              if (value != null &&
                  value.toString().trim().isNotEmpty) {
                customAudios[key.toString()] =
                    value.toString().trim();
              }
            });
          }
        } catch (_) {}
      }

      final statusMap = <String, bool>{};
      final pathMap = <String, String>{};

      for (final spec in _adhkarFiles) {
        statusMap[spec.key] = true;

        pathMap[spec.key] =
            'lib/data/adhkar/${spec.fileName}';
      }

      if (!mounted) return;

      setState(() {
        _entriesByFileKey = entriesMap;
        _customAudioUrlsByFileKey = customAudios;
        _unmappedLegacyEntries = unmapped;
        _replacedBaseIds = replaced;

        _fileLinkedStatus = statusMap;
        _resolvedFilePaths = pathMap;

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر تحميل الأذكار: $e'),
        ),
      );
    }
  }

  Future<void> _persistCustomEntries() async {
    final prefs = await SharedPreferences.getInstance();

    final savedMap = <String, dynamic>{};

    for (final entry in _unmappedLegacyEntries.entries) {
      savedMap[entry.key] =
          entry.value.map((e) => e.toJson()).toList();
    }

    _entriesByFileKey.forEach((key, list) {
      final List> nativePrayers = [];

    _entriesByFileKey.forEach((key, list) {
      final serializedItems = <dynamic>[];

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

    await prefs.setString(
      _replacedEntriesKey,
      jsonEncode(_replacedBaseIds),
    );
  }

  Future<void> _persistCustomAudios() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _customAudiosKey,
      jsonEncode(_customAudioUrlsByFileKey),
    );
  }

  Future<void> _stopAudio() async {
    await NotificationService.stopAudioTrack();

    if (!mounted) return;

    setState(() {
      _playingKey = null;
      _isPaused = false;
    });
  }

  Future<void> _toggleDedicatedTopAudio(
    AdhkarTextFileSpec spec,
  ) async {
    if (!spec.hasDedicatedTopAudio) return;

    final key = 'top_${spec.key}';

    if (_playingKey == key && !_isPaused) {
      await NotificationService.pauseOrResumeAudioTrack();
      return;
    }

    if (_playingKey == key && _isPaused) {
      await NotificationService.pauseOrResumeAudioTrack();
      return;
    }

    try {
      final overrideUrl =
          _customAudioUrlsByFileKey[spec.key];

      await NotificationService.playAudioTrack(
        title: spec.audioTitle!,
        assetPath: (overrideUrl == null || overrideUrl.isEmpty)
            ? spec.localAudioAsset
            : null,
        url: (overrideUrl != null && overrideUrl.isNotEmpty)
            ? overrideUrl
            : null,
      );

      if (!mounted) return;

      setState(() {
        _playingKey = key;
        _isPaused = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _playingKey = null;
        _isPaused = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تعذر تشغيل صوت ${spec.title}. '
            'تأكد من وجود الملف الصوتي في assets/audio.',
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
          id: 'custom_${spec.key}_${DateTime.now().microsecondsSinceEpoch}',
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

        final newId = target.id.startsWith('custom_')
            ? target.id
            : 'custom_${target.id}_${DateTime.now().microsecondsSinceEpoch}';

        if (!target.id.startsWith('custom_')) {
          final hidden = List<String>.from(
            _replacedBaseIds[spec.key] ?? [],
          );

          if (!hidden.contains(target.id)) {
            hidden.add(target.id);
          }

          _replacedBaseIds[spec.key] = hidden;
        }

        currentList[idx] = target.copyWith(
          id: newId,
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
      text: _customAudioUrlsByFileKey[spec.key] ?? '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('ربط أو تعديل صوت (${spec.title})'),
          content: TextField(
            controller: urlCtrl,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'رابط الصوت MP3',
              hintText: 'https://example.com/audio.mp3',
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

    if (val.isNotEmpty) {
      final uri = Uri.tryParse(val);

      if (uri == null ||
          !(uri.scheme == 'http' || uri.scheme == 'https')) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('الرابط غير صالح. أدخل رابط HTTP أو HTTPS.'),
          ),
        );

        return;
      }
    }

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
        _fileLinkedStatus.values.where((e) => e).length;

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
                'فحص ربط ملفات الأذكار',
                style: TextStyle(
                  fontFamily: widget.fontFamily,
                  fontWeight: FontWeight.bold,
                  fontSize: 15.5 * widget.appFontScale,
                  color: primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'الملفات المرتبطة: '
                '$linkedCount من ${_adhkarFiles.length}',
                style: const TextStyle(fontSize: 13),
              ),
              const Divider(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _adhkarFiles.length,
                  itemBuilder: (_, idx) {
                    final spec = _adhkarFiles[idx];

                    final linked =
                        _fileLinkedStatus[spec.key] ?? false;

                    final countItems =
                        (_entriesByFileKey[spec.key] ?? const []).length;

                    final audioInfo = spec.hasDedicatedTopAudio
                        ? 'صوت: ${spec.reciterName}'
                        : 'بدون مشغل صوت';

                    return ListTile(
                      dense: true,
                      leading: Icon(
                        linked
                            ? Icons.check_circle_rounded
                            : Icons.error_outline_rounded,
                        color: linked ? Colors.green : Colors.red,
                      ),
                      title: Text(
                        '${idx + 1}. ${spec.title}',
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
        .clamp(0, _adhkarFiles.length - 1)
        .toInt();

    final activeSpec = _adhkarFiles[safeIdx];

    final entries =
        _entriesByFileKey[activeSpec.key] ?? const [];

    final isFileLinked =
        _fileLinkedStatus[activeSpec.key] ?? false;

    final resolvedPath =
        _resolvedFilePaths[activeSpec.key] ??
            activeSpec.fileName;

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
            itemCount: _adhkarFiles.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final spec = _adhkarFiles[i];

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
                    color: isFileLinked ? Colors.green : gold,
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
                            'تشغيل صوت ${activeSpec.audioTitle!}',
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontWeight: FontWeight.bold,
                              fontSize: 13 * widget.appFontScale,
                              color: textColor,
                            ),
                          ),
                          Text(
                            'القارئ: ${activeSpec.reciterName}',
                            style: TextStyle(
                              fontFamily: widget.fontFamily,
                              fontSize: 11.5 * widget.appFontScale,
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
                            ? Colors.orange.shade800
                            : primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          _toggleDedicatedTopAudio(activeSpec),
                      icon: Icon(
                        isTopPlaying && !_isPaused
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        isTopPlaying && !_isPaused
                            ? 'إيقاف مؤقت'
                            : isTopPlaying && _isPaused
                                ? 'استئناف'
                                : 'تشغيل',
                      ),
                    ),
                    if (isTopPlaying)
                      IconButton(
                        tooltip: 'إيقاف الصوت',
                        onPressed: _stopAudio,
                        icon: const Icon(
                          Icons.stop_circle_outlined,
                          color: Colors.red,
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
                        'لا توجد أذكار مسجلة في هذا القسم حالياً، '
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
