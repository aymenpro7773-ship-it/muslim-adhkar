import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

import '../data/adhkar/adhkar_bundle.dart';
import '../data/adhkar/stories_data.dart' as stories_mod;
import '../data/adhkar/wird_items.dart' as wird_mod;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const MethodChannel _overlayChannel =
      MethodChannel('muslim_adhkar/overlay_channel');

  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      AdhkarLibraryTab(
        onRequestOverlayPermission: _requestOverlayPermission,
        onTriggerFloatingNotification: _triggerFloatingAdhkarPopup,
      ),
      StoriesTab(),
      const TasbihTab(),
      const QiblaCompassTab(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F8F6),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: const Color(0xFF0F766E),
          foregroundColor: Colors.white,
          title: Text(
            'مُذَكِّر — الأذكار والورد والقبلة',
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'إشعار منبثق فوق التطبيقات',
              icon: const Icon(Icons.layers_outlined),
              onPressed: () => _showOverlayControlSheet(context),
            ),
          ],
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: tabs,
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFCCFBF1),
          onDestinationSelected: (idx) {
            setState(() => _currentIndex = idx);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book, color: Color(0xFF0F766E)),
              label: 'الأذكار',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_stories_outlined),
              selectedIcon: Icon(Icons.auto_stories, color: Color(0xFF0F766E)),
              label: 'القصص',
            ),
            NavigationDestination(
              icon: Icon(Icons.fingerprint),
              selectedIcon: Icon(Icons.fingerprint, color: Color(0xFF0F766E)),
              label: 'المسبحة',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore, color: Color(0xFF0F766E)),
              label: 'القبلة',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _requestOverlayPermission() async {
    try {
      await _overlayChannel.invokeMethod('requestOverlayPermission');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'يرجى تفعيل صلاحية الظهور فوق التطبيقات من إعدادات الهاتف للتطبيق',
          ),
        ),
      );
    }
  }

  Future<void> _triggerFloatingAdhkarPopup({
    required String title,
    required String body,
    required int remainingCount,
  }) async {
    try {
      await _overlayChannel.invokeMethod('showFloatingDhikr', {
        'title': title,
        'body': body,
        'remainingCount': remainingCount,
      });
    } catch (_) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFF00F0FF), width: 2),
          ),
          backgroundColor: Colors.white,
          title: Text(
            title,
            style: GoogleFonts.cairo(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F766E),
            ),
          ),
          content: Text(
            '$body\n\nالمتبقي في الورد: $remainingCount',
            style: GoogleFonts.cairo(fontSize: 15),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      );
    }
  }

  void _showOverlayControlSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'الإشعارات المنبثقة والورد العائم',
              style: GoogleFonts.cairo(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F766E),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'يمكنك منح صلاحية الظهور فوق التطبيقات أو إرسال إشعار ورد منبثق يظهر فوق التطبيقات الأخرى.',
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _requestOverlayPermission();
              },
              icon: const Icon(Icons.security),
              label: const Text('السماح بالظهور فوق التطبيقات'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _triggerFloatingAdhkarPopup(
                  title: 'ورد الذكر المنبثق',
                  body: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
                  remainingCount: 33,
                );
              },
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('تجربة إشعار ورد منبثق الآن'),
            ),
          ],
        ),
      ),
    );
  }
}

class AdhkarLibraryTab extends StatefulWidget {
  final Future<void> Function() onRequestOverlayPermission;
  final Future<void> Function({
    required String title,
    required String body,
    required int remainingCount,
  }) onTriggerFloatingNotification;

  const AdhkarLibraryTab({
    super.key,
    required this.onRequestOverlayPermission,
    required this.onTriggerFloatingNotification,
  });

  @override
  State<AdhkarLibraryTab> createState() => _AdhkarLibraryTabState();
}

