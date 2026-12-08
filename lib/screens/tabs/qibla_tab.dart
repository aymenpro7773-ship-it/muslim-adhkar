import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/azkari_hub_service.dart';
import '../../theme/app_theme.dart';

class QiblaTab extends StatefulWidget {
  final String fontFamily;
  final double appFontScale;
  final bool isActive;

  const QiblaTab({
    super.key,
    required this.fontFamily,
    required this.appFontScale,
    this.isActive = true,
  });

  @override
  State<QiblaTab> createState() => _QiblaTabState();
}

class _QiblaTabState extends State<QiblaTab> {
  static const String _savedLatKey = 'azkari_qibla_last_lat_v1';
  static const String _savedLngKey = 'azkari_qibla_last_lng_v1';
  static const String _savedCityKey = 'azkari_qibla_last_city_v1';

  static const double _kaabaLat = 21.422487;
  static const double _kaabaLng = 39.826206;

  static const List<(String city, double lat, double lng)> _quickCities = [
    ('اب - الظهار', 13.9667, 44.1833),
    ('صنعاء', 15.3694, 44.1910),
    ('عدن', 12.7855, 45.0187),
    ('مكة المكرمة', 21.4225, 39.8262),
    ('المدينة المنورة', 24.5247, 39.5692),
    ('الرياض', 24.7136, 46.6753),
    ('القاهرة', 30.0444, 31.2357),
    ('عمان', 31.9454, 35.9284),
    ('اسطنبول', 41.0082, 28.9784),
  ];

  double? _lat;
  double? _lng;
  double? _qiblaBearing;
  double? _distanceKm;
  double? _heading;
  String _locationTitle = 'جاري تحديد الموقع...';
  bool _refreshingGps = false;
  bool _alignedHapticFired = false;
  StreamSubscription<CompassEvent>? _compassSub;

  String get _activeFont => 'Arial';

  @override
  void initState() {
    super.initState();
    _loadSavedThenLocateFast();
    _syncCompassSubscription();
  }

