import 'package:flutter/material.dart';
import 'services/notification_service.dart';
import 'services/azkari_hub_service.dart';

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
            home: const AzkariHomeOverviewScreen(),
          ),
        );
      },
    );
  }
}

class AzkariHomeOverviewScreen extends StatefulWidget {
  const AzkariHomeOverviewScreen({super.key});

  @override
  State<AzkariHomeOverviewScreen> createState() =>
      _AzkariHomeOverviewScreenState();
}

class _AzkariHomeOverviewScreenState extends State<AzkariHomeOverviewScreen> {
  int _tasbihCount = 0;
  WirdCountdownState? _wirdState;
  CompassMotionState _compassState =
      AzkariHubService.updateCompassWithPhoneMotion(headingDegrees: 0);
  List<DailyActivityRecord> _history = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final count = await AzkariHubService.getTasbihCount();
    final wird = await NotificationService.ensureWirdCountdownInitialized();
    final hist = await AzkariHubService.loadHistory();
    if (!mounted) return;
    setState(() {
      _tasbihCount = count;
      _wirdState = wird;
      _history = hist;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rem = _wirdState?.remainingCount ?? 0;
    final target = _wirdState?.targetCount ?? 33;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('أذكاري')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.timer_rounded),
                title: const Text('الورد اليومي'),
                subtitle: Text('المتبقي تنازلياً: $rem / $target'),
                trailing: FilledButton(
                  onPressed: () async {
                    final next =
                        await NotificationService.decrementWirdOnTap();
                    if (mounted) setState(() => _wirdState = next);
                  },
                  child: const Text('تسبيحة (-1)'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.fingerprint_rounded),
                title: const Text('المسبحة الإلكترونية'),
                subtitle: Text('العدد الحالي: $_tasbihCount'),
                trailing: FilledButton(
                  onPressed: () async {
                    final next = await AzkariHubService.incrementTasbih();
                    if (mounted) setState(() => _tasbihCount = next);
                  },
                  child: const Text('+1'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.explore_rounded),
                title: const Text('بوصلة القبلة'),
                subtitle: Text(
                  'القبلة: ${_compassState.qiblaBearingDeg.toStringAsFixed(1)}° | المؤشر: ${_compassState.needleAngleDeg.toStringAsFixed(1)}°',
                ),
                trailing: OutlinedButton(
                  onPressed: () {
                    final next = AzkariHubService.updateCompassWithPhoneMotion(
                      headingDegrees: (_compassState.rawHeadingDeg + 30) % 360,
                    );
                    setState(() => _compassState = next);
                  },
                  child: const Text('تحديث'),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'السجل اليومي',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ..._history.map(
                      (r) => ListTile(
                        dense: true,
                        title: Text(r.dateKey),
                        subtitle: Text(
                            'تسبيح: ${r.tasbihCount} • قصص: ${r.storiesRead}'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
