import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_android/geolocator_android.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../core/language.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../alarm/alarm_bridge.dart';
import '../alarm/alarm_logic.dart';
import '../emergency/emergency_sheet.dart';
import '../offline/offline_sheet.dart';
import '../places/places.dart';
import '../places/places_sheet.dart';
import '../route/route_service.dart';
import 'satellite_style.dart';
import 'trip_panel.dart';

const _style = 'https://tiles.openfreemap.org/styles/liberty';
const _dhaka = LatLng(23.8103, 90.4125);

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  MapLibreMapController? _map;
  StreamSubscription<Position>? _positions;
  Timer? _snooze;
  LatLng? _target;
  double _radius = 1000;
  double? _left;
  bool _located = false;
  bool _tracking = false;
  bool _ringing = false;
  bool _tilted = false;
  bool _satellite = false;
  bool _centred = false;
  List<Place> _places = const [];
  RouteResult? _route;
  Weather? _weather;
  bool _routing = false;

  Strings get s => appStrings.value;

  @override
  void initState() {
    super.initState();
    appStrings.addListener(_onLanguage);
  }

  void _onLanguage() => setState(() {});

  @override
  void dispose() {
    appStrings.removeListener(_onLanguage);
    _positions?.cancel();
    _snooze?.cancel();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<bool> _ensureLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      _say(s.locationOff);
      await Geolocator.openLocationSettings();
      return false;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
    }
    final ok = permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    if (!mounted) return false;
    if (!ok) _say(s.denied);
    setState(() => _located = ok);
    return ok;
  }

  Future<void> _goToMe() async {
    if (!await _ensureLocation()) return;
    try {
      final p = await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
              locationSettings:
                  const LocationSettings(timeLimit: Duration(seconds: 20)));
      await _map?.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(p.latitude, p.longitude), 15));
    } catch (_) {
      if (mounted) _say(s.noFix);
    }
  }

  Future<void> _openPlaces() async {
    final at = _map?.cameraPosition?.target ?? _dhaka;
    LatLng from = at;
    if (_located) {
      try {
        final p = await Geolocator.getLastKnownPosition();
        if (p != null) from = LatLng(p.latitude, p.longitude);
      } catch (_) {}
    }
    if (!mounted) return;
    final pick = await showModalBottomSheet<PlacesPick>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          PlacesSheet(strings: s, lat: from.latitude, lon: from.longitude),
    );
    if (pick == null || !mounted) return;
    final chosen = LatLng(pick.chosen.lat, pick.chosen.lon);
    setState(() {
      _places = pick.all;
      if (!_tracking) {
        _target = chosen;
        _resetRoute();
      }
    });
    await _drawTarget();
    await _map?.animateCamera(CameraUpdate.newLatLngZoom(chosen, 14));
  }

  Future<void> _openOffline() async {
    final bounds = await _map?.getVisibleRegion();
    if (bounds == null || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) =>
          OfflineSheet(strings: s, bounds: bounds, styleUrl: _style),
    );
  }

  void _onStyleLoaded() {
    _drawTarget();
    // Only on first load: switching to satellite must not move the camera.
    if (!_centred) {
      _centred = true;
      _goToMe();
    }
  }

  void _openEmergency() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => EmergencySheet(strings: s),
      );

  Future<void> _drawTarget() async {
    final map = _map;
    final t = _target;
    if (map == null) return;
    await map.clearFills();
    await map.clearCircles();
    await map.clearLines();
    final route = _route;
    if (route != null) {
      await map.addLine(LineOptions(
        geometry: [for (final (lat, lon) in route.points) LatLng(lat, lon)],
        lineColor: '#0B6E99',
        lineWidth: 5,
      ));
    }
    for (final place in _places) {
      await map.addCircle(CircleOptions(
        geometry: LatLng(place.lat, place.lon),
        circleRadius: 5,
        circleColor: '#0FB5A6',
        circleStrokeColor: '#FFFFFF',
        circleStrokeWidth: 2,
      ));
    }
    if (t == null) return;
    await map.addFill(FillOptions(
      geometry: [
        [
          for (final (lat, lon)
              in circlePoints(t.latitude, t.longitude, _radius))
            LatLng(lat, lon)
        ]
      ],
      fillColor: '#FFB020',
      fillOpacity: 0.2,
    ));
    await map.addCircle(CircleOptions(
      geometry: t,
      circleRadius: 9,
      circleColor: '#FFB020',
      circleStrokeColor: '#FFFFFF',
      circleStrokeWidth: 3,
    ));
  }

  void _resetRoute() {
    _route = null;
    _weather = null;
  }

  Future<void> _showRoute(String mode) async {
    final t = _target;
    // One request at a time, as the free routing server asks.
    if (t == null || _routing || !await _ensureLocation() || !mounted) return;
    setState(() => _routing = true);
    try {
      final me = await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
              locationSettings:
                  const LocationSettings(timeLimit: Duration(seconds: 20)));
      final route = await fetchRoute(
          mode, me.latitude, me.longitude, t.latitude, t.longitude);
      if (!mounted || _target != t) return;
      setState(() => _route = route);
      await _drawTarget();
      // Weather is extra: a failure must not hide the route.
      try {
        final weather = await fetchWeather(t.latitude, t.longitude);
        if (mounted && _target == t) setState(() => _weather = weather);
      } catch (_) {}
    } catch (_) {
      if (mounted) _say(s.routeFailed);
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  Future<void> _start() async {
    final t = _target;
    if (t == null || !await _ensureLocation()) return;
    await askNotifications();
    await _positions?.cancel();
    setState(() => _tracking = true);
    _positions = Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        intervalDuration: const Duration(seconds: 10),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'NavIQ',
          notificationText: s.tracking,
          enableWakeLock: true,
        ),
      ),
    ).listen((p) {
      final d = distanceM(p.latitude, p.longitude, t.latitude, t.longitude);
      if (!mounted) return;
      setState(() => _left = d);
      if (!_ringing && _snooze == null && hasArrived(d, _radius, p.accuracy)) {
        _ring();
      }
    }, onError: (_) => _say(s.locationOff));
  }

  Future<void> _ring() async {
    _snooze = null;
    setState(() => _ringing = true);
    await ring(s.arrived);
  }

  Future<void> _snoozeAlarm() async {
    await stopRing();
    setState(() => _ringing = false);
    _snooze = Timer(const Duration(minutes: 2), _ring);
  }

  Future<void> _stop() async {
    await _positions?.cancel();
    _positions = null;
    _snooze?.cancel();
    _snooze = null;
    await stopRing();
    if (!mounted) return;
    setState(() {
      _tracking = false;
      _ringing = false;
      _left = null;
    });
  }

  void _pick(LatLng point) {
    if (_tracking) return;
    setState(() {
      _target = point;
      _resetRoute();
    });
    _drawTarget();
  }

  void _help() => showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(s.help),
          content: Text(s.helpBody),
          actions: [
            // A test during a trip would let "Stop" end the trip.
            if (!_tracking) TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await askNotifications();
                await _ring();
              },
              child: Text(s.test),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_tracking,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) moveToBack();
      },
      child: Scaffold(
        body: Stack(children: [
          MapLibreMap(
            styleString: _satellite ? satelliteStyle : _style,
            initialCameraPosition:
                const CameraPosition(target: _dhaka, zoom: 11),
            myLocationEnabled: _located,
            trackCameraPosition: true,
            onMapCreated: (c) => _map = c,
            onStyleLoadedCallback: _onStyleLoaded,
            onMapLongClick: (Point<double> _, LatLng p) => _pick(p),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Material(
                  elevation: 3,
                  borderRadius: BorderRadius.circular(28),
                  color: scheme.surface.withValues(alpha: 0.94),
                  child: ListTile(
                    leading: const Icon(Icons.public, color: teal),
                    title: const Text('NavIQ',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(s.slogan),
                    trailing: TextButton(
                      onPressed: () => setLanguage(!s.bn),
                      child: Text(s.bn ? 'EN' : 'বাং'),
                    ),
                  ),
                ),
                if (_satellite)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Text(satelliteCredit,
                          style: Theme.of(context).textTheme.labelSmall),
                    ),
                  ),
                // Scrolls instead of overflowing when the panel is tall.
                Expanded(
                  child: Align(
                  alignment: Alignment.bottomRight,
                  child: SingleChildScrollView(
                  reverse: true,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FloatingActionButton.small(
                      heroTag: 'places',
                      tooltip: s.search,
                      onPressed: _openPlaces,
                      child: const Icon(Icons.search),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'offline',
                      tooltip: s.offline,
                      onPressed: _openOffline,
                      child: const Icon(Icons.download_for_offline),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: '3d',
                      onPressed: () {
                        _tilted = !_tilted;
                        _map?.animateCamera(
                            CameraUpdate.tiltTo(_tilted ? 60 : 0));
                      },
                      child: const Icon(Icons.threed_rotation),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'satellite',
                      tooltip: s.satellite,
                      onPressed: () => setState(() => _satellite = !_satellite),
                      child: Icon(_satellite ? Icons.map : Icons.satellite_alt),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'emergency',
                      tooltip: s.emergency,
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white,
                      onPressed: _openEmergency,
                      child: const Icon(Icons.sos),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'help',
                      onPressed: _help,
                      child: const Icon(Icons.help_outline),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton(
                      heroTag: 'me',
                      onPressed: _goToMe,
                      child: const Icon(Icons.my_location),
                    ),
                  ]),
                ))),
                const SizedBox(height: 12),
                TripPanel(
                  strings: s,
                  hasTarget: _target != null,
                  tracking: _tracking,
                  ringing: _ringing,
                  radius: _radius,
                  left: _left,
                  route: _route,
                  weather: _weather,
                  routing: _routing,
                  onRoute: _showRoute,
                  onRadius: (r) {
                    setState(() => _radius = r);
                    _drawTarget();
                  },
                  onStart: _start,
                  onStop: _stop,
                  onSnooze: _snoozeAlarm,
                  onClear: () {
                    setState(() {
                      _target = null;
                      _places = const [];
                      _resetRoute();
                    });
                    _drawTarget();
                  },
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