  @override
  void didUpdateWidget(covariant QiblaTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _syncCompassSubscription();
    }
  }

  @override
  void dispose() {
    _compassSub?.cancel();
    _compassSub = null;
    super.dispose();
  }

  void _syncCompassSubscription() {
    if (!widget.isActive) {
      _compassSub?.cancel();
      _compassSub = null;
      _alignedHapticFired = false;
      return;
    }

    if (_compassSub != null) return;
    _compassSub = FlutterCompass.events?.listen((event) {
      if (!mounted || !widget.isActive) return;
      final heading = event.heading;
      final bearing = _qiblaBearing;

      if (heading != null && bearing != null) {
        final isAligned = _shortestAngularDiffDeg(bearing, heading) <= 5.0;
        if (isAligned && !_alignedHapticFired) {
          _alignedHapticFired = true;
          HapticFeedback.mediumImpact();
        } else if (!isAligned && _alignedHapticFired) {
          _alignedHapticFired = false;
        }
      }

      setState(() => _heading = heading);
    });
  }

  Future<void> _loadSavedThenLocateFast() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLat = prefs.getDouble(_savedLatKey);
    final savedLng = prefs.getDouble(_savedLngKey);
    final savedCity = prefs.getString(_savedCityKey);

    if (savedLat != null && savedLng != null) {
      _applyCoordinates(
        lat: savedLat,
        lng: savedLng,
        label: savedCity ??
            'موقع محفوظ (${savedLat.toStringAsFixed(2)}°، ${savedLng.toStringAsFixed(2)}°)',
      );
    }

    await _refreshLiveGps(silent: savedLat != null && savedLng != null);
  }

  void _applyCoordinates({
    required double lat,
    required double lng,
    required String label,
  }) {
    AzkariHubService.setUserLocation(latitude: lat, longitude: lng);
    final bearing = _computeQiblaBearing(lat, lng);
    final dist = _computeDistanceKm(lat, lng);
    if (!mounted) return;
    setState(() {
      _lat = lat;
      _lng = lng;
      _qiblaBearing = bearing;
      _distanceKm = dist;
      _locationTitle = label;
    });
  }

  Future<void> _persistCoordinates(
    double lat,
    double lng,
    String label,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_savedLatKey, lat);
    await prefs.setDouble(_savedLngKey, lng);
    await prefs.setString(_savedCityKey, label);
  }

  Future<void> _refreshLiveGps({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() => _refreshingGps = true);
    }

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (!silent && mounted) {
          setState(() {
            _refreshingGps = false;
            if (_qiblaBearing == null) {
              _locationTitle = 'الموقع متوقف — اختر مدينتك او فعل GPS';
            }
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!silent && mounted) {
          setState(() {
            _refreshingGps = false;
            if (_qiblaBearing == null) {
              _locationTitle = 'اذن الموقع غير مفعل — اختر موقعك ادناه';
            }
          });
        }
        return;
      }

      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        final quickLabel =
            'موقعك (${lastKnown.latitude.toStringAsFixed(2)}°، ${lastKnown.longitude.toStringAsFixed(2)}°)';
        _applyCoordinates(
          lat: lastKnown.latitude,
          lng: lastKnown.longitude,
          label: quickLabel,
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 6),
      );

      final label =
          'موقعك (${pos.latitude.toStringAsFixed(3)}°، ${pos.longitude.toStringAsFixed(3)}°)';
      _applyCoordinates(lat: pos.latitude, lng: pos.longitude, label: label);
      await _persistCoordinates(pos.latitude, pos.longitude, label);
    } catch (_) {
      if (!silent && mounted && _qiblaBearing == null) {
        setState(() {
          _locationTitle = 'تعذر جلب GPS فورا — اختر موقعك ادناه';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _refreshingGps = false);
      }
    }
  }

  double _computeQiblaBearing(double lat, double lng) {
    try {
      final fromService = AzkariHubService.calculateQiblaBearing(
        latitude: lat,
        longitude: lng,
      );
      if (fromService.isFinite) {
        return ((fromService % 360.0) + 360.0) % 360.0;
      }
    } catch (_) {}

    final lat1 = lat * math.pi / 180.0;
    final lat2 = _kaabaLat * math.pi / 180.0;
    final dLon = (_kaabaLng - lng) * math.pi / 180.0;

    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    final deg = (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
    return deg;
  }

  double _computeDistanceKm(double lat, double lng) {
    const earthRadiusKm = 6371.0;
    final dLat = (_kaabaLat - lat) * math.pi / 180.0;
    final dLon = (_kaabaLng - lng) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat * math.pi / 180.0) *
            math.cos(_kaabaLat * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  void _openCitySelectorSheet(BuildContext context, Color primary) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'تحديد الموقع السريع للقبلة (بدون نت)',
                style: TextStyle(
                  fontFamily: _activeFont,
                  fontWeight: FontWeight.bold,
                  fontSize: 15.5 * widget.appFontScale,
                  color: primary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickCities.map((c) {
                  return ActionChip(
                    avatar: const Icon(Icons.location_on_outlined, size: 17),
                    label: Text(
                      c.$1,
                      style: TextStyle(fontFamily: _activeFont),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      _applyCoordinates(lat: c.$2, lng: c.$3, label: c.$1);
                      await _persistCoordinates(c.$2, c.$3, c.$1);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _shortestAngularDiffDeg(double a, double b) {
    var diff = ((a - b + 540.0) % 360.0) - 180.0;
    return diff.abs();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final gold = isDark ? AppColors.darkGold : AppColors.warmGold;
    final cardColor = Theme.of(context).cardColor;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final heading = widget.isActive ? _heading : null;
    final bearing = _qiblaBearing;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: primary.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.explore_rounded, color: primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _locationTitle,
                            style: TextStyle(
                              fontFamily: _activeFont,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5 * widget.appFontScale,
                              color: textColor,
                            ),
                          ),
                          Text(
                            'يعمل اوفلاين (بدون انترنت) بحساب فلكي فوري',
                            style: TextStyle(
                              fontFamily: _activeFont,
                              fontSize: 11.5 * widget.appFontScale,
                              color: subColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _refreshingGps
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          )
                        : IconButton(
                            tooltip: 'تحديث GPS',
                            icon: Icon(Icons.my_location_rounded, color: primary),
                            onPressed: () => _refreshLiveGps(silent: false),
                          ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openCitySelectorSheet(context, primary),
                        icon: const Icon(Icons.place_rounded, size: 18),
                        label: Text(
                          'اختيار / تغيير الموقع',
                          style: TextStyle(fontFamily: _activeFont),
                        ),
                      ),
                    ),
                    if (_distanceKm != null) ...[
                      const SizedBox(width: 8),
                      Chip(
                        avatar: Icon(Icons.mosque_rounded, size: 17, color: gold),
                        label: Text(
                          '${_distanceKm!.round()} كم',
                          style: TextStyle(
                            fontFamily: _activeFont,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (bearing == null)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Icon(Icons.explore_off_rounded, size: 48, color: gold),
                const SizedBox(height: 10),
                Text(
                  'اختر موقعك او فعل GPS لعرض اتجاه القبلة فورا',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: _activeFont,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ],
            ),
          )
        else ...[
          Builder(
            builder: (_) {
              final double effectiveHeading = heading ?? 0.0;
              final double deltaDeg =
                  ((bearing - effectiveHeading) % 360.0 + 360.0) % 360.0;
              final double angleRad = deltaDeg * (math.pi / 180.0);
              final bool isAligned = heading != null &&
                  _shortestAngularDiffDeg(bearing, heading) <= 5.0;
              final activeGlowColor = isAligned ? const Color(0xFF10B981) : gold;

              return Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: activeGlowColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: activeGlowColor, width: 1.4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isAligned
                              ? Icons.check_circle_rounded
                              : Icons.navigation_rounded,
                          color: activeGlowColor,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          heading == null
                              ? 'زاوية القبلة الثابتة: ${bearing.toStringAsFixed(1)}°'
                              : isAligned
                                  ? 'انت الان في اتجاه القبلة بدقة'
                                  : 'حرك الهاتف نحو السهم الذهبي للقبلة',
                          style: TextStyle(
                            fontFamily: _activeFont,
                            fontWeight: FontWeight.bold,
                            fontSize: 12.5 * widget.appFontScale,
                            color: activeGlowColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: SizedBox(
                      width: 292,
                      height: 292,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 288,
                            height: 288,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  activeGlowColor.withOpacity(0.18),
                                  primary.withOpacity(0.05),
                                  Colors.transparent,
                                ],
                                stops: const [0.45, 0.82, 1.0],
                              ),
                            ),
                          ),
                          CustomPaint(
                            size: const Size(268, 268),
                            painter: _QiblaDialPainter(
                              ringColor: primary.withOpacity(0.35),
                              tickColor: subColor.withOpacity(0.35),
                              accentColor: activeGlowColor,
                            ),
                          ),
                          Transform.rotate(
                            angle: angleRad,
                            child: SizedBox(
                              width: 244,
                              height: 244,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: activeGlowColor,
                                      boxShadow: [
                                        BoxShadow(
                                          color: activeGlowColor.withOpacity(0.5),
                                          blurRadius: 12,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.mosque_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_drop_up_rounded,
                                    size: 38,
                                    color: activeGlowColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            width: 146,
                            height: 146,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: cardColor,
                              border: Border.all(
                                color: activeGlowColor.withOpacity(0.65),
                                width: 2.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.14),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'القبلة',
                                  style: TextStyle(
                                    fontFamily: _activeFont,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13 * widget.appFontScale,
                                    color: subColor,
                                  ),
                                ),
                                Text(
                                  '${bearing.toStringAsFixed(1)}°',
                                  style: TextStyle(
                                    fontFamily: _activeFont,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 28 * widget.appFontScale,
                                    color: primary,
                                  ),
                                ),
                                if (_lat != null && _lng != null)
                                  Text(
                                    '${_lat!.toStringAsFixed(1)}°، ${_lng!.toStringAsFixed(1)}°',
                                    style: TextStyle(
                                      fontFamily: _activeFont,
                                      fontSize: 10.5 * widget.appFontScale,
                                      color: subColor,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Card(
                    color: cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _metricColumn(
                            label: 'زاوية القبلة',
                            value: '${bearing.toStringAsFixed(1)}°',
                            color: gold,
                            subColor: subColor,
                          ),
                          Container(
                            width: 1,
                            height: 36,
                            color: subColor.withOpacity(0.25),
                          ),
                          _metricColumn(
                            label: 'اتجاه الجهاز',
                            value: heading == null
                                ? 'غير متوفر'
                                : '${heading.toStringAsFixed(1)}°',
                            color: primary,
                            subColor: subColor,
                          ),
                          Container(
                            width: 1,
                            height: 36,
                            color: subColor.withOpacity(0.25),
                          ),
                          _metricColumn(
                            label: 'الفارق للقبلة',
                            value: heading == null
                                ? '—'
                                : '${_shortestAngularDiffDeg(bearing, heading).toStringAsFixed(1)}°',
                            color: activeGlowColor,
                            subColor: subColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _metricColumn({
    required String label,
    required String value,
    required Color color,
    required Color subColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: _activeFont,
            fontSize: 11.5 * widget.appFontScale,
            color: subColor,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontFamily: _activeFont,
            fontWeight: FontWeight.bold,
            fontSize: 15 * widget.appFontScale,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _QiblaDialPainter extends CustomPainter {
  final Color ringColor;
  final Color tickColor;
  final Color accentColor;

  const _QiblaDialPainter({
    required this.ringColor,
    required this.tickColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = (math.min(size.width, size.height) / 2) - 4;
    final innerRadius = outerRadius - 14;

    final circlePaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, outerRadius, circlePaint);

    for (int deg = 0; deg < 360; deg += 15) {
      final rad = deg * (math.pi / 180.0);
      final isMajor = deg % 90 == 0;
      final isMid = deg % 45 == 0;
      final startR =
          isMajor ? innerRadius - 6 : (isMid ? innerRadius - 3 : innerRadius);

      final p1 = Offset(
        center.dx + startR * math.sin(rad),
        center.dy - startR * math.cos(rad),
      );
      final p2 = Offset(
        center.dx + outerRadius * math.sin(rad),
        center.dy - outerRadius * math.cos(rad),
      );

      final tickPaint = Paint()
        ..color = isMajor ? accentColor : tickColor
        ..strokeWidth = isMajor ? 2.6 : 1.2
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(p1, p2, tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _QiblaDialPainter oldDelegate) {
    return oldDelegate.ringColor != ringColor ||
        oldDelegate.tickColor != tickColor ||
        oldDelegate.accentColor != accentColor;
  }
}
