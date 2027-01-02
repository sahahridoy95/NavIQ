import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_android/geolocator_android.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../core/fancy.dart';
import '../../core/language.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';
import '../alarm/alarm_bridge.dart';
import '../alarm/alarm_logic.dart';
import '../emergency/emergency_sheet.dart';
import '../live/live_hud.dart';
import '../menu/about_sheet.dart';
import '../menu/menu_drawer.dart';
import '../update/update_dialog.dart';
import '../update/update_service.dart';
import '../offline/offline_sheet.dart';
import '../places/places.dart';
import '../places/places_sheet.dart';
import '../route/route_service.dart';
import '../track/gpx.dart';
import 'map_style.dart';
import 'satellite_style.dart';
import 'trip_panel.dart';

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
  final _scaffold = GlobalKey<ScaffoldState>();
  bool _live = false; // recording the trip
  bool _follow = false; // camera follows the traveller
  String? _mapStyle;
  final List<DateTime> _times = [];
  final List<LatLng> _trail = [];
  Line? _trailLine;
  double _speed = 0;
  double _travelled = 0;
  Update? _update;
  List<Place> _places = const [];
  RouteResult? _route;
  Weather? _weather;
  bool _routing = false;

  Strings get s => appStrings.value;

  @override
  void initState() {
    super.initState();
    appStrings.addListener(_onLanguage);
    _findUpdate(silent: true);
    loadMapStyle().then((style) {
      if (mounted) setState(() => _mapStyle = style);
    });
  }

  Future<void> _findUpdate({bool silent = false}) async {
    try {
      final update = await checkUpdate();
      if (!mounted) return;
      setState(() => _update = update);
      if (silent) return;
      if (update == null) {
        _say(s.upToDate);
      } else {
        _showUpdate(update);
      }
    } catch (_) {
      // No release file yet, or no network.
      if (!silent && mounted) _say(s.upToDate);
    }
  }

  void _showUpdate(Update update) => showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => UpdateDialog(strings: s, update: update),
      );

  void _setTilt(bool on) {
    setState(() => _tilted = on);
    _map?.animateCamera(CameraUpdate.tiltTo(on ? 60 : 0));
  }

  /// Starts live tracking, or re-centres a trip already being recorded.
  Future<void> _setFollow(bool on) async {
    if (!on) {
      _stopLive();
      return;
    }
    if (!await _ensureLocation() || !mounted) return;
    if (!_live) {
      _trail.clear();
      _times.clear();
      final line = _trailLine;
      _trailLine = null;
      if (line != null) await _map?.removeLine(line);
    }
    // Set the view first: moving the camera afterwards would end following.
    await _map?.animateCamera(CameraUpdate.zoomTo(17));
    await _map?.animateCamera(CameraUpdate.tiltTo(55));
    if (!mounted) return;
    setState(() {
      if (!_live) {
        _speed = 0;
        _travelled = 0;
      }
      _live = true;
      _follow = true;
      _tilted = true;
    });
  }

  void _stopLive() => setState(() {
        _live = false;
        _follow = false;
      });

  Future<void> _saveTrack() async {
    final points = [
      for (var i = 0; i < _trail.length; i++)
        (_trail[i].latitude, _trail[i].longitude, _times[i])
    ];
    final now = DateTime.now().toIso8601String();
    final name = 'NavIQ-${now.substring(0, 19).replaceAll(':', '-')}.gpx';
    try {
      final ok = await saveToDownloads(name, gpxTrack(points));
      if (mounted) _say(ok ? '${s.saved}: Download/$name' : s.saveFailed);
    } catch (_) {
      if (mounted) _say(s.saveFailed);
    }
  }

  Future<void> _onLocation(UserLocation at) async {
    if (!_live || !mounted) return;
    setState(() => _speed = at.speed ?? 0);
    if ((at.horizontalAccuracy ?? 999) > 50) return;
    final p = at.position;
    if (_trail.isNotEmpty) {
      final last = _trail.last;
      final step = distanceM(
          last.latitude, last.longitude, p.latitude, p.longitude);
      if (step < 8) return;
      setState(() => _travelled += step);
    }
    _trail.add(p);
    _times.add(DateTime.now());
    if (_trail.length == 2) setState(() {}); // Enables the save button.
    await _drawTrail();
  }

  Future<void> _drawTrail() async {
    final map = _map;
    if (map == null || _trail.length < 2) return;
    final options = LineOptions(
        geometry: List.of(_trail), lineColor: '#E5484D', lineWidth: 4);
    try {
      final line = _trailLine;
      if (line == null) {
        _trailLine = await map.addLine(options);
      } else {
        await map.updateLine(line, options);
      }
    } catch (_) {
      _trailLine = null; // Style is reloading; drawn again on load.
    }
  }

  void _openAbout() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AboutCard(strings: s),
          ),
        ),
      );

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

  Future<void> _openPlaces([String? category]) async {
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
      builder: (_) => PlacesSheet(
          strings: s,
          lat: from.latitude,
          lon: from.longitude,
          category: category),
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
          OfflineSheet(strings: s, bounds: bounds, styleUrl: styleUrl),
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
    _trailLine = null;
    await _drawTrail();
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

  Widget _roundButton(IconData icon, String tip, VoidCallback onTap,
          {bool active = false}) =>
      IconButton(
        tooltip: tip,
        onPressed: onTap,
        isSelected: active,
        style: active
            ? IconButton.styleFrom(
                backgroundColor: teal, foregroundColor: Colors.white)
            : null,
        icon: Icon(icon),
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = _mapStyle;
    const quick = {
      'hospital': Icons.local_hospital,
      'pharmacy': Icons.medication,
      'atm': Icons.atm,
      'food': Icons.restaurant,
      'fuel': Icons.local_gas_station,
      'police': Icons.local_police,
    };
    return PopScope(
      canPop: !_tracking,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) moveToBack();
      },
      child: Scaffold(
        key: _scaffold,
        drawer: MenuDrawer(
          strings: s,
          satellite: _satellite,
          tilted: _tilted,
          following: _live,
          onSatellite: (v) => setState(() => _satellite = v),
          onTilt: _setTilt,
          onFollow: _setFollow,
          onLanguage: setLanguage,
          onSearch: _openPlaces,
          onOffline: _openOffline,
          onEmergency: _openEmergency,
          onHelp: _help,
          onUpdate: _findUpdate,
          onAbout: _openAbout,
        ),
        body: Stack(children: [
          if (style == null)
            const Center(child: CircularProgressIndicator())
          else
            MapLibreMap(
              styleString: _satellite ? satelliteStyle : style,
              initialCameraPosition:
                  const CameraPosition(target: _dhaka, zoom: 11),
              myLocationEnabled: _located,
              trackCameraPosition: true,
              myLocationTrackingMode: _follow
                  ? MyLocationTrackingMode.trackingGps
                  : MyLocationTrackingMode.none,
              myLocationRenderMode: _live
                  ? MyLocationRenderMode.gps
                  : MyLocationRenderMode.normal,
              onUserLocationUpdated: _onLocation,
              onCameraTrackingDismissed: () =>
                  setState(() => _follow = false),
              onMapCreated: (c) => _map = c,
              onStyleLoadedCallback: _onStyleLoaded,
              onMapLongClick: (Point<double> _, LatLng p) => _pick(p),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(children: [
                Floating(
                  child: Row(children: [
                    IconButton(
                      tooltip: s.menu,
                      onPressed: () => _scaffold.currentState?.openDrawer(),
                      icon: const Icon(Icons.menu),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: _openPlaces,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: Text(s.search, style: text.bodyLarge),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(right: 6),
                      child: IconBadge(Icons.public),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    children: [
                      for (final MapEntry(:key, :value) in quick.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Floating(
                            child: InkWell(
                              onTap: () => _openPlaces(key),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12),
                                child: Row(children: [
                                  Icon(value, size: 16, color: teal),
                                  const SizedBox(width: 6),
                                  Text(s.category(key), style: text.labelLarge),
                                ]),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_update != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: ActionChip(
                      backgroundColor: amber,
                      avatar:
                          const Icon(Icons.system_update, size: 18, color: navy),
                      label: Text('${s.updateReady} ${_update!.version}',
                          style: const TextStyle(color: navy)),
                      onPressed: () => _showUpdate(_update!),
                    ),
                  ),
                if (_satellite)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Floating(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        child: Text(satelliteCredit, style: text.labelSmall),
                      ),
                    ),
                  ),
                // Scrolls instead of overflowing when space is short.
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: SingleChildScrollView(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Floating(
                          child: Column(children: [
                            _roundButton(
                                Icons.layers,
                                s.satellite,
                                () => setState(() => _satellite = !_satellite),
                                active: _satellite),
                            _roundButton(Icons.view_in_ar, s.view3d,
                                () => _setTilt(!_tilted),
                                active: _tilted),
                            _roundButton(Icons.navigation, s.live,
                                () => _setFollow(true),
                                active: _follow),
                          ]),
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
                          heroTag: 'me',
                          onPressed: _goToMe,
                          child: const Icon(Icons.my_location),
                        ),
                      ]),
                    ),
                  ),
                ),
                if (_live) ...[
                  LiveHud(
                    strings: s,
                    speed: _speed,
                    travelled: _travelled,
                    onSave: _trail.length < 2 ? null : _saveTrack,
                    onStop: _stopLive,
                  ),
                  const SizedBox(height: 8),
                ],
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
