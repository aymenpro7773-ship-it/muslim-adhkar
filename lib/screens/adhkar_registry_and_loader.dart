import 'package:flutter/material.dart';
import '../data/adhkar/wird_items.dart';
import '../data/adhkar/adhkar_my_notifications.dart';
import '../data/stories_data.dart';
import 'azkari_complete_tab_screen.dart';

class AdhkarCategoryMetadata {
  final String id;
  final String title;
  final String route;
  final bool hasAudio;
  final IconData icon;

  const AdhkarCategoryMetadata({
    required this.id,
    required this.title,
    required this.route,
    required this.hasAudio,
    required this.icon,
  });
}

class AdhkarRegistryAndLoader {
  static const List<String> audioEnabledCategories = [
    'أذكار الصباح',
    'أذكار المساء',
    'أذكار بعد الصلاة',
    'أدعية مأثورة',
    'الرقية الشرعية',
    'الجمعة',
    'الاستخارة',
    'دعاء السفر',
  ];

  static const List<String> textOnlyCategories = [
    'الأوراد',
    'تنبيهات الأذكار',
    'القصص والعبر',
  ];

  static const List<AdhkarCategoryMetadata> allCategories = [
    AdhkarCategoryMetadata(
      id: 'morning',
      title: 'أذكار الصباح',
      route: '/morning_adhkar',
      hasAudio: true,
      icon: Icons.wb_sunny_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'evening',
      title: 'أذكار المساء',
      route: '/evening_adhkar',
      hasAudio: true,
      icon: Icons.nights_stay_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'after_prayer',
      title: 'أذكار بعد الصلاة',
      route: '/after_prayer_adhkar',
      hasAudio: true,
      icon: Icons.mosque_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'duas',
      title: 'أدعية مأثورة',
      route: '/duas',
      hasAudio: true,
      icon: Icons.volunteer_activism_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'ruqyah',
      title: 'الرقية الشرعية',
      route: '/ruqyah',
      hasAudio: true,
      icon: Icons.healing_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'friday',
      title: 'الجمعة',
      route: '/friday',
      hasAudio: true,
      icon: Icons.auto_awesome_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'istikhara',
      title: 'الاستخارة',
      route: '/istikhara',
      hasAudio: true,
      icon: Icons.explore_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'travel',
      title: 'دعاء السفر',
      route: '/travel_dua',
      hasAudio: true,
      icon: Icons.flight_takeoff_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'wird',
      title: 'الأوراد',
      route: '/wird',
      hasAudio: false,
      icon: Icons.timer_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'my_notifications',
      title: 'تنبيهات الأذكار',
      route: '/my_adhkar',
      hasAudio: false,
      icon: Icons.notifications_active_rounded,
    ),
    AdhkarCategoryMetadata(
      id: 'stories',
      title: 'القصص والعبر',
      route: '/stories',
      hasAudio: false,
      icon: Icons.menu_book_rounded,
    ),
  ];

  static bool isAudioSupportedForCategory(String categoryTitle) {
    return audioEnabledCategories.contains(categoryTitle.trim());
  }

  static List<dynamic> loadItemsForCategory(String categoryIdOrTitle) {
    final normalized = categoryIdOrTitle.trim();
    if (normalized == 'wird' || normalized == 'الأوراد') {
      return List<dynamic>.from(initialWirdItems);
    }
    if (normalized == 'my_notifications' || normalized == 'تنبيهات الأذكار') {
      return List<dynamic>.from(myNotificationAdhkarList);
    }
    if (normalized == 'stories' || normalized == 'القصص والعبر') {
      return List<dynamic>.from(StoriesListenerHub.allStories);
    }
    return const [];
  }

  static Widget buildCompleteHubScreen({int initialTabIndex = 0}) {
    return AzkariCompleteTabScreen(initialTabIndex: initialTabIndex);
  }
}

