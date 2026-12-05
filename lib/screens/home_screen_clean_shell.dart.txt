import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';
import '../data/stories_data.dart';
import '../main.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

class StoryItem {
  final String category;
  final String title;
  final String summary;
  final String lesson;

  const StoryItem({
    required this.category,
    required this.title,
    required this.summary,
    this.lesson = '',
  });
}

const List<StoryItem> dailyStories = [
  StoryItem(
    category: 'البر والإحسان',
    title: 'بر الوالدين وباب التوفيق',
    summary:
        'دعوة راضية من قلب والد أو والدة تسبق السعي وتبارك الخطوات، وتفتح أبواب الخير والسكينة في الدنيا والآخرة.',
    lesson: 'بر الوالدين بالكلمة الطيبة والاهتمام الدائم أساس البركة في الرزق والعمل.',
  ),
  StoryItem(
    category: 'الذكر والسكينة',
    title: 'أثر الكلمة الطيبة في طمأنينة القلب',
    summary:
        'المداومة على ذكر الله في الصباح والمساء تهدئ النفس وتزيل هموم اليوم وتجعل القلب عامراً بالرضا.',
    lesson: 'اجعل للذكر وقتاً ثابتاً كل يوم مهما انشغلت.',
  ),
  StoryItem(
    category: 'الصبر والفرج',
    title: 'بعد العسر يسراً',
    summary:
        'من أحسن الظن بربه وصبر على البلاء رأى لطف الله في تفاصيل يومه ولو بعد حين.',
    lesson: 'اليقين بالله يحوّل الشدة إلى ثبات وأمل.',
  ),
];


