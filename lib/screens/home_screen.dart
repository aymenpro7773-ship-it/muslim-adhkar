import 'dart:convert';
import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';
import '../main.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Widget> pages = <Widget>[
      TodayTab(
        onOpenMorningAdhkar: () => _openLibraryAt(0),
        onOpenEveningAdhkar: () => _openLibraryAt(1),
        onOpenTasbeeh: () => setState(() => _selectedIndex = 2),
      ),
      AdhkarLibraryTab(
        key: ValueKey('library_tab_$_initialLibraryTabIndex'),
        initialTabIndex: _initialLibraryTabIndex,
      ),
      const CounterTab(),
      const NotificationsTab(),
      const SettingsTab(),
    ];

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _IslamicGeometricPatternPainter(
                  color: colorScheme.primary.withOpacity(isDark ? 0.045 : 0.04),
                ),
              ),
            ),
          ),
          pages[_selectedIndex],
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: colorScheme.primary.withOpacity(0.10),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.25 : 0.06),
              blurRadius: 14,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'اليوم',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_stories_outlined),
              activeIcon: Icon(Icons.auto_stories_rounded),
              label: 'الأذكار',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grain_outlined),
              activeIcon: Icon(Icons.grain_rounded),
              label: 'الحسَّابة',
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
          selectedItemColor: colorScheme.primary,
          unselectedItemColor: isDark ? Colors.grey[400] : Colors.grey[600],
          backgroundColor: Colors.transparent,
          type: BottomNavigationBarType.fixed,
          onTap: (int index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          elevation: 0,
          selectedLabelStyle: GoogleFonts.ibmPlexSansArabic(
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: GoogleFonts.ibmPlexSansArabic(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _IslamicGeometricPatternPainter extends CustomPainter {
  final Color color;

  _IslamicGeometricPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const double step = 92.0;
    for (double y = -step; y < size.height + step; y += step) {
      for (double x = -step; x < size.width + step; x += step) {
        _drawOctagramStar(canvas, Offset(x, y), 22.0, paint);
      }
    }
  }

  void _drawOctagramStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final square1 = Path();
    final square2 = Path();

    for (int i = 0; i < 4; i++) {
      final angle1 = i * math.pi / 2;
      final pt1 = Offset(
        center.dx + radius * math.cos(angle1),
        center.dy + radius * math.sin(angle1),
      );
      if (i == 0) {
        square1.moveTo(pt1.dx, pt1.dy);
      } else {
        square1.lineTo(pt1.dx, pt1.dy);
      }

      final angle2 = (i * math.pi / 2) + (math.pi / 4);
      final pt2 = Offset(
        center.dx + radius * math.cos(angle2),
        center.dy + radius * math.sin(angle2),
      );
      if (i == 0) {
        square2.moveTo(pt2.dx, pt2.dy);
      } else {
        square2.lineTo(pt2.dx, pt2.dy);
      }
    }
    square1.close();
    square2.close();

    canvas.drawPath(square1, paint);
    canvas.drawPath(square2, paint);
    canvas.drawCircle(center, radius * 0.42, paint);
  }

  @override
  bool shouldRepaint(covariant _IslamicGeometricPatternPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _StoryItem {
  final int number;
  final String title;
  final String category;
  final String summary;
  final String fullText;
  final String lesson;

  const _StoryItem({
    required this.number,
    required this.title,
    required this.category,
    required this.summary,
    required this.fullText,
    required this.lesson,
  });
}

const List> _storySeeds = [
  {
    'title': 'قصة الأمانة والبركة',
    'category': 'الأمانة والرزق',
    'summary': 'اشترى رجل صالح قطعة أرض، فوجد فيها كنزاً فأبى أن يأخذه دون حق صاحبه.',
    'body': 'اشترى رجل صالح قطعة أرض من رجل آخر، وبينما هو يحفر فيها وجد إناءً مليئاً بالذهب، فذهب إلى البائع وقال له: خذ ذهبك من أرضك، فإني إنما اشتريت منك الأرض ولم أشترِ منك الذهب.\n\nفقال البائع: إنما بعتك الأرض وما فيها، وهو لك.\n\nفتنازعا حتى حكما رجلاً حكيماً قال لهما: زوّجوا أبناءكما وأنفقوا عليهم من هذا المال وتصدّقوا منه، فجمع الله بينهما في خير وبارك في رزقهما.',
    'lesson': 'ما تُرك شيء لله إلا أبدله الله خيراً منه، والأمانة تفتح أبواب البركة.',
  },
  {
    'title': 'أثر الاستغفار في تفريج الكروب',
    'category': 'الاستغفار واليقين',
    'summary': 'لازم مهموم الاستغفار في كل حين، فبدّل الله همه طمأنينة وفرجاً.',
    'body': 'ضاقت على رجل سبل الرزق وتكاثرت عليه الهموم، فنصحه أحد الصالحين بملازمة الاستغفار في كل وقت وحين.\n\nفجعل لسانه رطباً بالاستغفار في ذهابه وإيابه وبعد صلاته، فإذا بالسكينة تملأ قلبه أولاً، ثم تتيسر أموره وتُفتح له أبواب الفرج من حيث لا يحتسب.',
    'lesson': 'الاستغفار يجدد الرجاء في القلب ويفتح مغاليق الرزق والسكينة.',
  },
  {
    'title': 'حفظ الله لمن حفظ أذكاره',
    'category': 'الذكر والسكينة',
    'summary': 'ورد الصباح والمساء حصنٌ هادئ يرافق المؤمن في الحضر والسفر.',
    'body': 'اعتاد رجل على أن يبدأ يومه بأذكار الصباح ويختمه بأذكار المساء بتدبر وحضور قلب.\n\nوفي رحلة سفر شاقة تعرض فيها لموقف مقلق، ظل لسانه ذاكراً مستعيذاً، فوجد في قلبه ثباتاً وسكينة لم تفارقه حتى عاد سالماً.',
    'lesson': 'المداومة على الأذكار اليومية تبني حصناً إيمانياً وتمنح القلب طمأنينة دائمة.',
  },
  {
    'title': 'نصيحة في قيمة الوقت',
    'category': 'العمل والهمة',
    'summary': 'الدقائق الصغيرة المستثمرة في الخير تصنع أثراً كبيراً مع الأيام.',
    'body': 'قال أحد الحكماء: لا تحتقر عملاً صالحاً يسيراً تستطيعه في دقائق معدودة؛ فبضع تسبيحات في الطريق، أو كلمة طيبة، أو قراءة صفحة، إذا تكررت كل يوم صارت رصيداً عظيماً يوم القيامة.',
    'lesson': 'قليلٌ دائم خيرٌ من كثيرٍ منقطع، واستثمار الوقت يبدأ بخطوة صغيرة الآن.',
  },
  {
    'title': 'بر الوالدين وباب التوفيق',
    'category': 'البر والإحسان',
    'summary': 'دعوة راضية من قلب والد أو والدة تسبق السعي وتبارك الخطوات.',
    'body': 'كان شاب يحرص على خدمة والديه وتقديم راحتهما على مشاغله، فإذا استصعب أمراً استمد دعاءهما الطيب، فكان يرى تيسيراً عجيباً في عمله وحياته لا يجد له تفسيراً إلا بركة دعائهما.',
    'lesson': 'بر الوالدين مفتاح من مفاتيح التوفيق والرضا في الدنيا والآخرة.',
  },
  {
    'title': 'الصبر عند البلاء',
    'category': 'الصبر والرضا',
    'summary': 'الصبر الجميل يحوّل الألم العابر إلى رفعة ودرجة عند الله.',
    'body': 'أُصيب رجل بفقدٍ أحزنه كثيراً، لكنه احتسب أمره عند الله وقال: إنا لله وإنا إليه راجعون، اللهم أجرني في مصيبتي واخلف لي خيراً منها.\n\nومع مرور الوقت أدرك حكمة الله في ما جرى، ووجد في قلبه سلاماً ورضاً عميقاً.',
    'lesson': 'الصبر مع الرضا لا يلغي الحزن البشري، لكنه يبدله سكينة وأجراً.',
  },
  {
    'title': 'كلمة طيبة تبني قلباً',
    'category': 'حسن الخلق',
    'summary': 'عبارة لطيفة في وقتها قد تزيل وحشة يوم كامل عن أخيك.',
    'body': 'دخل رجل على أخيه وهو مثقل بالهموم، فاستقبله بوجه طلق وكلمة جبر خاطر صادقة، فانشرح صدره وخفّ ما يجده، وأدرك أن جبر الخواطر عبادة عظيمة.',
    'lesson': 'الكلمة الطيبة صدقة، وجبر خواطر الناس من أحب الأعمال إلى الله.',
  },
  {
    'title': 'التوكل لا التواكل',
    'category': 'التوكل والأخذ بالأسباب',
    'summary': 'اعمل بإتقان واطمئن قلبك بأن النتائج بيد أرحم الراحمين.',
    'body': 'كان رجل يأخذ بأسباب عمله بإتقان وأمانة، ثم يترك النتائج لله دون قلق مستنزف أو سوء ظن، فإذا جاءه ما يسر حمد الله، وإذا جاءه غير ذلك قال: لعله الخير.',
    'lesson': 'علق قلبك بالله في التدبير، وخذ بالأسباب بإخلاص واجتهاد.',
  },
  {
    'title': 'الصدقة الخفية',
    'category': 'الإنفاق والرحمة',
    'summary': 'ما أنفقته في السر يبقى محفوظاً لك بركةً ونوراً.',
    'body': 'كان رجل يتفقد أهل الحاجة في الخفاء دون أن يطلب شكراً أو ذكراً، فكان كلما ضاق به حال وجد لطف الله يأتيه من حيث لا يحتسب.',
    'lesson': 'الصدقة تطفئ غضب الرب وتدفع ميتة السوء وتبارك المال.',
  },
  {
    'title': 'مراقبة اللسان',
    'category': 'سلامة الصدر',
    'summary': 'صمتٌ يحفظ كرامتك وودّ الآخرين خيرٌ من كلام يترك ندبة.',
    'body': 'سُئل حكيم: ما أسباب راحة البال؟ فقال: أن أزن كلمتي قبل خروجها، وألا أخوض في ما لا يعنيني، وأسلم قلبي من الغل تجاه الناس.',
    'lesson': 'حفظ اللسان عنوان الحكمة، وسلامة الصدر راحة للنفس.',
  },
];

final List<_StoryItem> _dailyStories = List<_StoryItem>.generate(50, (index) {
  final seed = _storySeeds[index % _storySeeds.length];
  final int round = (index ~/ _storySeeds.length) + 1;
  final String suffix = round == 1 ? '' : ' — تأمل رقم ${index + 1}';

  return _StoryItem(
    number: index + 1,
    title: '${seed['title']}$suffix',
    category: seed['category']!,
    summary: '${seed['summary']} (نصيحة رقم ${index + 1} من 50)',
    fullText:
        '${seed['body']}\n\n— نصيحة عملية: اجعل لنفسك اليوم وقفة صادقة مع هذه المعاني، وطبّق منها ما تستطيع بهدوء واستمرار.',
    lesson: seed['lesson']!,
  );
});

class TodayTab extends StatelessWidget {
  final VoidCallback onOpenMorningAdhkar;
  final VoidCallback onOpenEveningAdhkar;
  final VoidCallback onOpenTasbeeh;

  const TodayTab({
    super.key,
    required this.onOpenMorningAdhkar,
    required this.onOpenEveningAdhkar,
    required this.onOpenTasbeeh,
  });

  void _openStorySheet(BuildContext context, _StoryItem initialStory) {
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
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final int hour = DateTime.now().hour;
    final bool isMorning = hour < 12;
    final String greeting =
        isMorning ? "صباح الخير والبركة" : "مساء الخير والسكينة";
    final String mainAdhkar = isMorning ? "أذكار الصباح" : "أذكار المساء";
    final IconData mainIcon =
        isMorning ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded;
    final VoidCallback openMainAdhkar =
        isMorning ? onOpenMorningAdhkar : onOpenEveningAdhkar;

    final _StoryItem storyOfDay =
        _dailyStories[DateTime.now().day % _dailyStories.length];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  colors: [
                    colorScheme.primary.withOpacity(isDark ? 0.24 : 0.12),
                    colorScheme.secondary.withOpacity(isDark ? 0.16 : 0.08),
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                border: Border.all(
                  color: colorScheme.primary.withOpacity(0.18),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greeting,
                          style: GoogleFonts.amiri(
                            fontSize: 27,
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "أَلا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ",
                          style: GoogleFonts.amiri(
                            fontSize: 16,
                            color: isDark ? Colors.grey[300] : Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: colorScheme.primary.withOpacity(0.15),
                    child: Icon(
                      Icons.mosque_rounded,
                      color: colorScheme.primary,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: colorScheme.primary.withOpacity(0.12),
                ),
              ),
              child: InkWell(
                onTap: openMainAdhkar,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(22.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.secondary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          mainIcon,
                          size: 34,
                          color: colorScheme.secondary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mainAdhkar,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "ابدأ قراءة ${mainAdhkar.toLowerCase()} الآن بيسر وطمأنينة",
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: isDark
                                        ? Colors.grey[400]
                                        : AppColors.lightSubtext,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: colorScheme.primary,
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
                  child: _QuickActionChipCard(
                    icon: Icons.wb_sunny_outlined,
                    label: "أذكار الصباح",
                    onTap: onOpenMorningAdhkar,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickActionChipCard(
                    icon: Icons.nights_stay_outlined,
                    label: "أذكار المساء",
                    onTap: onOpenEveningAdhkar,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickActionChipCard(
                    icon: Icons.grain_rounded,
                    label: "المسبحة",
                    onTap: onOpenTasbeeh,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "قصة وفائدة اليوم",
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () => _openStorySheet(context, storyOfDay),
                  child: const Text("كل القصص (50)"),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: colorScheme.primary.withOpacity(0.12),
                ),
              ),
              child: InkWell(
                onTap: () => _openStorySheet(context, storyOfDay),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              storyOfDay.category,
                              style: TextStyle(
                                color: colorScheme.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        storyOfDay.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        storyOfDay.summary,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(height: 1.65),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => _openStorySheet(context, storyOfDay),
                          icon: const Icon(Icons.menu_book_rounded, size: 18),
                          label: const Text("قراءة القصة كاملة"),
                        ),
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

class _QuickActionChipCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionChipCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.primary.withOpacity(0.07),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: colorScheme.primary, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: GoogleFonts.ibmPlexSansArabic(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoriesReaderSheet extends StatefulWidget {
  final _StoryItem initialStory;

  const _StoriesReaderSheet({required this.initialStory});

  @override
  State<_StoriesReaderSheet> createState() => _StoriesReaderSheetState();
}

class _StoriesReaderSheetState extends State<_StoriesReaderSheet> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    final idx = _dailyStories.indexWhere(
      (s) => s.number == widget.initialStory.number,
    );
    _currentIndex = idx >= 0 ? idx : 0;
  }

  void _goNext() {
    setState(() {
      _currentIndex = (_currentIndex + 1) % _dailyStories.length;
    });
  }

  void _goPrevious() {
    setState(() {
      _currentIndex =
          (_currentIndex - 1 + _dailyStories.length) % _dailyStories.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final story = _dailyStories[_currentIndex];
    final colorScheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "قصة ونصيحة ${story.number} من ${_dailyStories.length}",
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: _goPrevious,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        tooltip: "السابق (يعود للنهاية تلقائياً)",
                      ),
                      IconButton(
                        onPressed: _goNext,
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: "التالي (يعود للأول تلقائياً)",
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                story.title,
                style: GoogleFonts.amiri(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        story.fullText,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              height: 1.85,
                            ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.secondary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: colorScheme.secondary.withOpacity(0.25),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.lightbulb_outline_rounded,
                              color: colorScheme.secondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                "الخلاصة والنصيحة: ${story.lesson}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class AdhkarLibraryTab extends StatefulWidget {
  final int initialTabIndex;

  const AdhkarLibraryTab({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<AdhkarLibraryTab> createState() => _AdhkarLibraryTabState();
}

class _AdhkarLibraryTabState extends State<AdhkarLibraryTab> {
  late Future<List<dynamic>> _adhkarFuture;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  String? _playingUrl;

  @override
  void initState() {
    super.initState();
    _adhkarFuture = _loadAdhkarJson();
  }

  Future<List<dynamic>> _loadAdhkarJson() async {
    final String response =
        await rootBundle.loadString('assets/data/adhkar.json');
    final data = await json.decode(response);
    return data is List ? data : <dynamic>[];
  }

  Future<void> _playAudio(String url) async {
    try {
      if (_isPlaying && _playingUrl == url) {
        await _audioPlayer.pause();
        if (mounted) setState(() => _isPlaying = false);
      } else {
        await _audioPlayer.play(UrlSource(url));
        if (mounted) {
          setState(() {
            _isPlaying = true;
            _playingUrl = url;
          });
        }
        _audioPlayer.onPlayerComplete.listen((event) {
          if (mounted) {
            setState(() => _isPlaying = false);
          }
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("تعذر تشغيل الصوت، تحقق من الاتصال")),
        );
      }
    }
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int safeIndex = widget.initialTabIndex.clamp(0, 3);

    return SafeArea(
      child: DefaultTabController(
        length: 4,
        initialIndex: safeIndex,
        child: Column(
          children: [
            TabBar(
              isScrollable: true,
              labelStyle: GoogleFonts.ibmPlexSansArabic(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
              unselectedLabelStyle: GoogleFonts.ibmPlexSansArabic(fontSize: 14),
              tabs: const [
                Tab(text: "أذكار الصباح"),
                Tab(text: "أذكار المساء"),
                Tab(text: "الاستغفار والتسبيح"),
                Tab(text: "أدعية وأوراد"),
              ],
            ),
            Expanded(
              child: FutureBuilder<List<dynamic>>(
                future: _adhkarFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('لا توجد أذكار متاحة'));
                  } else {
                    final morning = snapshot.data!
                        .where((e) => e['category'] == 'أذكار الصباح')
                        .toList();
                    final evening = snapshot.data!
                        .where((e) => e['category'] == 'أذكار المساء')
                        .toList();
                    final istighfar = snapshot.data!
                        .where((e) => e['category'] == 'الاستغفار والتسبيح')
                        .toList();
                    final general = snapshot.data!
                        .where((e) =>
                            e['category'] != 'أذكار الصباح' &&
                            e['category'] != 'أذكار المساء' &&
                            e['category'] != 'الاستغفار والتسبيح')
                        .toList();

                    return TabBarView(
                      children: [
                        _buildAdhkarList(morning, true),
                        _buildAdhkarList(evening, true),
                        _buildAdhkarList(istighfar, false),
                        _buildAdhkarList(general, false),
                      ],
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdhkarList(List<dynamic> adhkarList, bool hasAudio) {
    final colorScheme = Theme.of(context).colorScheme;
    const String morningAudioUrl = "https://server8.mp3quran.net/afs/001.mp3";
    const String eveningAudioUrl = "https://server8.mp3quran.net/afs/114.mp3";
    final String categoryLabel = adhkarList.isNotEmpty
        ? adhkarList[0]['category'].toString().split(' ').last
        : 'الأذكار';
    final bool isMorningCategory =
        adhkarList.isNotEmpty && adhkarList[0]['category'] == 'أذكار الصباح';
    final String currentAudioUrl =
        isMorningCategory ? morningAudioUrl : eveningAudioUrl;
    final bool isThisPlaying = _isPlaying && _playingUrl == currentAudioUrl;

    return Column(
      children: [
        if (hasAudio && adhkarList.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Card(
              color: colorScheme.secondary.withOpacity(0.12),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: ListTile(
                leading: Icon(
                  Icons.headset_mic_rounded,
                  color: colorScheme.secondary,
                ),
                title: Text(
                  "استمع لأذكار $categoryLabel",
                  style: TextStyle(
                    color: colorScheme.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text("بصوت الشيخ مشاري العفاسي"),
                trailing: IconButton(
                  icon: Icon(
                    isThisPlaying
                        ? Icons.pause_circle_filled_rounded
                        : Icons.play_circle_fill_rounded,
                    color: colorScheme.secondary,
                    size: 34,
                  ),
                  onPressed: () => _playAudio(currentAudioUrl),
                ),
              ),
            ),
          ),
        Expanded(
          child: adhkarList.isEmpty
              ? const Center(child: Text("لا توجد عناصر في هذا القسم حالياً"))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  itemCount: adhkarList.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final dhikr = adhkarList[index];
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dhikr['text'] ?? '',
                              style: AppTheme.dhikrTextStyle(context, 1.0),
                            ),
                            const SizedBox(height: 14),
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
                                    "العدد: ${dhikr['count'] ?? 1}",
                                    style: TextStyle(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    dhikr['reward'] ?? '',
                                    style: const TextStyle(
                                      color: AppColors.lightSubtext,
                                      fontSize: 12,
                                    ),
                                    textAlign: TextAlign.end,
                                  ),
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

class CounterTab extends StatefulWidget {
  const CounterTab({super.key});

  @override
  State<CounterTab> createState() => _CounterTabState();
}

class _CounterTabState extends State<CounterTab> {
  int _currentCount = 0;
  int _targetCount = 33;
  String _selectedDhikr = "سبحان الله وبحمده";
  final List<String> _dhikrOptions = [
    "سبحان الله وبحمده",
    "أستغفر الله",
    "الحمدلله",
    "صلى الله على محمد",
    "لا إله إلا الله وحده لا شريك له"
  ];

  Future<void> _incrementCount() async {
    setState(() {
      _currentCount++;
    });

    if (_currentCount > 0 && _currentCount % _targetCount == 0) {
      if (await Vibration.hasVibrator() ?? false) {
        Vibration.vibrate(duration: 120);
      }
    }
  }

  void _resetCount() {
    setState(() {
      _currentCount = 0;
    });
  }

  void _setTarget(int target) {
    setState(() {
      _targetCount = target;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final int completedRounds =
        _targetCount > 0 ? (_currentCount ~/ _targetCount) : 0;
    final double progress =
        _targetCount > 0 ? (_currentCount % _targetCount) / _targetCount : 0.0;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(26.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: DropdownButton<String>(
                value: _selectedDhikr,
                isExpanded: true,
                style: GoogleFonts.ibmPlexSansArabic(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
                underline: const SizedBox.shrink(),
                onChanged: (String? newValue) {
                  if (newValue == null) return;
                  setState(() {
                    _selectedDhikr = newValue;
                    _currentCount = 0;
                    _targetCount = newValue == "أستغفر الله" ? 100 : 33;
                  });
                },
                items:
                    _dhikrOptions.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Center(
                      child: Text(value, textAlign: TextAlign.center),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [33, 100, 1000].map((target) {
                final bool selected = _targetCount == target;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: ChoiceChip(
                    label: Text("هدف $target"),
                    selected: selected,
                    onSelected: (_) => _setTarget(target),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 36),
            GestureDetector(
              onTap: _incrementCount,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 210,
                    height: 210,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 15,
                      backgroundColor: colorScheme.primary.withOpacity(0.12),
                      valueColor:
                          AlwaysStoppedAnimation<Color>(colorScheme.primary),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _currentCount.toString().padLeft(2, '0'),
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                      Text(
                        "من $_targetCount",
                        style: const TextStyle(color: AppColors.lightSubtext),
                      ),
                      if (completedRounds > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          "الدورات المكتملة: $completedRounds",
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.secondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: _resetCount,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text("إعادة تعيين"),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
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
  bool _morningNotifications = true;
  bool _eveningNotifications = true;
  bool _periodicNotifications = true;
  int _intervalMinutes = 30;
  TimeOfDay _morningTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _eveningTime = const TimeOfDay(hour: 17, minute: 0);

  @override
  void initState() {
    super.initState();
    _loadNotificationSettings();
  }

  Future<void> _loadNotificationSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _generalNotifications = prefs.getBool('generalNotifications') ?? true;
      _morningNotifications = prefs.getBool('morningNotifications') ?? true;
      _eveningNotifications = prefs.getBool('eveningNotifications') ?? true;
      _periodicNotifications = prefs.getBool('periodicNotifications') ?? true;
      _intervalMinutes = prefs.getInt('intervalMinutes') ?? 30;
      _morningTime = TimeOfDay(
        hour: prefs.getInt('morningHour') ?? 8,
        minute: prefs.getInt('morningMinute') ?? 0,
      );
      _eveningTime = TimeOfDay(
        hour: prefs.getInt('eveningHour') ?? 17,
        minute: prefs.getInt('eveningMinute') ?? 0,
      );
    });
  }

  Future<void> _saveAndReschedule(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is int) await prefs.setInt(key, value);
    await NotificationService.rescheduleAll();
  }

  Future<void> _selectTime(BuildContext context, bool isMorning) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isMorning ? _morningTime : _eveningTime,
    );
    if (picked != null) {
      setState(() {
        if (isMorning) {
          _morningTime = picked;
        } else {
          _eveningTime = picked;
        }
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(isMorning ? 'morningHour' : 'eveningHour', picked.hour);
      await prefs.setInt(
        isMorning ? 'morningMinute' : 'eveningMinute',
        picked.minute,
      );
      await NotificationService.rescheduleAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          Text(
            "ضبط التنبيهات",
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          SwitchListTile(
            title: const Text("تفعيل الإشعارات العامة"),
            value: _generalNotifications,
            onChanged: (bool value) {
              setState(() => _generalNotifications = value);
              _saveAndReschedule('generalNotifications', value);
            },
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("الأذكار المنبثقة الدورية (100 ذكر)"),
            subtitle: const Text("إظهار ذكر منبثق أعلى الشاشة تلقائياً"),
            value: _periodicNotifications,
            onChanged: (bool value) {
              setState(() => _periodicNotifications = value);
              _saveAndReschedule('periodicNotifications', value);
            },
          ),
          ListTile(
            title: const Text("تكرار الإشعار المنبثق كل:"),
            trailing: DropdownButton<int>(
              value: _intervalMinutes,
              items: const [
                DropdownMenuItem(value: 15, child: Text("15 دقيقة")),
                DropdownMenuItem(value: 30, child: Text("30 دقيقة")),
                DropdownMenuItem(value: 60, child: Text("ساعة واحدة")),
                DropdownMenuItem(value: 120, child: Text("ساعتين")),
                DropdownMenuItem(value: 180, child: Text("3 ساعات")),
              ],
              onChanged: (int? val) {
                if (val != null) {
                  setState(() => _intervalMinutes = val);
                  _saveAndReschedule('intervalMinutes', val);
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: OutlinedButton.icon(
              onPressed: () => NotificationService.showInstantTestNotification(),
              icon: const Icon(Icons.notifications_active_rounded),
              label: const Text("تجربة ظهور الإشعار المنبثق الآن"),
            ),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("تذكير أذكار الصباح"),
            value: _morningNotifications,
            onChanged: (bool value) {
              setState(() => _morningNotifications = value);
              _saveAndReschedule('morningNotifications', value);
            },
          ),
          ListTile(
            title: const Text("وقت أذكار الصباح"),
            subtitle: Text(_morningTime.format(context)),
            trailing: const Icon(Icons.access_time_rounded),
            onTap: () => _selectTime(context, true),
          ),
          const Divider(),
          SwitchListTile(
            title: const Text("تذكير أذكار المساء"),
            value: _eveningNotifications,
            onChanged: (bool value) {
              setState(() => _eveningNotifications = value);
              _saveAndReschedule('eveningNotifications', value);
            },
          ),
          ListTile(
            title: const Text("وقت أذكار المساء"),
            subtitle: Text(_eveningTime.format(context)),
               (context),
            ),
            trailing: const Icon(Icons.access_time_rounded),
            onTap: () => _selectTime(context, false),
          ),
        ],
      ),
    );
  }
}

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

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
      _fontScale = (prefs.getDouble('fontScale') ?? 1.0).clamp(0.8, 1.5);
      final int idx = prefs.getInt('themeMode') ?? 0;
      _themeMode = (idx >= 0 && idx < ThemeMode.values.length)
          ? ThemeMode.values[idx]
          : ThemeMode.system;
    });
  }

  Future<void> _shareApp(BuildContext context) async {
    await Share.share(
      'تطبيق مسلم: أذكار وتسبيح — رفيقك اليومي للأذكار، التسبيح، والقصص الإيمانية.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          Text(
            "المزيد",
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ListTile(
            title: const Text("حجم الخط"),
            subtitle: Slider(
              value: _fontScale,
              min: 0.8,
              max: 1.5,
              divisions: 7,
              label: "${(_fontScale * 100).toInt()}%",
              onChanged: (double value) {
                setState(() => _fontScale = value);
                MuslimAdhkarApp.of(context)?.updateSettings(_themeMode, value);
              },
            ),
          ),
          const Divider(),
          ListTile(
            title: const Text("الوضع الليلي"),
            subtitle: DropdownButton<ThemeMode>(
              value: _themeMode,
              isExpanded: true,
              onChanged: (ThemeMode? newValue) {
                if (newValue != null) {
                  setState(() => _themeMode = newValue);
                  MuslimAdhkarApp.of(context)
                      ?.updateSettings(newValue, _fontScale);
                }
              },
              items: const [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text("نظام الهاتف"),
                ),
                DropdownMenuItem(value: ThemeMode.light, child: Text("فاتح")),
                DropdownMenuItem(value: ThemeMode.dark, child: Text("داكن")),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            title: const Text("مشاركة التطبيق للأجر"),
            subtitle: const Text("انشر التطبيق والدال على الخير كفاعله"),
            trailing: const Icon(Icons.share_rounded, color: Colors.green),
            onTap: () => _shareApp(context),
          ),
        ],
      ),
    );
  }
}