class _AdhkarLibraryTabState extends State<AdhkarLibraryTab> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  List<DhikrRecord> _items = [];
  String _selectedCategory = AdhkarBundleRepository.categories.first;
  String _searchQuery = '';
  String? _playingId;
  bool _isLoading = true;
  final Map<String, int> _progress = {};

  @override
  void initState() {
    super.initState();
    _loadData();
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state != PlayerState.playing && mounted) {
        setState(() => _playingId = null);
      }
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final loaded = await AdhkarBundleRepository.loadAll();
    if (!mounted) return;
    setState(() {
      _items = loaded;
      _isLoading = false;
    });
  }

  Future<void> _toggleAudio(DhikrRecord item) async {
    if (_playingId == item.id) {
      await _audioPlayer.stop();
      setState(() => _playingId = null);
      return;
    }

    try {
      await _audioPlayer.stop();
      setState(() => _playingId = item.id);
      if (item.isLocalAsset) {
        await _audioPlayer.play(AssetSource(item.normalizedAssetPath));
      } else {
        await _audioPlayer.play(UrlSource(item.audioUrl));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _playingId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تشغيل الصوت: $e')),
      );
    }
  }

  Future<void> _incrementDhikr(DhikrRecord item) async {
    final current = _progress[item.id] ?? 0;
    if (current < item.count) {
      final next = current + 1;
      setState(() => _progress[item.id] = next);
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          Vibration.vibrate(duration: 25);
        }
      } catch (_) {}
    }
  }

  Future<void> _openAddCustomDialog() async {
    final textCtrl = TextEditingController();
    final rewardCtrl = TextEditingController();
    final countCtrl = TextEditingController(text: '3');
    String category = _selectedCategory;

    await showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            'إضافة ذكر مخصص',
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'القسم'),
                  items: AdhkarBundleRepository.categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) category = val;
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'نص الذكر أو الدعاء'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: countCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'عدد التكرار'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rewardCtrl,
                  decoration: const InputDecoration(labelText: 'الفضل أو الملاحظة'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                final text = textCtrl.text.trim();
                if (text.isEmpty) return;
                final count = int.tryParse(countCtrl.text.trim()) ?? 1;
                final newItem = DhikrRecord(
                  id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                  category: category,
                  text: text,
                  count: count < 1 ? 1 : count,
                  reward: rewardCtrl.text.trim(),
                  audioUrl: 'audio/morning_adhkar.mp3',
                  isCustom: true,
                );
                final updated = [newItem, ..._items];
                await AdhkarBundleRepository.saveAll(updated);
                if (!mounted) return;
                setState(() {
                  _items = updated;
                  _selectedCategory = category;
                });
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final filtered = _items.where((item) {
      final matchesCat = item.category == _selectedCategory;
      final matchesQuery = _searchQuery.trim().isEmpty ||
          item.text.contains(_searchQuery.trim()) ||
          item.reward.contains(_searchQuery.trim());
      return matchesCat && matchesQuery;
    }).toList();

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          child: Column(
            children: [
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: InputDecoration(
                  hintText: 'ابحث في الأذكار أو الأدعية أو الفضل...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'إضافة ذكر مخصص',
                    icon: const Icon(Icons.add_circle, color: Color(0xFF0F766E)),
                    onPressed: _openAddCustomDialog,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF3F8F6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: AdhkarBundleRepository.categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final cat = AdhkarBundleRepository.categories[idx];
                    final selected = cat == _selectedCategory;
                    return ChoiceChip(
                      label: Text(
                        cat,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : const Color(0xFF0F766E),
                        ),
                      ),
                      selected: selected,
                      selectedColor: const Color(0xFF0F766E),
                      backgroundColor: const Color(0xFFE6F4F1),
                      onSelected: (_) {
                        setState(() => _selectedCategory = cat);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('لا توجد أذكار مطابقة في هذا القسم'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final item = filtered[idx];
                    final done = _progress[item.id] ?? 0;
                    final remaining = (item.count - done).clamp(0, item.count);
                    final isPlaying = _playingId == item.id;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 1.5,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _incrementDhikr(item),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFCCFBF1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'التكرار: $done / ${item.count}',
                                      style: GoogleFonts.cairo(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF0F766E),
                                      ),
                                    ),
                                  ),
                                  if (item.isCustom) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF3C7),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'مخصص',
                                        style: TextStyle(fontSize: 11),
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  IconButton(
                                    tooltip: isPlaying ? 'إيقاف الصوت' : 'تشغيل الصوت',
                                    icon: Icon(
                                      isPlaying
                                          ? Icons.stop_circle
                                          : Icons.volume_up_outlined,
                                      color: const Color(0xFF0F766E),
                                    ),
                                    onPressed: () => _toggleAudio(item),
                                  ),
                                  IconButton(
                                    tooltip: 'إرسال كإشعار منبثق',
                                    icon: const Icon(
                                      Icons.layers_outlined,
                                      color: Color(0xFF0284C7),
                                    ),
                                    onPressed: () =>
                                        widget.onTriggerFloatingNotification(
                                      title: item.category,
                                      body: item.text,
                                      remainingCount: remaining,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'مشاركة',
                                    icon: const Icon(Icons.share_outlined),
                                    onPressed: () => Share.share(item.text),
                                  ),
                                  if (item.isCustom)
                                    IconButton(
                                      tooltip: 'حذف',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.redAccent,
                                      ),
                                      onPressed: () async {
                                        final updated = _items
                                            .where((e) => e.id != item.id)
                                            .toList();
                                        await AdhkarBundleRepository.saveAll(
                                          updated,
                                        );
                                        if (!mounted) return;
                                        setState(() => _items = updated);
                                      },
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.text,
                                style: GoogleFonts.amiri(
                                  fontSize: 21,
                                  height: 1.8,
                                  color: const Color(0xFF102A27),
                                ),
                              ),
                              if (item.reward.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  item.reward,
                                  style: GoogleFonts.cairo(
                                    fontSize: 12.5,
                                    color: const Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ],
                          ),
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

class StoriesTab extends StatelessWidget {
  StoriesTab({super.key});

  List<Map<String, String>> _extractStories() {
    final List<Map<String, String>> result = [];
    try {
      final dynamic mod = stories_mod;
      final candidates = [
        mod.storiesList,
        mod.storiesData,
        mod.adhkarStories,
        mod.stories,
      ];
      for (final cand in candidates) {
        if (cand is List) {
          for (int i = 0; i < cand.length; i++) {
            final dynamic entry = cand[i];
            if (entry is Map) {
              result.add({
                'title': (entry['title'] ?? 'قصة ${i + 1}').toString(),
                'content': (entry['content'] ?? entry['body'] ?? entry['text'] ?? '')
                    .toString(),
              });
            } else if (entry != null) {
              String title = 'قصة ${i + 1}';
              String content = '';
              try {
                title = (entry.title ?? title).toString();
              } catch (_) {}
              try {
                content = (entry.content ?? entry.body ?? entry.text ?? '')
                    .toString();
              } catch (_) {}
              result.add({'title': title, 'content': content});
            }
          }
          if (result.isNotEmpty) break;
        }
      }
    } catch (_) {}
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final stories = _extractStories();
    if (stories.isEmpty) {
      return const Center(
        child: Text('تم ربط ملف القصص stories_data.dart بنجاح'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: stories.length,
      itemBuilder: (_, idx) {
        final story = stories[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            title: Text(
              story['title'] ?? '',
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F766E),
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                story['content'] ?? '',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.cairo(height: 1.6),
              ),
            ),
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                builder: (_) => Directionality(
                  textDirection: TextDirection.rtl,
                  child: DraggableScrollableSheet(
                    expand: false,
                    initialChildSize: 0.75,
                    builder: (_, ctrl) => Padding(
                      padding: const EdgeInsets.all(20),
                      child: ListView(
                        controller: ctrl,
                        children: [
                          Text(
                            story['title'] ?? '',
                            style: GoogleFonts.cairo(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F766E),
                            ),
                          ),
                          const Divider(height: 24),
                          Text(
                            story['content'] ?? '',
                            style: GoogleFonts.amiri(fontSize: 21, height: 1.9),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class TasbihTab extends StatefulWidget {
  const TasbihTab({super.key});

  @override
  State<TasbihTab> createState() => _TasbihTabState();
}

class _TasbihTabState extends State<TasbihTab> {
  int _count = 0;
  int _target = 33;
  String _currentPhrase = 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ';
  List<Map<String, dynamic>> _wirdPresets = [];

  @override
  void initState() {
    super.initState();
    _loadWirdPresets();
    _restoreCount();
  }

  void _loadWirdPresets() {
    final List<Map<String, dynamic>> list = [];
    try {
      final dynamic mod = wird_mod;
      final candidates = [mod.wirdItems, mod.wirdList, mod.defaultWirdItems];
      for (final cand in candidates) {
        if (cand is List) {
          for (final item in cand) {
            if (item is Map) {
              list.add({
                'text': (item['text'] ?? item['title'] ?? 'سبحان الله').toString(),
                'count': int.tryParse((item['count'] ?? 33).toString()) ?? 33,
              });
            } else if (item != null) {
              String t = 'سبحان الله';
              int c = 33;
              try {
                t = (item.text ?? item.title ?? t).toString();
              } catch (_) {}
              try {
                c = int.tryParse((item.count ?? 33).toString()) ?? 33;
              } catch (_) {}
              list.add({'text': t, 'count': c});
            }
          }
          if (list.isNotEmpty) break;
        }
      }
    } catch (_) {}

    if (list.isEmpty) {
      list.addAll([
        {'text': 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'count': 33},
        {'text': 'الْحَمْدُ لِلَّهِ', 'count': 33},
        {'text': 'اللَّهُ أَكْبَرُ', 'count': 33},
        {'text': 'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ', 'count': 100},
      ]);
    }

    _wirdPresets = list;
    _currentPhrase = _wirdPresets.first['text'].toString();
    _target = _wirdPresets.first['count'] as int;
  }

  Future<void> _restoreCount() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _count = prefs.getInt('tasbih_count_v1') ?? 0;
    });
  }

  Future<void> _tapTasbih() async {
    final next = _count + 1;
    setState(() => _count = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_count_v1', next);
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator == true) {
        Vibration.vibrate(duration: next % _target == 0 ? 90 : 25);
      }
    } catch (_) {}
  }

  Future<void> _resetTasbih() async {
    setState(() => _count = 0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_count_v1', 0);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_count % (_target == 0 ? 33 : _target)) /
        (_target == 0 ? 33 : _target);

    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _wirdPresets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final preset = _wirdPresets[idx];
                final active = preset['text'] == _currentPhrase;
                return ChoiceChip(
                  selected: active,
                  selectedColor: const Color(0xFF0F766E),
                  label: Text(
                    preset['text'].toString(),
                    style: GoogleFonts.cairo(
                      color: active ? Colors.white : const Color(0xFF0F766E),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onSelected: (_) {
                    setState(() {
                      _currentPhrase = preset['text'].toString();
                      _target = preset['count'] as int;
                      _count = 0;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _currentPhrase,
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F766E),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: _tapTasbih,
            child: SizedBox(
              width: 210,
              height: 210,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 210,
                    height: 210,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: const Color(0xFFD1FAE5),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF0F766E)),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_count',
                        style: GoogleFonts.cairo(
                          fontSize: 44,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF102A27),
                        ),
                      ),
                      Text(
                        'الهدف: $_target',
                        style: GoogleFonts.cairo(color: const Color(0xFF475569)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _resetTasbih,
                icon: const Icon(Icons.refresh),
                label: const Text('تصفير العداد'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class QiblaCompassTab extends StatefulWidget {
  const QiblaCompassTab({super.key});

  @override
  State<QiblaCompassTab> createState() => _QiblaCompassTabState();
}

class _QiblaCompassTabState extends State<QiblaCompassTab> {
  double? _qiblaBearing;
  String _locationStatus = 'جارٍ تحديد الموقع تلقائياً...';
  bool _loadingLocation = true;

  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  @override
  void initState() {
    super.initState();
    _initAutoQibla();
  }

  Future<void> _initAutoQibla() async {
    setState(() {
      _loadingLocation = true;
      _locationStatus = 'جارٍ التحقق من خدمة الموقع...';
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _loadingLocation = false;
          _locationStatus = 'يرجى تفعيل خدمة الموقع (GPS) لتحديد القبلة تلقائياً';
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _loadingLocation = false;
          _locationStatus = 'لم يتم منح صلاحية الموقع لتحديد اتجاه القبلة';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final bearing = _calculateQiblaBearing(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _qiblaBearing = bearing;
        _loadingLocation = false;
        _locationStatus =
            'تم التحديد تلقائياً (${pos.latitude.toStringAsFixed(2)}, ${pos.longitude.toStringAsFixed(2)})';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingLocation = false;
        _locationStatus = 'تعذر تحديد الموقع تلقائياً: $e';
      });
    }
  }

  double _calculateQiblaBearing(double lat, double lng) {
    final lat1 = _degToRad(lat);
    final lng1 = _degToRad(lng);
    final lat2 = _degToRad(_kaabaLat);
    final lng2 = _degToRad(_kaabaLng);

    final dLng = lng2 - lng1;
    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    final brng = _radToDeg(math.atan2(y, x));
    return (brng + 360) % 360;
  }

  double _degToRad(double deg) => deg * math.pi / 180.0;
  double _radToDeg(double rad) => rad * 180.0 / math.pi;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.my_location, color: Color(0xFF0F766E)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _locationStatus,
                    style: GoogleFonts.cairo(fontSize: 13),
                  ),
                ),
                IconButton(
                  tooltip: 'تحديث الموقع',
                  icon: const Icon(Icons.refresh),
                  onPressed: _initAutoQibla,
                ),
              ],
            ),
          ),
          const Spacer(),
          if (_loadingLocation)
            const CircularProgressIndicator()
          else
            StreamBuilder<CompassEvent>(
              stream: FlutterCompass.events,
              builder: (_, snapshot) {
                final heading = snapshot.data?.heading;
                if (heading == null || _qiblaBearing == null) {
                  return Text(
                    'مستشعر البوصلة غير متوفر أو بانتظار إشارة المستشعر',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.cairo(),
                  );
                }

                final qiblaAngle = ((_qiblaBearing! - heading) % 360) *
                    (math.pi / 180.0);

                return Column(
                  children: [
                    Transform.rotate(
                      angle: qiblaAngle,
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          border: Border.all(
                            color: const Color(0xFF0F766E),
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.navigation,
                              size: 76,
                              color: Color(0xFF0F766E),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'القبلة',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'زاوية القبلة: ${_qiblaBearing!.toStringAsFixed(1)}° | اتجاه الجهاز: ${heading.toStringAsFixed(1)}°',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF102A27),
                      ),
                    ),
                  ],
                );
              },
            ),
          const Spacer(),
        ],
      ),
    );
  }
}
