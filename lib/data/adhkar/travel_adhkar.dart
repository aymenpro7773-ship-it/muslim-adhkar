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

const String _defaultTravelAudio = 'https://server8.mp3quran.net/afs/043.mp3';

const List<AdhkarEntry> travelAdhkarList = [
  // أولاً: دعاء الركوب والسفر
  AdhkarEntry(
    id: 'tr_01_bismillah',
    category: 'دعاء السفر',
    text: 'أولاً: دعاء الركوب والسفر — البسملة:\nبِسْمِ اللَّهِ.',
    count: 1,
    reward: 'أولاً: دعاء الركوب والسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_02_alhamdulillah',
    category: 'دعاء السفر',
    text: 'أولاً: دعاء الركوب والسفر — الحمد:\nالْحَمْدُ لِلَّهِ.',
    count: 1,
    reward: 'أولاً: دعاء الركوب والسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_03_subhana_alladhi_sakhkhara',
    category: 'دعاء السفر',
    text: 'أولاً: دعاء الركوب والسفر:\n﴿سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ ۝ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ﴾.',
    count: 1,
    reward: 'أولاً: دعاء الركوب والسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_04_birr_taqwa',
    category: 'دعاء السفر',
    text: 'أولاً: دعاء الركوب والسفر:\nاللَّهُمَّ إِنَّا نَسْأَلُكَ فِي سَفَرِنَا هَذَا الْبِرَّ وَالتَّقْوَى، وَمِنَ الْعَمَلِ مَا تَرْضَى.',
    count: 1,
    reward: 'أولاً: دعاء الركوب والسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_05_hawwin_safarana',
    category: 'دعاء السفر',
    text: 'أولاً: دعاء الركوب والسفر:\nاللَّهُمَّ هَوِّنْ عَلَيْنَا سَفَرَنَا هَذَا، وَاطْوِ عَنَّا بُعْدَهُ.',
    count: 1,
    reward: 'أولاً: دعاء الركوب والسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_06_sahib_khalifah',
    category: 'دعاء السفر',
    text: 'أولاً: دعاء الركوب والسفر:\nاللَّهُمَّ أَنْتَ الصَّاحِبُ فِي السَّفَرِ، وَالْخَلِيفَةُ فِي الْأَهْلِ.',
    count: 1,
    reward: 'أولاً: دعاء الركوب والسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_07_wa_tha_safar',
    category: 'دعاء السفر',
    text: 'أولاً: دعاء الركوب والسفر:\nاللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنْ وَعْثَاءِ السَّفَرِ، وَكَآبَةِ الْمَنْظَرِ، وَسُوءِ الْمُنْقَلَبِ فِي الْمَالِ وَالْأَهْلِ.',
    count: 1,
    reward: 'أولاً: دعاء الركوب والسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),

  // ثانياً: أدعية الحفظ والسلامة
  AdhkarEntry(
    id: 'tr_08_astawdiuka_nafsi',
    category: 'دعاء السفر',
    text: 'ثانياً: أدعية الحفظ والسلامة:\nاللَّهُمَّ إِنِّي أَسْتَوْدِعُكَ نَفْسِي وَأَهْلِي وَأَوْلَادِي وَمَالِي، فَاحْفَظْنَا بِحِفْظِكَ يَا خَيْرَ الْحَافِظِينَ.',
    count: 1,
    reward: 'ثانياً: أدعية الحفظ والسلامة — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_09_ihfazni_min_amami',
    category: 'دعاء السفر',
    text: 'ثانياً: أدعية الحفظ والسلامة:\nاللَّهُمَّ احْفَظْنِي مِنْ أَمَامِي وَمِنْ خَلْفِي، وَعَنْ يَمِينِي وَعَنْ شِمَالِي، وَمِنْ فَوْقِي.',
    count: 1,
    reward: 'ثانياً: أدعية الحفظ والسلامة — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_10_salamah_tariqi',
    category: 'دعاء السفر',
    text: 'ثانياً: أدعية الحفظ والسلامة:\nاللَّهُمَّ اكْتُبْ لِي السَّلَامَةَ فِي طَرِيقِي، وَالْعَافِيَةَ فِي سَفَرِي، وَالْبَرَكَةَ فِي وَقْتِي.',
    count: 1,
    reward: 'ثانياً: أدعية الحفظ والسلامة — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_11_hawadith_tariq',
    category: 'دعاء السفر',
    text: 'ثانياً: أدعية الحفظ والسلامة:\nاللَّهُمَّ اصْرِفْ عَنِّي حَوَادِثَ الطَّرِيقِ وَمَخَاطِرَهُ، وَاجْعَلْ سَفَرِي آمِنًا مُطْمَئِنًّا.',
    count: 1,
    reward: 'ثانياً: أدعية الحفظ والسلامة — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_12_ihfaz_ahli_wa_aidni',
    category: 'دعاء السفر',
    text: 'ثانياً: أدعية الحفظ والسلامة:\nاللَّهُمَّ احْفَظْ أَهْلِي وَأَحِبَّتِي، وَأَعِدْنِي إِلَيْهِمْ سَالِمًا غَانِمًا.',
    count: 1,
    reward: 'ثانياً: أدعية الحفظ والسلامة — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),

  // ثالثاً: أدعية الرزق والتوفيق في السفر
  AdhkarEntry(
    id: 'tr_13_abwab_rizqika',
    category: 'دعاء السفر',
    text: 'ثالثاً: أدعية الرزق والتوفيق في السفر:\nاللَّهُمَّ افْتَحْ لِي أَبْوَابَ رِزْقِكَ، وَيَسِّرْ لِي أَبْوَابَ خَيْرِكَ، وَبَارِكْ لِي فِي سَعْيِي.',
    count: 1,
    reward: 'ثالثاً: أدعية الرزق والتوفيق في السفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_14_lima_anzalta_khayr',
    category: 'دعاء السفر',
    text: 'ثالثاً: أدعية الرزق والتوفيق في السفر:\nرَبِّ إِنِّي لِمَا أَنْزَلْتَ إِلَيَّ مِنْ خَيْرٍ فَقِيرٌ.',
    count: 1,
    reward: 'ثالثاً: أدعية الرزق والتوفيق في السفر — دعاء السفر والأدعية المستحبة',
    audioUrl: 'https://server8.mp3quran.net/afs/028.mp3',
  ),
  AdhkarEntry(
    id: 'tr_15_rizqan_halalan_tayyiban',
    category: 'دعاء السفر',
    text: 'ثالثاً: أدعية الرزق والتوفيق في السفر:\nاللَّهُمَّ ارْزُقْنِي رِزْقًا حَلَالًا طَيِّبًا مُبَارَكًا فِيهِ.',
    count: 1,
    reward: 'ثالثاً: أدعية الرزق والتوفيق في السفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_16_safari_khayr_barakah',
    category: 'دعاء السفر',
    text: 'ثالثاً: أدعية الرزق والتوفيق في السفر:\nاللَّهُمَّ اجْعَلْ سَفَرِي هَذَا سَبَبًا لِلْخَيْرِ وَالْبَرَكَةِ وَالتَّوْفِيقِ.',
    count: 1,
    reward: 'ثالثاً: أدعية الرزق والتوفيق في السفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_17_taaban_illa_rahah',
    category: 'دعاء السفر',
    text: 'ثالثاً: أدعية الرزق والتوفيق في السفر:\nاللَّهُمَّ لَا تَجْعَلْ فِي سَفَرِي هَذَا تَعَبًا إِلَّا جَعَلْتَ بَعْدَهُ رَاحَةً، وَلَا ضِيقًا إِلَّا جَعَلْتَ بَعْدَهُ فَرَجًا.',
    count: 1,
    reward: 'ثالثاً: أدعية الرزق والتوفيق في السفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),

  // رابعاً: أذكار الطريق والتكرار
  AdhkarEntry(
    id: 'tr_18_subhanallah_wa_bihamdihi',
    category: 'دعاء السفر',
    text: 'رابعاً: أذكار الطريق والتكرار:\nسُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
    count: 100,
    reward: 'رابعاً: أذكار الطريق والتكرار — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_19_astaghfirullah_wa_atubu',
    category: 'دعاء السفر',
    text: 'رابعاً: أذكار الطريق والتكرار:\nأَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.',
    count: 100,
    reward: 'رابعاً: أذكار الطريق والتكرار — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_20_la_hawla_wa_la_quwwata',
    category: 'دعاء السفر',
    text: 'رابعاً: أذكار الطريق والتكرار:\nلَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ.',
    count: 1,
    reward: 'رابعاً: أذكار الطريق والتكرار — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_21_hasbuna_allah_wa_nimal_wakil',
    category: 'دعاء السفر',
    text: 'رابعاً: أذكار الطريق والتكرار:\nحَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ.',
    count: 1,
    reward: 'رابعاً: أذكار الطريق والتكرار — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_22_la_ilaha_illa_allah_wahdahu',
    category: 'دعاء السفر',
    text: 'رابعاً: أذكار الطريق والتكرار:\nلَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
    count: 1,
    reward: 'رابعاً: أذكار الطريق والتكرار — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_23_salawat_nabi',
    category: 'دعاء السفر',
    text: 'رابعاً: أذكار الطريق والتكرار:\nاللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ.',
    count: 1,
    reward: 'رابعاً: أذكار الطريق والتكرار — دعاء السفر والأدعية المستحبة',
    audioUrl: 'https://server8.mp3quran.net/afs/033.mp3',
  ),

  // خامساً: دعاء نزول مكان أثناء السفر
  AdhkarEntry(
    id: 'tr_24_nuzul_manzil',
    category: 'دعاء السفر',
    text: 'خامساً: دعاء نزول مكان أثناء السفر:\nأَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.\n(يُقال عند نزول منزل في السفر.)',
    count: 1,
    reward: 'خامساً: دعاء نزول مكان أثناء السفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),

  // سادساً: عند صعود المرتفعات والنزول منها
  AdhkarEntry(
    id: 'tr_25_suud_takbir',
    category: 'دعاء السفر',
    text: 'سادساً: عند صعود المرتفعات — عند الصعود:\nاللَّهُ أَكْبَرُ.',
    count: 1,
    reward: 'سادساً: عند صعود المرتفعات والنزول منها — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_26_nuzul_tasbih',
    category: 'دعاء السفر',
    text: 'سادساً: عند صعود المرتفعات — وعند النزول:\nسُبْحَانَ اللَّهِ.',
    count: 1,
    reward: 'سادساً: عند صعود المرتفعات والنزول منها — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),

  // سابعاً: دعاء عند العودة من السفر
  AdhkarEntry(
    id: 'tr_27_awdah_min_safar',
    category: 'دعاء السفر',
    text: 'سابعاً: دعاء عند العودة من السفر:\nاللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ.\nآيِبُونَ، تَائِبُونَ، عَابِدُونَ، لِرَبِّنَا حَامِدُونَ.',
    count: 1,
    reward: 'سابعاً: دعاء عند العودة من السفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),

  // ثامناً: دعاء الوصول إلى المنزل
  AdhkarEntry(
    id: 'tr_28_wusul_manzil_sallamana',
    category: 'دعاء السفر',
    text: 'ثامناً: دعاء الوصول إلى المنزل:\nالْحَمْدُ لِلَّهِ الَّذِي سَلَّمَنَا وَرَدَّنَا إِلَى أَهْلِنَا.',
    count: 1,
    reward: 'ثامناً: دعاء الوصول إلى المنزل — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_29_wusul_manzil_amn_sakinah',
    category: 'دعاء السفر',
    text: 'ثامناً: دعاء الوصول إلى المنزل:\nاللَّهُمَّ بَارِكْ لَنَا فِي وُصُولِنَا، وَاجْعَلْ بَيْتَنَا بَيْتَ أَمْنٍ وَسَكِينَةٍ وَرَحْمَةٍ.',
    count: 1,
    reward: 'ثامناً: دعاء الوصول إلى المنزل — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_30_wusul_manzil_ahlena',
    category: 'دعاء السفر',
    text: 'ثامناً: دعاء الوصول إلى المنزل:\nاللَّهُمَّ احْفَظْ أَهْلَنَا، وَأَصْلِحْ أَحْوَالَنَا، وَاجْمَعْنَا دَائِمًا عَلَى الْخَيْرِ.',
    count: 1,
    reward: 'ثامناً: دعاء الوصول إلى المنزل — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),

  // تاسعاً: دعاء جامع للسفر
  AdhkarEntry(
    id: 'tr_31_jami_hafiz_salam',
    category: 'دعاء السفر',
    text: 'تاسعاً: دعاء جامع للسفر:\nاللَّهُمَّ يَا حَفِيظُ يَا سَلَامُ، يَا مَنْ لَا تَضِيعُ عِنْدَهُ الْوَدَائِعُ، أَسْتَوْدِعُكَ نَفْسِي وَأَهْلِي وَأَحِبَّتِي.',
    count: 1,
    reward: 'تاسعاً: دعاء جامع للسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_32_jami_khayr_barakah',
    category: 'دعاء السفر',
    text: 'تاسعاً: دعاء جامع للسفر:\nاللَّهُمَّ اكْتُبْ لِي فِي سَفَرِي هَذَا الْخَيْرَ وَالْبَرَكَةَ، وَاصْرِفْ عَنِّي الْبَلَاءَ وَالضَّرَرَ، وَيَسِّرْ لِي كُلَّ أَمْرٍ عَسِيرٍ.',
    count: 1,
    reward: 'تاسعاً: دعاء جامع للسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_33_jami_rafiqni_tariqi',
    category: 'دعاء السفر',
    text: 'تاسعاً: دعاء جامع للسفر:\nاللَّهُمَّ رَافِقْنِي فِي طَرِيقِي، وَاحْفَظْنِي بِحِفْظِكَ، وَأَعِدْنِي إِلَى أَهْلِي فِي أَتَمِّ صِحَّةٍ وَعَافِيَةٍ.',
    count: 1,
    reward: 'تاسعاً: دعاء جامع للسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
  AdhkarEntry(
    id: 'tr_34_jami_khayr_rizq_tawfiq',
    category: 'دعاء السفر',
    text: 'تاسعاً: دعاء جامع للسفر:\nاللَّهُمَّ اجْعَلْ سَفَرِي سَفَرَ خَيْرٍ وَرِزْقٍ وَتَوْفِيقٍ، وَافْتَحْ لِي أَبْوَابَ فَضْلِكَ وَرَحْمَتِكَ.\n\nآمِينَ يَا رَبَّ الْعَالَمِينَ.',
    count: 1,
    reward: 'تاسعاً: دعاء جامع للسفر — دعاء السفر والأدعية المستحبة',
    audioUrl: _defaultTravelAudio,
  ),
];

