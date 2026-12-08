class AdhkarEntry {
  final String id;
  final String category;
  final String text;
  final int count;
  final String reward;
  final String audioUrl;
  final bool isCustom;

  const AdhkarEntry({
    required this.id,
    required this.category,
    required this.text,
    required this.count,
    required this.reward,
    required this.audioUrl,
    this.isCustom = false,
  });
}

const String _afterPrayerAudio = 'https://server8.mp3quran.net/afs/112.mp3';

const List<AdhkarEntry> afterPrayerAdhkarList = [
  AdhkarEntry(
    id: 'ap_01_istighfar',
    category: 'بعد الصلاة',
    text: 'استغفر الله.\nاستغفر الله.\nاستغفر الله.\nاللهم أنت السلام، ومنك السلام، تباركت يا ذا الجلال والإكرام.',
    count: 1,
    reward: 'أذكار ما بعد الصلوات الخمس',
    audioUrl: 'https://server8.mp3quran.net/afs/009.mp3',
  ),
  AdhkarEntry(
    id: 'ap_02_tahlil',
    category: 'بعد الصلاة',
    text: 'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير.\nاللهم لا مانع لما أعطيت، ولا معطي لما منعت، ولا ينفع ذا الجد منك الجد.',
    count: 1,
    reward: 'أذكار ما بعد الصلوات الخمس',
    audioUrl: _afterPrayerAudio,
  ),
  AdhkarEntry(
    id: 'ap_03_subhanallah',
    category: 'بعد الصلاة',
    text: 'سبحان الله.',
    count: 33,
    reward: 'أذكار ما بعد الصلوات الخمس',
    audioUrl: _afterPrayerAudio,
  ),
  AdhkarEntry(
    id: 'ap_04_alhamdulillah',
    category: 'بعد الصلاة',
    text: 'الحمد لله.',
    count: 33,
    reward: 'أذكار ما بعد الصلوات الخمس',
    audioUrl: 'https://server8.mp3quran.net/afs/001.mp3',
  ),
  AdhkarEntry(
    id: 'ap_05_allahu_akbar',
    category: 'بعد الصلاة',
    text: 'الله أكبر.',
    count: 33,
    reward: 'أذكار ما بعد الصلوات الخمس',
    audioUrl: _afterPrayerAudio,
  ),
  AdhkarEntry(
    id: 'ap_06_tamam_mia',
    category: 'بعد الصلاة',
    text: 'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير.',
    count: 1,
    reward: 'تمام المائة — أذكار ما بعد الصلوات الخمس',
    audioUrl: _afterPrayerAudio,
  ),
  AdhkarEntry(
    id: 'ap_07_ayat_kursi',
    category: 'بعد الصلاة',
    text: 'آية الكرسي',
    count: 1,
    reward: 'أذكار ما بعد الصلوات الخمس',
    audioUrl: 'https://server8.mp3quran.net/afs/002.mp3',
  ),
  AdhkarEntry(
    id: 'ap_08_ikhlas',
    category: 'بعد الصلاة',
    text: 'سورة الإخلاص',
    count: 1,
    reward: 'مرة بعد كل صلاة و3 مرات بعد الفجر والمغرب',
    audioUrl: _afterPrayerAudio,
  ),
  AdhkarEntry(
    id: 'ap_09_falaq',
    category: 'بعد الصلاة',
    text: 'سورة الفلق',
    count: 1,
    reward: 'مرة بعد كل صلاة و3 مرات بعد الفجر والمغرب',
    audioUrl: 'https://server8.mp3quran.net/afs/113.mp3',
  ),
  AdhkarEntry(
    id: 'ap_10_nas',
    category: 'بعد الصلاة',
    text: 'سورة الناس',
    count: 1,
    reward: 'مرة بعد كل صلاة و3 مرات بعد الفجر والمغرب',
    audioUrl: 'https://server8.mp3quran.net/afs/114.mp3',
  ),
  AdhkarEntry(
    id: 'ap_11_dua',
    category: 'بعد الصلاة',
    text: 'اللهم أعني على ذكرك وشكرك وحسن عبادتك.\nاللهم اغفر لي وارحمني واهدني وعافني وارزقني.\nربنا آتنا في الدنيا حسنة وفي الآخرة حسنة وقنا عذاب النار.\nاللهم أصلح لي ديني ودنياي، واحفظ أهلي وأولادي، وبارك لي في رزقي وعمري.\nاللهم ارزقني قلبا خاشعا، ولسانا ذاكرا، وعملا صالحا متقبلا.\nاللهم اجعلني من التوابين، واجعلني من المتطهرين.\nالحمد لله رب العالمين.',
    count: 1,
    reward: 'أذكار ما بعد الصلوات الخمس',
    audioUrl: 'https://server8.mp3quran.net/afs/001.mp3',
  ),
];
