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

const String _defaultMaathuraAudio = 'https://server8.mp3quran.net/afs/002.mp3';

const List<AdhkarEntry> maathuraSupplicationsList = [
  // أولاً: أدعية المغفرة والتوبة
  AdhkarEntry(
    id: 'ma_01_sayyid_istighfar',
    category: 'أدعية مأثورة',
    text: '1. سيد الاستغفار:\nاللَّهُمَّ أَنْتَ رَبِّي، لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ.',
    count: 1,
    reward: 'أولاً: أدعية المغفرة والتوبة — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/009.mp3',
  ),
  AdhkarEntry(
    id: 'ma_02_maghfirah',
    category: 'أدعية مأثورة',
    text: '2.\nرَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ، إِنَّكَ أَنْتَ التَّوَّابُ الرَّحِيمُ.',
    count: 3,
    reward: 'أولاً: أدعية المغفرة والتوبة — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/009.mp3',
  ),
  AdhkarEntry(
    id: 'ma_03_maghfirah_kullahu',
    category: 'أدعية مأثورة',
    text: '3.\nاللَّهُمَّ اغْفِرْ لِي ذَنْبِي كُلَّهُ، دِقَّهُ وَجِلَّهُ، وَأَوَّلَهُ وَآخِرَهُ، وَعَلَانِيَتَهُ وَسِرَّهُ.',
    count: 1,
    reward: 'أولاً: أدعية المغفرة والتوبة — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/009.mp3',
  ),
  AdhkarEntry(
    id: 'ma_04_zalamna_anfusana',
    category: 'أدعية مأثورة',
    text: '4.\nرَبَّنَا ظَلَمْنَا أَنْفُسَنَا، وَإِنْ لَمْ تَغْفِرْ لَنَا وَتَرْحَمْنَا لَنَكُونَنَّ مِنَ الْخَاسِرِينَ.',
    count: 1,
    reward: 'أولاً: أدعية المغفرة والتوبة — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/007.mp3',
  ),

  // ثانياً: أدعية الهداية والثبات
  AdhkarEntry(
    id: 'ma_05_muqallib_qulub',
    category: 'أدعية مأثورة',
    text: '5.\nيَا مُقَلِّبَ الْقُلُوبِ، ثَبِّتْ قَلْبِي عَلَى دِينِكَ.',
    count: 3,
    reward: 'ثانياً: أدعية الهداية والثبات — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/003.mp3',
  ),
  AdhkarEntry(
    id: 'ma_06_ihdini_saddidni',
    category: 'أدعية مأثورة',
    text: '6.\nاللَّهُمَّ اهْدِنِي وَسَدِّدْنِي.',
    count: 1,
    reward: 'ثانياً: أدعية الهداية والثبات — أدعية مأثورة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),
  AdhkarEntry(
    id: 'ma_07_huda_tuqa',
    category: 'أدعية مأثورة',
    text: '7.\nاللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى.',
    count: 3,
    reward: 'ثانياً: أدعية الهداية والثبات — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
  ),
  AdhkarEntry(
    id: 'ma_08_ainni_ala_dhikrika',
    category: 'أدعية مأثورة',
    text: '8.\nاللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ.',
    count: 3,
    reward: 'ثانياً: أدعية الهداية والثبات — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/001.mp3',
  ),

  // ثالثاً: أدعية الرزق والخير
  AdhkarEntry(
    id: 'ma_09_ilman_nafian',
    category: 'أدعية مأثورة',
    text: '9.\nاللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، وَعَمَلًا مُتَقَبَّلًا.',
    count: 1,
    reward: 'ثالثاً: أدعية الرزق والخير — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
  ),
  AdhkarEntry(
    id: 'ma_10_ikfini_bihalalika',
    category: 'أدعية مأثورة',
    text: '10.\nاللَّهُمَّ اكْفِنِي بِحَلَالِكَ عَنْ حَرَامِكَ، وَأَغْنِنِي بِفَضْلِكَ عَمَّنْ سِوَاكَ.',
    count: 3,
    reward: 'ثالثاً: أدعية الرزق والخير — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
  ),
  AdhkarEntry(
    id: 'ma_11_lima_anzalta',
    category: 'أدعية مأثورة',
    text: '11.\nرَبِّ إِنِّي لِمَا أَنْزَلْتَ إِلَيَّ مِنْ خَيْرٍ فَقِيرٌ.',
    count: 3,
    reward: 'ثالثاً: أدعية الرزق والخير — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/028.mp3',
  ),

  // رابعاً: أدعية الهم والحزن والكرب
  AdhkarEntry(
    id: 'ma_12_hamm_hazan',
    category: 'أدعية مأثورة',
    text: '12.\nاللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْجُبْنِ وَالْبُخْلِ، وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ.',
    count: 1,
    reward: 'رابعاً: أدعية الهم والحزن والكرب — أدعية مأثورة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),
  AdhkarEntry(
    id: 'ma_13_la_ilaha_illa_anta',
    category: 'أدعية مأثورة',
    text: '13.\nلَا إِلَهَ إِلَّا أَنْتَ سُبْحَانَكَ إِنِّي كُنْتُ مِنَ الظَّالِمِينَ.',
    count: 3,
    reward: 'رابعاً: أدعية الهم والحزن والكرب — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/021.mp3',
  ),
  AdhkarEntry(
    id: 'ma_14_rahmataka_arju',
    category: 'أدعية مأثورة',
    text: '14.\nاللَّهُمَّ رَحْمَتَكَ أَرْجُو، فَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ، وَأَصْلِحْ لِي شَأْنِي كُلَّهُ، لَا إِلَهَ إِلَّا أَنْتَ.',
    count: 1,
    reward: 'رابعاً: أدعية الهم والحزن والكرب — أدعية مأثورة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),

  // خامساً: أدعية الحفظ والعافية
  AdhkarEntry(
    id: 'ma_15_afw_afiyah_dunya_akhira',
    category: 'أدعية مأثورة',
    text: '15.\nاللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي الدُّنْيَا وَالْآخِرَةِ.',
    count: 1,
    reward: 'خامساً: أدعية الحفظ والعافية — أدعية مأثورة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),
  AdhkarEntry(
    id: 'ma_16_afw_afiyah_dini',
    category: 'أدعية مأثورة',
    text: '16.\nاللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ فِي دِينِي وَدُنْيَايَ وَأَهْلِي وَمَالِي.',
    count: 1,
    reward: 'خامساً: أدعية الحفظ والعافية — أدعية مأثورة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),
  AdhkarEntry(
    id: 'ma_17_ihfazni_min_bayni_yadayya',
    category: 'أدعية مأثورة',
    text: '17.\nاللَّهُمَّ احْفَظْنِي مِنْ بَيْنِ يَدَيَّ، وَمِنْ خَلْفِي، وَعَنْ يَمِينِي، وَعَنْ شِمَالِي، وَمِنْ فَوْقِي، وَأَعُوذُ بِعَظَمَتِكَ أَنْ أُغْتَالَ مِنْ تَحْتِي.',
    count: 1,
    reward: 'خامساً: أدعية الحفظ والعافية — أدعية مأثورة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),
  AdhkarEntry(
    id: 'ma_18_bismillah_alladhi',
    category: 'أدعية مأثورة',
    text: '18.\nبِاسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ، وَهُوَ السَّمِيعُ الْعَلِيمُ.',
    count: 3,
    reward: 'خامساً: أدعية الحفظ والعافية — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/114.mp3',
  ),

  // سادساً: أدعية الأهل والذرية
  AdhkarEntry(
    id: 'ma_19_qurrata_ayun',
    category: 'أدعية مأثورة',
    text: '19.\nرَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ، وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا.',
    count: 1,
    reward: 'سادساً: أدعية الأهل والذرية — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/025.mp3',
  ),
  AdhkarEntry(
    id: 'ma_20_muqima_salat',
    category: 'أدعية مأثورة',
    text: '20.\nرَبِّ اجْعَلْنِي مُقِيمَ الصَّلَاةِ وَمِنْ ذُرِّيَّتِي، رَبَّنَا وَتَقَبَّلْ دُعَاءِ.',
    count: 1,
    reward: 'سادساً: أدعية الأهل والذرية — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/014.mp3',
  ),
  AdhkarEntry(
    id: 'ma_21_waliwalidayya',
    category: 'أدعية مأثورة',
    text: '21.\nرَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ.',
    count: 1,
    reward: 'سادساً: أدعية الأهل والذرية — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/014.mp3',
  ),

  // سابعاً: أدعية جامعة من القرآن والسنة
  AdhkarEntry(
    id: 'ma_22_hasanah_dunya_akhira',
    category: 'أدعية مأثورة',
    text: '22.\nرَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً، وَفِي الْآخِرَةِ حَسَنَةً، وَقِنَا عَذَابَ النَّارِ.',
    count: 3,
    reward: 'سابعاً: أدعية جامعة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),
  AdhkarEntry(
    id: 'ma_23_aslih_li_dini',
    category: 'أدعية مأثورة',
    text: '23.\nاللَّهُمَّ أَصْلِحْ لِي دِينِيَ الَّذِي هُوَ عِصْمَةُ أَمْرِي، وَأَصْلِحْ لِي دُنْيَايَ الَّتِي فِيهَا مَعَاشِي، وَأَصْلِحْ لِي آخِرَتِيَ الَّتِي فِيهَا مَعَادِي، وَاجْعَلِ الْحَيَاةَ زِيَادَةً لِي فِي كُلِّ خَيْرٍ، وَاجْعَلِ الْمَوْتَ رَاحَةً لِي مِنْ كُلِّ شَرٍّ.',
    count: 1,
    reward: 'سابعاً: أدعية جامعة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),
  AdhkarEntry(
    id: 'ma_24_jannah_nar',
    category: 'أدعية مأثورة',
    text: '24.\nاللَّهُمَّ إِنِّي أَسْأَلُكَ الْجَنَّةَ وَأَعُوذُ بِكَ مِنَ النَّارِ.',
    count: 3,
    reward: 'سابعاً: أدعية جامعة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/112.mp3',
  ),
  AdhkarEntry(
    id: 'ma_25_khayr_kullihi',
    category: 'أدعية مأثورة',
    text: '25.\nاللَّهُمَّ إِنِّي أَسْأَلُكَ مِنَ الْخَيْرِ كُلِّهِ، عَاجِلِهِ وَآجِلِهِ، مَا عَلِمْتُ مِنْهُ وَمَا لَمْ أَعْلَمْ، وَأَعُوذُ بِكَ مِنَ الشَّرِّ كُلِّهِ، عَاجِلِهِ وَآجِلِهِ، مَا عَلِمْتُ مِنْهُ وَمَا لَمْ أَعْلَمْ.',
    count: 1,
    reward: 'سابعاً: أدعية جامعة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),
  AdhkarEntry(
    id: 'ma_26_jannah_ma_qarraba',
    category: 'أدعية مأثورة',
    text: '26.\nاللَّهُمَّ إِنِّي أَسْأَلُكَ الْجَنَّةَ وَمَا قَرَّبَ إِلَيْهَا مِنْ قَوْلٍ أَوْ عَمَلٍ، وَأَعُوذُ بِكَ مِنَ النَّارِ وَمَا قَرَّبَ إِلَيْهَا مِنْ قَوْلٍ أَوْ عَمَلٍ.',
    count: 1,
    reward: 'سابعاً: أدعية جامعة من القرآن والسنة',
    audioUrl: _defaultMaathuraAudio,
  ),

  // ختام الدعاء
  AdhkarEntry(
    id: 'ma_27_khitam_dua',
    category: 'أدعية مأثورة',
    text: 'ختام الدعاء:\nاللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ، وَالْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ.',
    count: 1,
    reward: 'ختام الدعاء — أدعية مأثورة من القرآن والسنة',
    audioUrl: 'https://server8.mp3quran.net/afs/033.mp3',
  ),
];

