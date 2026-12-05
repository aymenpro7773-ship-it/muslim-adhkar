import 'package:flutter/material.dart';
import 'services/notification_service.dart';
import 'services/azkari_hub_service.dart';
import 'screens/azkari_complete_tab_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await NotificationService.init(
    onNavigate: (route) {
      debugPrint('المسار المطلوب فتحه: $route');
    },
  );

  await AzkariHubService.syncPrayerReminders();

  runApp(const MuslimAdhkarApp());
}

class MuslimAdhkarApp extends StatelessWidget {
  const MuslimAdhkarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AzkariSettingsConfig>(
      stream: NotificationService.settingsStream,
      builder: (context, snapshot) {
        final cfg = snapshot.data ?? const AzkariSettingsConfig();

        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(cfg.appFontScale),
          ),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'أذكاري',
            theme: ThemeData(fontFamily: cfg.fontFamily),
            builder: (context, child) {
              return Stack(
                children: [
                  if (child != null) child,
                  StreamBuilder<ActiveDhikrAlert?>(
                    stream: NotificationService.activeAlertStream,
                    builder: (context, alertSnap) {
                      final alert = alertSnap.data;
                      if (alert == null || !cfg.showAboveApps) {
                        return const SizedBox.shrink();
                      }
                      return StyledDhikrOverlayBanner(
                        alert: alert,
                        config: cfg,
                        onOpenTarget: () =>
                            NotificationService.navigateTo(alert.routeTarget),
                        onLater: alert.allowLater
                            ? () => NotificationService.snoozeWirdReminder(
                                minutes: 15)
                            : null,
                        onTapDecrementWird: alert.remainingWird != null
                            ? () => NotificationService.decrementWirdOnTap(
                                openAlertCard: true)
                            : null,
                        onDismiss: NotificationService.dismissCurrentAlert,
                      );
                    },
                  ),
                ],
              );
            },
            home: const AzkariCompleteTabScreen(),
          ),
        );
      },
    );
  }
}