class CleanArabicTypography {
  static TextStyle heading({
    double fontSize = 18,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double height = 1.35,
  }) {
    return GoogleFonts.tajawal(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle body({
    double fontSize = 15,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
    double height = 1.65,
  }) {
    return GoogleFonts.tajawal(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  static TextStyle dhikr({
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double height = 1.9,
  }) {
    return GoogleFonts.amiri(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }
}

class AdhkarStandaloneWindow extends StatelessWidget {
  final int initialTabIndex;

  const AdhkarStandaloneWindow({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "نافذة الأذكار",
          style: CleanArabicTypography.heading(),
        ),
      ),
      body: AdhkarLibraryTab(
        initialTabIndex: initialTabIndex,
        showOpenWindowButton: false,
      ),
    );
  }
}

class DailyWirdPlanScreen extends StatefulWidget {
  const DailyWirdPlanScreen({super.key});

  @override
  State<DailyWirdPlanScreen> createState() => _DailyWirdPlanScreenState();
}

class _DailyWirdPlanScreenState extends State<DailyWirdPlanScreen> {
  final TextEditingController _wirdController = TextEditingController();
  int _targetCount = 33;
  int _doneToday = 0;
  List<bool> _thirtyDaysPlan = List<bool>.filled(30, false);

  static const List<String> _presets = [
    "سبحان الله وبحمده",
    "أستغفر الله العظيم وأتوب إليه",
    "الحمد لله رب العالمين",
    "اللهم صل وسلم على نبينا محمد",
    "لا إله إلا الله وحده لا شريك له",
  ];

  @override
  void initState() {
    super.initState();
    _loadWirdState();
  }

  Future<void> _loadWirdState() async {
    final prefs = await SharedPreferences.getInstance();
    final String savedText =
        prefs.getString('daily_wird_text') ?? _presets.first;
    final int savedTarget =
        (prefs.getInt('daily_wird_count') ?? 33).clamp(1, 10000);
    final int savedDone = prefs.getInt('daily_wird_done') ?? 0;
    final String? savedPlanJson = prefs.getString('daily_wird_30_plan_v1');

    List<bool> plan = List<bool>.filled(30, false);
    if (savedPlanJson != null) {
      try {
        final decoded = json.decode(savedPlanJson);
        if (decoded is List && decoded.length == 30) {
          plan = decoded.map((e) => e == true).toList();
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _wirdController.text = savedText;
        _targetCount = savedTarget;
        _doneToday = savedDone;
        _thirtyDaysPlan = plan;
      });
    }
  }

  Future<void> _saveWirdState() async {
    final prefs = await SharedPreferences.getInstance();
    final String cleanText = _wirdController.text.trim().isEmpty
        ? _presets.first
        : _wirdController.text.trim();
    await prefs.setString('daily_wird_text', cleanText);
    await prefs.setInt('daily_wird_count', _targetCount);
    await prefs.setInt('daily_wird_done', _doneToday);
    await prefs.setString(
      'daily_wird_30_plan_v1',
      json.encode(_thirtyDaysPlan),
    );
  }

  @override
  void dispose() {
    _wirdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final int completedDaysCount =
        _thirtyDaysPlan.where((done) => done).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "ورد اليوم وخطة 30 يوماً",
          style: CleanArabicTypography.heading(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.18)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "اختر ورداً جاهزاً أو عدّل نص الورد:",
                    style: CleanArabicTypography.body(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _presets.map((p) {
                      return ChoiceChip(
                        label: Text(
                          p,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CleanArabicTypography.body(fontSize: 13),
                        ),
                        selected: _wirdController.text == p,
                        onSelected: (_) {
                          setState(() {
                            _wirdController.text = p;
                            _doneToday = 0;
                          });
                          _saveWirdState();
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _wirdController,
                    maxLines: 2,
                    style: CleanArabicTypography.dhikr(fontSize: 18),
                    decoration: const InputDecoration(
                      labelText: "نص الورد اليومي",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => _saveWirdState(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "عدد التكرار المطلوب:",
                        style: CleanArabicTypography.body(),
                      ),
                      DropdownButton<int>(
                        value: _targetCount,
                        items: const [10, 33, 50, 100, 300, 1000]
                            .map(
                              (n) => DropdownMenuItem(
                                value: n,
                                child: Text("$n مرة"),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _targetCount = val);
                            _saveWirdState();
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "المنجز اليوم: $_doneToday / $_targetCount",
                        style: CleanArabicTypography.body(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () async {
                              setState(() => _doneToday++);
                              await AdhkarStatsService.recordDhikr(
                                _wirdController.text,
                              );
                              _saveWirdState();
                            },
                            icon: const Icon(Icons.add_rounded),
                            label: const Text("تسبيح"),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () {
                              setState(() => _doneToday = 0);
                              _saveWirdState();
                            },
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "خطة 30 يوماً ($completedDaysCount / 30 يوم)",
            style: CleanArabicTypography.heading(fontSize: 16),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: 30,
            itemBuilder: (context, index) {
              final bool done = _thirtyDaysPlan[index];
              return InkWell(
                onTap: () {
                  setState(() => _thirtyDaysPlan[index] = !done);
                  _saveWirdState();
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: done
                        ? colorScheme.primary
                        : colorScheme.primary.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.primary.withOpacity(0.35),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    "${index + 1}",
                    style: TextStyle(
                      color: done ? Colors.white : colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  int _initialLibraryTabIndex = 0;

  void _openLibraryAt(int tabIndex) {
    setState(() {
      _initialLibraryTabIndex = tabIndex;
      _selectedIndex = 1;
    });
  }

  void _openStandaloneAdhkarWindow({int initialTabIndex = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            AdhkarStandaloneWindow(initialTabIndex: initialTabIndex),
      ),
    );
  }

  void _openWirdPage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DailyWirdPlanScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Widget> pages = <Widget>[
      TodayTab(
        onOpenMorningAdhkar: () => _openLibraryAt(0),
        onOpenEveningAdhkar: () => _openLibraryAt(1),
        onOpenAfterPrayerAdhkar: () => _openLibraryAt(2),
        onOpenQiblaAndPrayers: () => setState(() => _selectedIndex = 4),
        onOpenTasbeeh: () => setState(() => _selectedIndex = 2),
        onOpenAdhkarWindow: (tab) =>
            _openStandaloneAdhkarWindow(initialTabIndex: tab),
        onOpenWirdPage: _openWirdPage,
      ),
      AdhkarLibraryTab(
        key: ValueKey('library_tab_$_initialLibraryTabIndex'),
        initialTabIndex: _initialLibraryTabIndex,
        onOpenStandaloneWindow: () =>
            _openStandaloneAdhkarWindow(initialTabIndex: _initialLibraryTabIndex),
      ),
      const CounterTab(),
      const NotificationsTab(),
      SettingsTab(
        onOpenAdhkarWindow: () => _openStandaloneAdhkarWindow(initialTabIndex: 0),
        onOpenWirdPage: _openWirdPage,
        onOpenQibla: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => Scaffold(
                appBar: AppBar(
                  title: Text(
                    "بوصلة القبلة والمواقيت",
                    style: CleanArabicTypography.heading(),
                  ),
                ),
                body: const QiblaAndPrayerTab(),
              ),
            ),
          );
        },
      ),
    ];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0A1418) : null,
      body: pages[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF0E1B20)
              : Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: isDark
                  ? Colors.white.withOpacity(0.08)
                  : colorScheme.primary.withOpacity(0.12),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'اليوم',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book_rounded),
              label: 'الأذكار',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grain_outlined),
              activeIcon: Icon(Icons.grain_rounded),
              label: 'الحسابات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.notifications_none_rounded),
              activeIcon: Icon(Icons.notifications_rounded),
              label: 'التنبيهات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.tune_outlined),
              activeIcon: Icon(Icons.tune_rounded),
              label: 'المزيد',
            ),
          ],
          currentIndex: _selectedIndex,
          selectedItemColor: const Color(0xFF14B8A6),
          unselectedItemColor: isDark ? const Color(0xFF7B8E95) : Colors.grey[600],
          backgroundColor: Colors.transparent,
          type: BottomNavigationBarType.fixed,
          onTap: (int index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          elevation: 0,
          selectedLabelStyle: CleanArabicTypography.body(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: CleanArabicTypography.body(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _StoriesReaderSheet extends StatefulWidget {
  final StoryItem initialStory;

  const _StoriesReaderSheet({required this.initialStory});

  @override
  State<_StoriesReaderSheet> createState() => _StoriesReaderSheetState();
}

class _StoriesReaderSheetState extends State<_StoriesReaderSheet> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    final idx =
        dailyStories.indexWhere((s) => s.title == widget.initialStory.title);
    _currentIndex = idx >= 0 ? idx : 0;
  }

  @override
  Widget build(BuildContext context) {
    final StoryItem story = dailyStories[_currentIndex];
    final colorScheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      story.category,
                      style: CleanArabicTypography.body(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  Text(
                    "${_currentIndex + 1} / ${dailyStories.length}",
                    style:
                        CleanArabicTypography.body(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                story.title,
                style: CleanArabicTypography.heading(
                  color: colorScheme.primary,
                  fontSize: 19,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    Text(
                      story.summary,
                      style: CleanArabicTypography.body(
                          fontSize: 15.5, height: 1.8),
                    ),
                    if (story.lesson.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.secondary.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          "الفائدة: ${story.lesson}",
                          style: CleanArabicTypography.body(
                            color: colorScheme.secondary,
                            fontWeight: FontWeight.w700,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton.icon(
                    onPressed: _currentIndex > 0
                        ? () => setState(() => _currentIndex--)
                        : null,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text("السابقة"),
                  ),
                  ElevatedButton.icon(
                    onPressed: _currentIndex < dailyStories.length - 1
                        ? () => setState(() => _currentIndex++)
                        : null,
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text("التالية"),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class AzkariMosqueEmblem extends StatelessWidget {
  final String title;
  final String subtitle;

  const AzkariMosqueEmblem({
    super.key,
    this.title = "صباح الخير والبركة",
    this.subtitle = "ألا بذكر الله تطمئن القلوب",
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1A3A34), const Color(0xFF142925)]
              : [const Color(0xFF1F4E46), const Color(0xFF2B675C)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.all(
          color: const Color(0xFF2DD4BF).withOpacity(0.28),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFF132A26),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.mosque_rounded,
              color: Color(0xFF2DD4BF),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: CleanArabicTypography.heading(
                    fontSize: 21,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: CleanArabicTypography.dhikr(
                    fontSize: 16.5,
                    color: const Color(0xFFE2E8F0),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DhikrRecord {
  final String id;
  final String category;
  final String text;
  final int count;
  final String reward;
  final String audioUrl;
  final bool isCustom;

  const DhikrRecord({
    required this.id,
    required this.category,
    required this.text,
    required this.count,
    required this.reward,
    required this.audioUrl,
    this.isCustom = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'text': text,
        'count': count,
        'reward': reward,
        'audioUrl': audioUrl,
        'isCustom': isCustom,
      };

  factory DhikrRecord.fromJson(Map<String, dynamic> map, int index) {
    final String cat = (map['category'] ?? 'أدعية وأوراد').toString();
    final String parsedId =
        (map['id'] ?? 'dhikr_${index}_${cat.hashCode}').toString();
    return DhikrRecord(
      id: parsedId,
      category: cat,
      text: (map['text'] ?? '').toString(),
      count: int.tryParse((map['count'] ?? 1).toString()) ?? 1,
      reward: (map['reward'] ?? '').toString(),
      audioUrl: (map['audioUrl'] ?? 'https://server8.mp3quran.net/afs/112.mp3')
          .toString(),
      isCustom: map['isCustom'] == true || parsedId.startsWith('custom_'),
    );
  }
}

class AdhkarRepository {
  static const String _storageKey = 'custom_adhkar_list_v4';
  static const String _initializedKey = 'custom_adhkar_initialized_v4';

  static Future<List<DhikrRecord>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final bool initialized = prefs.getBool(_initializedKey) ?? false;
    final String? storedJson = prefs.getString(_storageKey);

    if (initialized && storedJson != null) {
      try {
        final decoded = json.decode(storedJson);
        if (decoded is List) {
          return List<DhikrRecord>.generate(
            decoded.length,
            (i) => DhikrRecord.fromJson(
              Map<String, dynamic>.from(decoded[i] as Map),
              i,
            ),
          );
        }
      } catch (_) {}
    }

    final List<DhikrRecord> seeded = _defaultSeed();
    await saveAll(seeded);
    return seeded;
  }

  static Future<void> saveAll(List<DhikrRecord> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(items.map((e) => e.toJson()).toList()),
    );
    await prefs.setBool(_initializedKey, true);
  }

  static Future<List<DhikrRecord>> restoreDefaults() async {
    final List<DhikrRecord> seeded = _defaultSeed();
    await saveAll(seeded);
    return seeded;
  }

  static List<DhikrRecord> _defaultSeed() {
    return const [
      DhikrRecord(
        id: 'm_1',
        category: 'أذكار الصباح',
        text:
            'أصبحنا وأصبح الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
        count: 1,
        reward: 'من أذكار الصباح المأثورة',
        audioUrl: 'https://server8.mp3quran.net/afs/001.mp3',
      ),
      DhikrRecord(
        id: 'm_2',
        category: 'أذكار الصباح',
        text: 'رضيت بالله ربا، وبالإسلام دينا، وبمحمد صلى الله عليه وسلم نبيا.',
        count: 3,
        reward: 'من أذكار الصباح المأثورة',
        audioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
      ),
      DhikrRecord(
        id: 'e_1',
        category: 'أذكار المساء',
        text:
            'أمسينا وأمسى الملك لله، والحمد لله، لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير.',
        count: 1,
        reward: 'من أذكار المساء المأثورة',
        audioUrl: 'https://server8.mp3quran.net/afs/114.mp3',
      ),
      DhikrRecord(
        id: 'e_2',
        category: 'أذكار المساء',
        text: 'أعوذ بكلمات الله التامات من شر ما خلق.',
        count: 3,
        reward: 'تحصين المساء',
        audioUrl: 'https://server8.mp3quran.net/afs/113.mp3',
      ),
      DhikrRecord(
        id: 'ap_1',
        category: 'أذكار بعد الصلاة',
        text:
            'أستغفر الله (ثلاثا). اللهم أنت السلام ومنك السلام، تباركت يا ذا الجلال والإكرام.',
        count: 1,
        reward: 'من أذكار دبر الصلاة',
        audioUrl: 'https://server8.mp3quran.net/afs/009.mp3',
      ),
      DhikrRecord(
        id: 'ts_1',
        category: 'الاستغفار والتسبيح',
        text: 'سبحان الله وبحمده، سبحان الله العظيم.',
        count: 100,
        reward: 'تسبيح وتنزيه',
        audioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
      ),
      DhikrRecord(
        id: 'g_1',
        category: 'أدعية وأوراد',
        text: 'ربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار.',
        count: 3,
        reward: 'دعاء جامع',
        audioUrl: 'https://server8.mp3quran.net/afs/002.mp3',
      ),
      DhikrRecord(
        id: 'ruq_1',
        category: 'الرقية الشرعية',
        text: 'قُلْ هُوَ اللَّهُ أَحَدٌ ۞ اللَّهُ الصَّمَدُ ۞ لَمْ يَلِدْ وَلَمْ يُولَدْ ۞ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ.',
        count: 3,
        reward: 'سورة الإخلاص',
        audioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
      ),
      DhikrRecord(
        id: 'j_1',
        category: 'الجمعة',
        text:
            'اللهم صل وسلم وبارك على نبينا محمد وعلى آله وصحبه أجمعين.',
        count: 100,
        reward: 'الصلاة على النبي ﷺ يوم الجمعة',
        audioUrl: 'https://server8.mp3quran.net/afs/033.mp3',
      ),
    ];
  }
}

class AdhkarStatsService {
  static const String _tasbeehKey = 'stats_tasbeeh_count_v1';
  static const String _istighfarKey = 'stats_istighfar_count_v1';
  static const String _otherDhikrKey = 'stats_other_dhikr_count_v1';

  static Future<Map<String, int>> loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'tasbeeh': prefs.getInt(_tasbeehKey) ?? 0,
      'istighfar': prefs.getInt(_istighfarKey) ?? 0,
      'other': prefs.getInt(_otherDhikrKey) ?? 0,
    };
  }

  static Future<Map<String, int>> recordDhikr(String dhikrText) async {
    final prefs = await SharedPreferences.getInstance();
    int tasbeeh = prefs.getInt(_tasbeehKey) ?? 0;
    int istighfar = prefs.getInt(_istighfarKey) ?? 0;
    int other = prefs.getInt(_otherDhikrKey) ?? 0;

    if (dhikrText.contains('أستغفر') || dhikrText.contains('استغفر')) {
      istighfar++;
    } else if (dhikrText.contains('سبحان') ||
        dhikrText.contains('الحمد') ||
        dhikrText.contains('الله أكبر') ||
        dhikrText.contains('لا إله إلا الله') ||
        dhikrText.contains('صلى الله')) {
      tasbeeh++;
    } else {
      other++;
    }

    await prefs.setInt(_tasbeehKey, tasbeeh);
    await prefs.setInt(_istighfarKey, istighfar);
    await prefs.setInt(_otherDhikrKey, other);

    return {
      'tasbeeh': tasbeeh,
      'istighfar': istighfar,
      'other': other,
    };
  }
}

class TodayTab extends StatefulWidget {
  final VoidCallback onOpenMorningAdhkar;
  final VoidCallback onOpenEveningAdhkar;
  final VoidCallback onOpenAfterPrayerAdhkar;
  final VoidCallback onOpenQiblaAndPrayers;
  final VoidCallback onOpenTasbeeh;
  final void Function(int tabIndex) onOpenAdhkarWindow;
  final VoidCallback onOpenWirdPage;

  const TodayTab({
    super.key,
    required this.onOpenMorningAdhkar,
    required this.onOpenEveningAdhkar,
    required this.onOpenAfterPrayerAdhkar,
    required this.onOpenQiblaAndPrayers,
    required this.onOpenTasbeeh,
    required this.onOpenAdhkarWindow,
    required this.onOpenWirdPage,
  });

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  void _openStorySheet(BuildContext context, StoryItem initialStory) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _StoriesReaderSheet(initialStory: initialStory),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool isMorning = DateTime.now().hour < 12;
    final String mainAdhkar = isMorning ? "أذكار الصباح" : "أذكار المساء";
    final String mainSubtitle = isMorning
        ? "ابدأ قراءة أذكار الصباح الآن بيسر وطمأنينة"
        : "ابدأ قراءة أذكار المساء الآن بيسر وطمأنينة";
    final VoidCallback openMainAdhkar =
        isMorning ? widget.onOpenMorningAdhkar : widget.onOpenEveningAdhkar;

    final StoryItem storyOfDay =
        dailyStories[DateTime.now().day % dailyStories.length];

    final Color cardSurface =
        isDark ? const Color(0xFF15252B) : const Color(0xFFF6FBFA);
    final Color cardBorder = isDark
        ? const Color(0xFF233B44)
        : const Color(0xFF0F766E).withOpacity(0.18);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AzkariMosqueEmblem(
              title: isMorning ? "صباح الخير والبركة" : "مساء الخير والسكينة",
              subtitle: "ألا بذكر الله تطمئن القلوب",
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: cardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cardBorder),
              ),
              child: InkWell(
                onTap: openMainAdhkar,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 18),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chevron_left_rounded,
                        color: isDark ? Colors.white70 : Colors.black54,
                        size: 24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mainAdhkar,
                              style: CleanArabicTypography.heading(
                                fontSize: 18,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              mainSubtitle,
                              style: CleanArabicTypography.body(
                                fontSize: 13,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        isMorning
                            ? Icons.wb_sunny_rounded
                            : Icons.nights_stay_rounded,
                        color: isMorning
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFF38BDF8),
                        size: 36,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _QuickPillTile(
                    icon: Icons.wb_sunny_outlined,
                    iconColor: const Color(0xFFFBBF24),
                    label: "أذكار الصباح",
                    onTap: widget.onOpenMorningAdhkar,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickPillTile(
                    icon: Icons.nights_stay_outlined,
                    iconColor: const Color(0xFF38BDF8),
                    label: "أذكار المساء",
                    onTap: widget.onOpenEveningAdhkar,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickPillTile(
                    icon: Icons.grain_rounded,
                    iconColor: const Color(0xFF2DD4BF),
                    label: "المسبحة",
                    onTap: widget.onOpenTasbeeh,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "قصة وفائدة اليوم",
                  style: CleanArabicTypography.heading(
                    fontSize: 17,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
                TextButton(
                  onPressed: () => _openStorySheet(context, storyOfDay),
                  child: Text(
                    "كل القصص (${dailyStories.length})",
                    style: CleanArabicTypography.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF2DD4BF),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: cardSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: cardBorder),
              ),
              child: InkWell(
                onTap: () => _openStorySheet(context, storyOfDay),
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF193533)
                              : const Color(0xFFE6F7F4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          storyOfDay.category.isNotEmpty
                              ? storyOfDay.category
                              : "البر والإحسان",
                          style: CleanArabicTypography.body(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF2DD4BF),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        storyOfDay.title,
                        style: CleanArabicTypography.heading(
                          fontSize: 17,
                          color:
                              isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        storyOfDay.summary,
                        style: CleanArabicTypography.body(
                          fontSize: 14,
                          height: 1.7,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF334155),
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(
                            Icons.menu_book_rounded,
                            size: 16,
                            color: Color(0xFF2DD4BF),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "قراءة القصة كاملة",
                            style: CleanArabicTypography.body(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF2DD4BF),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPillTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _QuickPillTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? const Color(0xFF15252B) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? const Color(0xFF233B44)
                  : const Color(0xFF0F766E).withOpacity(0.18),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: CleanArabicTypography.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdhkarLibraryTab extends StatefulWidget {
  final int initialTabIndex;
  final bool showOpenWindowButton;
  final VoidCallback? onOpenStandaloneWindow;

  const AdhkarLibraryTab({
    super.key,
    this.initialTabIndex = 0,
    this.showOpenWindowButton = true,
    this.onOpenStandaloneWindow,
  });

  @override
  State<AdhkarLibraryTab> createState() => _AdhkarLibraryTabState();
}

class _AdhkarLibraryTabState extends State<AdhkarLibraryTab> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  List<DhikrRecord> _allAdhkar = [];
  bool _isLoading = true;
  String? _playingId;
  bool _isPlaying = false;
  StreamSubscription<void>? _completeSub;

  static const List<String> _categories = [
    'أذكار الصباح',
    'أذكار المساء',
    'أذكار بعد الصلاة',
    'الاستغفار والتسبيح',
    'أدعية وأوراد',
    'الرقية الشرعية',
    'الجمعة',
  ];

  @override
  void initState() {
    super.initState();
    _loadAdhkar();
  }

  Future<void> _loadAdhkar() async {
    try {
      final items = await AdhkarRepository.loadAll();
      if (mounted) {
        setState(() {
          _allAdhkar = items;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAudio(DhikrRecord item) async {
    try {
      if (_isPlaying && _playingId == item.id) {
        await _audioPlayer.pause();
        if (mounted) setState(() => _isPlaying = false);
      } else {
        await _audioPlayer.stop();
        if (mounted) {
          setState(() {
            _isPlaying = true;
            _playingId = item.id;
          });
        }
        await _audioPlayer.play(UrlSource(item.audioUrl));
        await _completeSub?.cancel();
        _completeSub = _audioPlayer.onPlayerComplete.listen((_) {
          if (mounted) {
            setState(() {
              _isPlaying = false;
              _playingId = null;
            });
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _playingId = null;
        });
      }
    }
  }

  Future<void> _openEditorDialog({
    DhikrRecord? existing,
    required String defaultCategory,
  }) async {
    String selectedCategory = existing?.category ?? defaultCategory;
    if (!_categories.contains(selectedCategory)) {
      selectedCategory = _categories.last;
    }

    final textController = TextEditingController(text: existing?.text ?? '');
    final countController =
        TextEditingController(text: (existing?.count ?? 1).toString());
    final rewardController = TextEditingController(text: existing?.reward ?? '');

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(existing == null ? "إضافة ذكر جديد" : "تعديل الذكر"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      decoration: const InputDecoration(labelText: "القسم"),
                      items: _categories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: textController,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: "نص الذكر"),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: countController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "عدد التكرار"),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: rewardController,
                      decoration:
                          const InputDecoration(labelText: "الفضل أو الفائدة"),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text("إلغاء"),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text("حفظ"),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true && textController.text.trim().isNotEmpty) {
      final int parsedCount =
          (int.tryParse(countController.text.trim()) ?? 1).clamp(1, 10000);
      final List<DhikrRecord> updated = List<DhikrRecord>.from(_allAdhkar);
      if (existing != null) {
        final int idx = updated.indexWhere((e) => e.id == existing.id);
        if (idx >= 0) {
          updated[idx] = DhikrRecord(
            id: existing.id,
            category: selectedCategory,
            text: textController.text.trim(),
            count: parsedCount,
            reward: rewardController.text.trim(),
            audioUrl: existing.audioUrl,
            isCustom: existing.isCustom,
          );
        }
      } else {
        updated.add(
          DhikrRecord(
            id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
            category: selectedCategory,
            text: textController.text.trim(),
            count: parsedCount,
            reward: rewardController.text.trim(),
            audioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
            isCustom: true,
          ),
        );
      }

      await AdhkarRepository.saveAll(updated);
      if (mounted) setState(() => _allAdhkar = updated);
    }
  }

  Future<void> _deleteSingle(DhikrRecord item) async {
    final List<DhikrRecord> updated =
        _allAdhkar.where((e) => e.id != item.id).toList();
    await AdhkarRepository.saveAll(updated);
    if (mounted) {
      setState(() => _allAdhkar = updated);
    }
  }

  Future<void> _restoreDefaultAdhkar() async {
    await _audioPlayer.stop();
    final List<DhikrRecord> restored = await AdhkarRepository.restoreDefaults();
    if (mounted) {
      setState(() {
        _allAdhkar = restored;
        _isPlaying = false;
        _playingId = null;
      });
    }
  }

  void _openCategorySettingsSheet(String activeCategory) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  "إعدادات قائمة $activeCategory",
                  style: CleanArabicTypography.heading(
                    fontSize: 17,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(Icons.add_circle_outline_rounded,
                      color: colorScheme.secondary),
                  title: const Text("إضافة ذكر جديد إلى هذه القائمة"),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openEditorDialog(defaultCategory: activeCategory);
                  },
                ),
                if (widget.showOpenWindowButton &&
                    widget.onOpenStandaloneWindow != null)
                  ListTile(
                    leading: Icon(Icons.open_in_new_rounded,
                        color: colorScheme.primary),
                    title: const Text("فتح في نافذة مستقلة"),
                    onTap: () {
                      Navigator.pop(ctx);
                      widget.onOpenStandaloneWindow!();
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.restore_rounded,
                      color: Color(0xFFD97706)),
                  title: const Text("استعادة الأذكار الافتراضية"),
                  onTap: () {
                    Navigator.pop(ctx);
                    _restoreDefaultAdhkar();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _completeSub?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int safeIndex =
        widget.initialTabIndex.clamp(0, _categories.length - 1);

    return SafeArea(
      child: DefaultTabController(
        length: _categories.length,
        initialIndex: safeIndex,
        child: Column(
          children: [
            TabBar(
              isScrollable: true,
              labelStyle: CleanArabicTypography.body(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              ),
              unselectedLabelStyle: CleanArabicTypography.body(fontSize: 13.5),
              tabs: _categories.map((c) => Tab(text: c)).toList(),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      children: _categories.map((cat) {
                        final filtered =
                            _allAdhkar.where((e) => e.category == cat).toList();
                        return _buildAdhkarList(filtered, cat);
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdhkarList(List<DhikrRecord> adhkarList, String categoryName) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Card(
            elevation: 0,
            color: colorScheme.primary.withOpacity(0.07),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.18)),
            ),
            child: ListTile(
              title: Text(
                categoryName,
                style: CleanArabicTypography.heading(
                  color: colorScheme.primary,
                  fontSize: 16,
                ),
              ),
              subtitle: Text(
                "عدد الأذكار: ${adhkarList.length}",
                style: CleanArabicTypography.body(fontSize: 12.5),
              ),
              trailing: IconButton(
                tooltip: "إعدادات القائمة",
                icon: Icon(
                  Icons.settings_rounded,
                  color: colorScheme.primary,
                ),
                onPressed: () => _openCategorySettingsSheet(categoryName),
              ),
            ),
          ),
        ),
        Expanded(
          child: adhkarList.isEmpty
              ? Center(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _openEditorDialog(defaultCategory: categoryName),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text("إضافة ذكر هنا"),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  itemCount: adhkarList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final dhikr = adhkarList[index];
                    final bool isCurrentPlaying =
                        _isPlaying && _playingId == dhikr.id;

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: isCurrentPlaying
                              ? colorScheme.secondary
                              : colorScheme.primary.withOpacity(0.14),
                          width: isCurrentPlaying ? 1.8 : 1.0,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dhikr.text,
                              style: CleanArabicTypography.dhikr(
                                fontSize: 20 *
                                    (MuslimAdhkarApp.of(context)?.fontScale ??
                                        1.0),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    "العدد: ${dhikr.count}",
                                    style: CleanArabicTypography.body(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: "استماع",
                                      icon: Icon(
                                        isCurrentPlaying
                                            ? Icons.pause_circle_filled_rounded
                                            : Icons.volume_up_rounded,
                                        color: colorScheme.secondary,
                                      ),
                                      onPressed: () => _toggleAudio(dhikr),
                                    ),
                                    if (dhikr.isCustom) ...[
                                      IconButton(
                                        tooltip: "تعديل",
                                        icon: const Icon(
                                          Icons.edit_rounded,
                                          size: 20,
                                        ),
                                        onPressed: () => _openEditorDialog(
                                          existing: dhikr,
                                          defaultCategory: categoryName,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: "حذف",
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => _deleteSingle(dhikr),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                            if (dhikr.reward.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                dhikr.reward,
                                style: CleanArabicTypography.body(
                                  color: AppColors.lightSubtext,
                                  fontSize: 12,
                                ),
                              ),
                            ],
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

class QiblaAndPrayerTab extends StatefulWidget {
  const QiblaAndPrayerTab({super.key});

  @override
  State<QiblaAndPrayerTab> createState() => _QiblaAndPrayerTabState();
}

class _QiblaAndPrayerTabState extends State<QiblaAndPrayerTab> {
  double _qiblaAngleDeg = 135.0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            "بوصلة القبلة والمواقيت",
            style: CleanArabicTypography.heading(fontSize: 19),
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.22)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Text(
                    "اتجاه القبلة: ${_qiblaAngleDeg.toStringAsFixed(0)}°",
                    style: CleanArabicTypography.body(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: 240,
                    height: 240,
                    child: CustomPaint(
                      painter: _QiblaDialPainter(
                        angleDeg: _qiblaAngleDeg,
                        primaryColor: colorScheme.primary,
                        qiblaColor: const Color(0xFF059669),
                        isDark: isDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Slider(
                    value: _qiblaAngleDeg,
                    min: 0,
                    max: 360,
                    onChanged: (v) => setState(() => _qiblaAngleDeg = v),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  final double angleDeg;
  final Color primaryColor;
  final Color qiblaColor;
  final bool isDark;

  _QiblaDialPainter({
    required this.angleDeg,
    required this.primaryColor,
    required this.qiblaColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double r = math.min(size.width, size.height) / 2 - 6;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = isDark ? const Color(0xFF172227) : const Color(0xFFF4F9F8),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = primaryColor.withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    final double rad = (angleDeg - 90) * math.pi / 180.0;
    final Offset tip = Offset(
      center.dx + (r * 0.72) * math.cos(rad),
      center.dy + (r * 0.72) * math.sin(rad),
    );
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = qiblaColor
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, 8, Paint()..color = qiblaColor);
    canvas.drawCircle(center, 7, Paint()..color = primaryColor);
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter oldDelegate) {
    return oldDelegate.angleDeg != angleDeg ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.qiblaColor != qiblaColor ||
        oldDelegate.isDark != isDark;
  }
}

class CounterTab extends StatefulWidget {
  const CounterTab({super.key});

  @override
  State<CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<CounterTab> {
  int _currentCount = 0;
  int _targetCount = 33;
  bool _soundTickEnabled = true;
  String _selectedDhikr = "سبحان الله وبحمده";
  Map<String, int> _stats = {'tasbeeh': 0, 'istighfar': 0, 'other': 0};

  final List<String> _dhikrOptions = [
    "سبحان الله وبحمده",
    "أستغفر الله العظيم وأتوب إليه",
    "الحمد لله رب العالمين",
    "لا إله إلا الله وحده لا شريك له",
    "اللهم صل وسلم على نبينا محمد",
  ];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final s = await AdhkarStatsService.loadStats();
    if (mounted) setState(() => _stats = s);
  }

  Future<void> _incrementCount() async {
    HapticFeedback.lightImpact();
    setState(() => _currentCount++);
    if (_soundTickEnabled) {
      try {
        SystemSound.play(SystemSoundType.click);
      } catch (_) {}
    }
    final updatedStats = await AdhkarStatsService.recordDhikr(_selectedDhikr);
    if (mounted) setState(() => _stats = updatedStats);

    if (_currentCount > 0 && _currentCount % _targetCount == 0) {
      try {
        if (await Vibration.hasVibrator() ?? false) {
          Vibration.vibrate(duration: 140);
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final int tasbeehTotal = _stats['tasbeeh'] ?? 0;
    final int istighfarTotal = _stats['istighfar'] ?? 0;
    final int grandTotal =
        tasbeehTotal + istighfarTotal + (_stats['other'] ?? 0);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF162024) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colorScheme.primary.withOpacity(0.22)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text("تسبيح: $tasbeehTotal",
                      style: CleanArabicTypography.body(
                          fontWeight: FontWeight.w700, fontSize: 13.5)),
                  Text("استغفار: $istighfarTotal",
                      style: CleanArabicTypography.body(
                          fontWeight: FontWeight.w700, fontSize: 13.5)),
                  Text("المجموع: $grandTotal",
                      style: CleanArabicTypography.body(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: colorScheme.primary)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF162024) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colorScheme.primary.withOpacity(0.22)),
              ),
              child: DropdownButton<String>(
                value: _selectedDhikr,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                style: CleanArabicTypography.dhikr(
                  fontSize: 17,
                  color: colorScheme.onSurface,
                ),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedDhikr = val;
                      _currentCount = 0;
                      _targetCount = val.contains("أستغفر") ? 100 : 33;
                    });
                  }
                },
                items: _dhikrOptions
                    .map((d) => DropdownMenuItem(
                          value: d,
                          child: Center(child: Text(d)),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Wrap(
                  spacing: 6,
                  children: [33, 100, 1000].map((target) {
                    return ChoiceChip(
                      label: Text("$target"),
                      selected: _targetCount == target,
                      onSelected: (_) => setState(() => _targetCount = target),
                    );
                  }).toList(),
                ),
                FilterChip(
                  label: const Text("صوت النقرة"),
                  selected: _soundTickEnabled,
                  onSelected: (v) => setState(() => _soundTickEnabled = v),
                ),
              ],
            ),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: _incrementCount,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? const Color(0xFF16252B) : Colors.white,
                  border: Border.all(
                    color: colorScheme.primary.withOpacity(0.35),
                    width: 3,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "$_currentCount",
                      style: CleanArabicTypography.heading(
                        fontSize: 42,
                        color: colorScheme.primary,
                      ),
                    ),
                    Text(
                      "من $_targetCount",
                      style: CleanArabicTypography.body(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _incrementCount,
                  icon: const Icon(Icons.touch_app_rounded),
                  label: const Text("تسبيح"),
                ),
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _currentCount = 0),
                  icon: const Icon(Icons.refresh_rounded, color: Colors.red),
                  label: const Text("تصفير", style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationsTab extends StatefulWidget {
  const NotificationsTab({super.key});

  @override
  State<NotificationsTab> createState() => _NotificationsTabState();
}

class _NotificationsTabState extends State<NotificationsTab> {
  bool _generalNotifications = true;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  int _intervalMinutes = 15;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _generalNotifications = prefs.getBool('generalNotifications') ?? true;
      _soundEnabled = prefs.getBool('notificationSoundEnabled') ?? true;
      _vibrationEnabled = prefs.getBool('notificationVibrationEnabled') ?? true;
      _intervalMinutes = prefs.getInt('intervalMinutes') ?? 15;
    });
  }

  Future<void> _savePref(String key, dynamic val) async {
    final prefs = await SharedPreferences.getInstance();
    if (val is bool) await prefs.setBool(key, val);
    if (val is int) await prefs.setInt(key, val);
    try {
      await NotificationService.rescheduleAll();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            "التنبيهات والأذكار",
            style: CleanArabicTypography.heading(fontSize: 20),
          ),
          const SizedBox(height: 14),
          SwitchListTile(
            title: Text("تفعيل التنبيهات",
                style: CleanArabicTypography.body(fontWeight: FontWeight.w700)),
            value: _generalNotifications,
            onChanged: (v) {
              setState(() => _generalNotifications = v);
              _savePref('generalNotifications', v);
            },
          ),
          ListTile(
            title: Text("الفترة الزمنية:", style: CleanArabicTypography.body()),
            trailing: DropdownButton<int>(
              value: _intervalMinutes,
              items: const [
                DropdownMenuItem(value: 5, child: Text("5 دقائق")),
                DropdownMenuItem(value: 15, child: Text("15 دقيقة")),
                DropdownMenuItem(value: 30, child: Text("30 دقيقة")),
                DropdownMenuItem(value: 60, child: Text("60 دقيقة")),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() => _intervalMinutes = v);
                  _savePref('intervalMinutes', v);
                }
              },
            ),
          ),
          SwitchListTile(
            title: Text("صوت التنبيه", style: CleanArabicTypography.body()),
            value: _soundEnabled,
            onChanged: (v) {
              setState(() => _soundEnabled = v);
              _savePref('notificationSoundEnabled', v);
            },
          ),
          SwitchListTile(
            title: Text("اهتزاز التنبيه", style: CleanArabicTypography.body()),
            value: _vibrationEnabled,
            onChanged: (v) {
              setState(() => _vibrationEnabled = v);
              _savePref('notificationVibrationEnabled', v);
            },
          ),
        ],
      ),
    );
  }
}

class SettingsTab extends StatefulWidget {
  final VoidCallback onOpenAdhkarWindow;
  final VoidCallback onOpenWirdPage;
  final VoidCallback? onOpenQibla;

  const SettingsTab({
    super.key,
    required this.onOpenAdhkarWindow,
    required this.onOpenWirdPage,
    this.onOpenQibla,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  double _fontScale = 1.0;
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _fontScale = (prefs.getDouble('fontScale') ?? 1.0).clamp(0.8, 1.8);
      final int idx = prefs.getInt('themeMode') ?? 0;
      _themeMode = (idx >= 0 && idx < ThemeMode.values.length)
          ? ThemeMode.values[idx]
          : ThemeMode.system;
    });
  }

  Future<void> _applyFontScale(double value) async {
    final double clamped = value.clamp(0.8, 1.8);
    setState(() => _fontScale = clamped);
    await MuslimAdhkarApp.of(context)?.updateSettings(_themeMode, clamped);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            "المزيد والإعدادات",
            style: CleanArabicTypography.heading(fontSize: 22),
          ),
          const SizedBox(height: 16),
          if (widget.onOpenQibla != null) ...[
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colorScheme.primary.withOpacity(0.16)),
              ),
              child: ListTile(
                leading: const Icon(Icons.explore_rounded,
                    color: Color(0xFF2DD4BF)),
                title: Text("بوصلة القبلة والمواقيت",
                    style: CleanArabicTypography.body(
                        fontWeight: FontWeight.w700)),
                trailing:
                    const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
                onTap: widget.onOpenQibla,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.16)),
            ),
            child: ListTile(
              leading: Icon(Icons.calendar_month_rounded,
                  color: colorScheme.primary),
              title: Text("ورد اليوم وخطة 30 يوماً",
                  style:
                      CleanArabicTypography.body(fontWeight: FontWeight.w700)),
              trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
              onTap: widget.onOpenWirdPage,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.secondary.withOpacity(0.16)),
            ),
            child: ListTile(
              leading: Icon(Icons.open_in_new_rounded,
                  color: colorScheme.secondary),
              title: Text("نافذة الأذكار المستقلة",
                  style:
                      CleanArabicTypography.body(fontWeight: FontWeight.w700)),
              trailing: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
              onTap: widget.onOpenAdhkarWindow,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF162024) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colorScheme.primary.withOpacity(0.20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("حجم الخط",
                        style: CleanArabicTypography.body(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                    Text("${(_fontScale * 100).toInt()}%",
                        style: CleanArabicTypography.body(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
                Slider(
                  value: _fontScale.clamp(0.8, 1.8),
                  min: 0.8,
                  max: 1.8,
                  divisions: 10,
                  onChanged: _applyFontScale,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: colorScheme.primary.withOpacity(0.16)),
            ),
            child: ListTile(
              title: Text("المظهر",
                  style:
                      CleanArabicTypography.body(fontWeight: FontWeight.w700)),
              subtitle: DropdownButton<ThemeMode>(
                value: _themeMode,
                isExpanded: true,
                underline: const SizedBox.shrink(),
                onChanged: (ThemeMode? newValue) {
                  if (newValue != null) {
                    setState(() => _themeMode = newValue);
                    MuslimAdhkarApp.of(context)
                        ?.updateSettings(newValue, _fontScale);
                  }
                },
                items: const [
                  DropdownMenuItem(
                      value: ThemeMode.system, child: Text("نظام الهاتف")),
                  DropdownMenuItem(value: ThemeMode.light, child: Text("فاتح")),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text("داكن")),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => Share.share(
              'تطبيق أذكاري — رفيقك اليومي للأذكار والتسبيح.',
            ),
            icon: const Icon(Icons.share_rounded),
            label: const Text("مشاركة التطبيق"),
          ),
        ],
      ),
    );
  }
}
