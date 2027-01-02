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
import '../alarm/celebration.dart';
import '../emergency/emergency_sheet.dart';
import '../layers/layers_sheet.dart';
import '../markers/pins.dart';
import '../markers/vehicles.dart';
import '../reports/reports.dart';
import '../live/live_hud.dart';
import '../live/route_follow.dart';
import '../menu/about_sheet.dart';
import '../menu/menu_drawer.dart';
import '../update/update_dialog.dart';
import '../update/update_service.dart';
import '../offline/offline_sheet.dart';
import '../emergency/sos_contacts.dart';
import '../places/category_style.dart';
import '../places/place_card.dart';
import '../places/places.dart';
import '../places/places_sheet.dart';
import '../route/route_service.dart';
import '../share/live_share.dart';
import '../track/gpx.dart';
import '../weather/weather.dart';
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
  bool _tilted = true;
  bool _rail = false;
  bool _sea = false;
  bool _showReports = true;
  List<Report> _reports = const [];
  DateTime _reportsAt = DateTime(0);
  String _kind = 'walk';
  Symbol? _me;
  LatLng? _meAt;
  double _heading = 0;
  bool _placingMe = false;
  String _routeMode = 'car';
  double? _routeLeft;
  int _offCount = 0;
  DateTime _reroutedAt = DateTime(0);
  int _orbit = 0;
  LiveShare? _share;
  bool _startingShare = false;
  DateTime _sharedAt = DateTime(0);
  Weather? _here;
  DateTime _hereAt = DateTime(0);
  bool _drawing = false;
  bool _redraw = false;
  Timer? _watchdog;
  DateTime _fixAt = DateTime.now();
  double _fixSpeed = 0;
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

  void _stopLive() {
    setState(() {
      _live = false;
      _follow = false;
      _routeLeft = null;
    });
    final me = _me;
    _me = null;
    _meAt = null;
    if (me != null) _map?.removeSymbol(me).catchError((_) {});
  }

  /// The traveller's model, turned to the direction of travel.
  Future<void> _placeMe() async {
    final map = _map;
    final at = _meAt;
    if (map == null || at == null || !_live || _placingMe) return;
    _placingMe = true;
    try {
      final options = SymbolOptions(
          geometry: at,
          iconImage: 'me-$_kind',
          iconSize: 0.9,
          iconRotate: (_heading - (map.cameraPosition?.bearing ?? 0)) % 360,
          iconAnchor: 'center',
          zIndex: 10);
      final me = _me;
      if (me == null) {
        _me = await map.addSymbol(options);
      } else {
        await map.updateSymbol(me, options);
      }
    } catch (_) {
      _me = null; // Style is reloading.
    } finally {
      _placingMe = false;
    }
  }

  void _setKind(String kind) {
    setState(() => _kind = kind);
    _placeMe();
  }

  /// Remaining distance, and a fresh route after clearly leaving this one.
  Future<void> _followRoute(LatLng p) async {
    final route = _route;
    final t = _target;
    if (route == null || t == null) return;
    final progress = routeProgress(route.points, p.latitude, p.longitude);
    setState(() => _routeLeft = progress.left);
    _offCount = progress.off > 60 ? _offCount + 1 : 0;
    if (_offCount < 3 ||
        _routeMode == 'air' ||
        _routing ||
        DateTime.now().difference(_reroutedAt).inSeconds < 30) {
      return;
    }
    _reroutedAt = DateTime.now();
    _offCount = 0;
    try {
      final fresh = await fetchRoute(
          _routeMode, p.latitude, p.longitude, t.latitude, t.longitude);
      if (!mounted || _target != t) return;
      setState(() => _route = fresh);
      await _drawTarget();
    } catch (_) {} // Offline: keep the old route.
  }

  /// A slow fly-around at street level; press again or touch stop to end.
  Future<void> _orbitAt(LatLng at) async {
    final run = ++_orbit;
    setState(() {
      _tilted = true;
      _follow = false;
    });
    for (var turn = 0; turn <= 4; turn++) {
      if (!mounted || run != _orbit) return;
      await _map?.animateCamera(
          CameraUpdate.newCameraPosition(CameraPosition(
              target: at, zoom: 17.4, tilt: 60, bearing: turn * 90.0 % 360)),
          duration: const Duration(milliseconds: 2600));
      await Future<void>.delayed(const Duration(milliseconds: 2600));
    }
  }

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
    final before = _meAt;
    if (before == null ||
        distanceM(before.latitude, before.longitude, p.latitude, p.longitude) >
            4) {
      if (before != null) {
        _heading = bearingDeg(
            before.latitude, before.longitude, p.latitude, p.longitude);
      }
      _meAt = p;
    }
    _placeMe();
    _followRoute(p);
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
    _watchdog?.cancel();
    final share = _share;
    if (share != null) stopShare(share).catchError((_) {});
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
          CameraUpdate.newCameraPosition(CameraPosition(
          target: LatLng(p.latitude, p.longitude),
          zoom: 15.5,
          tilt: _tilted ? 50 : 0)));
      _loadHere(p.latitude, p.longitude);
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
    await _map?.animateCamera(CameraUpdate.newLatLngZoom(chosen, 15));
  }

  Future<void> _loadHere(double lat, double lon) async {
    if (DateTime.now().difference(_hereAt).inMinutes < 10) return;
    _hereAt = DateTime.now();
    try {
      final w = await fetchWeather(lat, lon);
      if (mounted) setState(() => _here = w);
    } catch (_) {
      _hereAt = DateTime(0); // Offline: try again next time.
    }
  }

  /// Current position, else the last known one (flagged as old), else null.
  Future<(Position, bool old)?> _position() async {
    if (!await _ensureLocation()) return null;
    try {
      return (
        await Geolocator.getCurrentPosition(
            locationSettings:
                const LocationSettings(timeLimit: Duration(seconds: 8))),
        false
      );
    } catch (_) {
      final last = await Geolocator.getLastKnownPosition();
      return last == null ? null : (last, true);
    }
  }

  Future<void> _openWeather() async {
    var at = _map?.cameraPosition?.target ?? _dhaka;
    if (_located) {
      try {
        final p = await Geolocator.getLastKnownPosition();
        if (p != null) at = LatLng(p.latitude, p.longitude);
      } catch (_) {}
    }
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          WeatherSheet(strings: s, lat: at.latitude, lon: at.longitude),
    );
  }

  /// Starts a live share (or returns the running one); null when it cannot.
  Future<LiveShare?> _beginShare() async {
    if (_share != null) return _share;
    if (!liveShareEnabled || _startingShare) return null;
    if (!await _ensureLocation()) return null;
    _startingShare = true;
    try {
      await askNotifications();
      final share = await startShare();
      if (!mounted) return null;
      setState(() => _share = share);
      _sharedAt = DateTime(0);
      // While a trip runs the stream is already open and keeps running.
      await _syncStream();
      final known = await Geolocator.getLastKnownPosition();
      if (known != null) await _push(known.latitude, known.longitude);
      return share;
    } catch (_) {
      return null;
    } finally {
      _startingShare = false;
    }
  }

  Future<void> _push(double lat, double lon) async {
    final share = _share;
    if (share == null) return;
    if (DateTime.now().difference(_sharedAt).inSeconds < 15) return;
    _sharedAt = DateTime.now();
    try {
      if (!await updateShare(share, lat, lon) && _share == share) {
        if (mounted) _say(s.shareEnded);
        await _endShare();
      }
    } catch (_) {} // No network: the next fix tries again.
  }

  Future<void> _endShare() async {
    final share = _share;
    if (share == null || !mounted) return;
    setState(() => _share = null);
    await _syncStream();
    try {
      await stopShare(share);
    } catch (_) {} // It expires by itself.
  }

  Future<void> _sendLiveLink() async {
    final share = await _beginShare();
    if (share == null) {
      if (mounted) _say(s.shareFailed);
      return;
    }
    await shareText('${s.liveShare}: ${share.link}');
  }

  Future<void> _sendLocation() async {
    final at = await _position();
    if (at == null) {
      if (mounted) _say(s.noFix);
      return;
    }
    await shareText(
        '${s.myLocation}: ${mapLink(at.$1.latitude, at.$1.longitude)}');
  }

  void _openShare() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const IconBadge(Icons.my_location),
              title: Text(s.myLocation),
              onTap: () {
                Navigator.pop(sheet);
                _sendLocation();
              },
            ),
            if (liveShareEnabled)
              ListTile(
                leading: const IconBadge(Icons.share_location),
                title: Text(s.liveShare),
                onTap: () {
                  Navigator.pop(sheet);
                  _sendLiveLink();
                },
              ),
          ]),
        ),
      );

  Future<void> _sos(List<String> numbers) async {
    // Position and live link first: the SMS app then covers this screen.
    final at = await _position();
    final share = await _beginShare();
    final message = sosMessage(s.bn,
        lat: at?.$1.latitude,
        lon: at?.$1.longitude,
        old: at?.$2 ?? false,
        live: share?.link);
    try {
      if (numbers.isEmpty) {
        await shareText(message);
      } else {
        await composeSms(numbers, message);
      }
    } catch (_) {
      await shareText(message);
    }
  }

  void _onSymbol(Symbol symbol) {
    final data = symbol.data;
    if (data == null) return;
    final kind = data['report'];
    if (kind != null) {
      final info = reportKinds[kind];
      if (info != null) _say(s.bn ? info.$3 : info.$4);
      return;
    }
    final place = Place.fromJson(Map<String, dynamic>.from(data));
    _openCard(place);
  }

  Future<void> _openCard(Place place) async {
    double? metres;
    try {
      final me =
          _located ? await Geolocator.getLastKnownPosition() : null;
      if (me != null) {
        metres = distanceM(me.latitude, me.longitude, place.lat, place.lon);
      }
    } catch (_) {}
    if (!mounted) return;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => PlaceCard(strings: s, place: place, metres: metres),
    );
    if (!mounted) return;
    if (action == 'orbit') {
      await _orbitAt(LatLng(place.lat, place.lon));
      return;
    }
    if (action != 'go' || _tracking) return;
    _pick(LatLng(place.lat, place.lon));
    await _showRoute('car');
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

  Future<void> _onStyleLoaded() async {
    await _addPins();
    await _drawTarget();
    // Only on first load: switching to satellite must not move the camera.
    if (!_centred) {
      _centred = true;
      _goToMe();
    }
  }

  Future<void> _openEmergency() async {
    final category = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => EmergencySheet(strings: s, onSos: _sos),
    );
    if (category != null && mounted) await _openPlaces(category);
  }

  /// Marker images belong to the style, so they are added after every load.
  Future<void> _addPins() async {
    final map = _map;
    if (map == null) return;
    try {
      await map.addImage('pin-target', await pinImage(Icons.flag, amber));
      for (final key in travelKinds.keys) {
        await map.addImage('me-$key', await vehicleImage(key));
      }
      await map.addImage('pin-place', await pinImage(Icons.place, ocean));
      for (final MapEntry(:key, :value) in categoryStyle.entries) {
        await map.addImage('pin-$key', await pinImage(value.$1, value.$2));
      }
      for (final MapEntry(:key, :value) in reportKinds.entries) {
        await map.addImage('report-$key', await pinImage(value.$1, value.$2));
      }
      await map.setSymbolIconAllowOverlap(true);
    } catch (_) {} // The style changed again; the next load adds them.
  }

  /// One drawing pass at a time, so quick changes cannot leave duplicates.
  Future<void> _drawTarget() async {
    if (_drawing) {
      _redraw = true;
      return;
    }
    _drawing = true;
    try {
      do {
        _redraw = false;
        await _paint();
      } while (_redraw && mounted);
    } catch (_) {
      // Style is reloading; drawn again when it has loaded.
    } finally {
      _drawing = false;
    }
  }

  SymbolOptions _pin(LatLng at, String image, [double size = 1]) =>
      SymbolOptions(
          geometry: at,
          iconImage: image,
          iconSize: size,
          iconAnchor: 'bottom');

  Future<void> _paint() async {
    final map = _map;
    final t = _target;
    if (map == null) return;
    await map.clearSymbols();
    _me = null;
    await map.clearFills();
    await map.clearLines();
    _trailLine = null;
    await _drawTrail();
    final route = _route;
    if (route != null) {
      final line = [for (final (lat, lon) in route.points) LatLng(lat, lon)];
      // A soft glow, then a white casing under the blue line.
      await map.addLine(LineOptions(
          geometry: line,
          lineColor: '#4CC3FF',
          lineWidth: 18,
          lineBlur: 10,
          lineOpacity: 0.55));
      await map.addLine(
          LineOptions(geometry: line, lineColor: '#FFFFFF', lineWidth: 9));
      await map.addLine(
          LineOptions(geometry: line, lineColor: '#1A73E8', lineWidth: 5.5));
    }
    if (t != null) {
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
    }
    final symbols = <SymbolOptions>[];
    final data = <Map<String, dynamic>>[];
    for (final place in _places) {
      symbols.add(_pin(
          LatLng(place.lat, place.lon),
          'pin-${categoryStyle.containsKey(place.kind) ? place.kind : 'place'}',
          0.8));
      data.add(place.toJson());
    }
    if (_showReports) {
      for (final r in _reports) {
        symbols.add(_pin(LatLng(r.lat, r.lon), 'report-${r.kind}', 0.85));
        data.add({'report': r.kind});
      }
    }
    if (t != null) {
      symbols.add(_pin(t, 'pin-target', 1.1));
      data.add({
        'name': s.destination,
        'nameBn': '',
        'lat': t.latitude,
        'lon': t.longitude,
      });
    }
    if (symbols.isNotEmpty) await map.addSymbols(symbols, data);
    await _placeMe();
  }

  /// Reports for the visible area, at most every 30 seconds unless [force].
  Future<void> _loadReports({bool force = false}) async {
    if (!reportsEnabled || !_showReports) return;
    if (!force && DateTime.now().difference(_reportsAt).inSeconds < 30) return;
    final b = await _map?.getVisibleRegion();
    if (b == null) return;
    _reportsAt = DateTime.now();
    try {
      final reports = await fetchReports(b.southwest.latitude,
          b.southwest.longitude, b.northeast.latitude, b.northeast.longitude);
      if (!mounted) return;
      setState(() => _reports = reports);
      await _drawTarget();
    } catch (_) {} // Offline: keep what is on screen.
  }

  Future<void> _report() async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => ReportSheet(bn: s.bn),
    );
    if (kind == null || !await _ensureLocation()) return;
    try {
      // Reports are always for where the traveller is standing now.
      final p = await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(timeLimit: Duration(seconds: 20)));
      await sendReport(kind, p.latitude, p.longitude);
      if (!mounted) return;
      _say(s.sent);
      setState(() => _showReports = true);
      await _loadReports(force: true);
    } catch (_) {
      if (mounted) _say(s.sendFailed);
    }
  }

  void _setLayers(Layers l) {
    if (l.tilted != _tilted) _setTilt(l.tilted);
    setState(() {
      _satellite = l.satellite;
      _rail = l.rail;
      _sea = l.sea;
      _showReports = l.reports;
    });
    _drawTarget();
    _loadReports(force: true);
  }

  void _openLayers() => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => LayersSheet(
          strings: s,
          layers: (
            satellite: _satellite,
            tilted: _tilted,
            rail: _rail,
            sea: _sea,
            reports: _showReports
          ),
          onChanged: _setLayers,
        ),
      );

  Future<void> _open(String url) async {
    try {
      await openUrl(url);
    } catch (_) {} // No browser: nothing to open.
  }

  void _resetRoute() {
    _route = null;
    _routeLeft = null;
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
      setState(() {
        _route = route;
        _routeMode = mode;
        _routeLeft = route.metres;
        _kind = switch (mode) {
          'bike' => 'cycle',
          'foot' => 'walk',
          'air' => 'plane',
          _ => const ['cng', 'moto', 'bus'].contains(_kind) ? _kind : 'car',
        };
      });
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

  /// One location stream serves both the alarm and live sharing: it runs
  /// while either needs it, with a notification so Android keeps it alive.
  Future<void> _syncStream() async {
    final needed = _tracking || _share != null;
    if (!needed) {
      await _positions?.cancel();
      _positions = null;
      return;
    }
    _positions ??= Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.high,
        intervalDuration: const Duration(seconds: 10),
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: 'NavIQ',
          notificationText: _tracking ? s.tracking : s.liveOn,
          enableWakeLock: true,
        ),
      ),
    ).listen(_onFix, onError: (_) => _say(s.locationOff));
  }

  void _onFix(Position p) {
    if (!mounted) return;
    _push(p.latitude, p.longitude);
    final t = _target;
    if (!_tracking || t == null) return;
    final d = distanceM(p.latitude, p.longitude, t.latitude, t.longitude);
    _fixAt = DateTime.now();
    _fixSpeed = p.speed;
    setState(() => _left = d);
    if (!_ringing && _snooze == null && hasArrived(d, _radius, p.accuracy)) {
      _ring();
    }
  }

  Future<void> _start() async {
    final t = _target;
    if (t == null || !await _ensureLocation()) return;
    await askNotifications();
    setState(() => _tracking = true);
    await _syncStream();
    _fixAt = DateTime.now();
    _watchdog?.cancel();
    _watchdog = Timer.periodic(const Duration(seconds: 15), (_) {
      final d = _left;
      if (d != null &&
          !_ringing &&
          _snooze == null &&
          shouldRingBlind(d, _fixSpeed,
              DateTime.now().difference(_fixAt).inSeconds, _radius)) {
        _fixSpeed = 0; // Ring once per loss of signal.
        _ring();
      }
    });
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
    _tracking = false;
    await _syncStream();
    _snooze?.cancel();
    _snooze = null;
    _watchdog?.cancel();
    _left = null;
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
    return PopScope(
      canPop: !_tracking && _share == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) moveToBack();
      },
      child: Scaffold(
        key: _scaffold,
        drawer: MenuDrawer(
          strings: s,
          following: _live,
          onLayers: _openLayers,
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
              styleString: composeStyle(style,
                  satellite: _satellite, rail: _rail, sea: _sea),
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
              onMapCreated: (c) {
                _map = c;
                c.onSymbolTapped.add(_onSymbol);
              },
              onStyleLoadedCallback: _onStyleLoaded,
              onCameraIdle: _loadReports,
              onMapLongClick: (Point<double> _, LatLng p) => _pick(p),
            ),
          if (_ringing) const Positioned.fill(child: Celebration()),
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
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    children: [
                      for (final MapEntry(:key, :value) in categoryStyle.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Tooltip(
                            message: s.category(key),
                            child: Material(
                              elevation: 4,
                              shape: const CircleBorder(),
                              color: value.$2,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _openPlaces(key),
                                child: SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: Icon(value.$1,
                                        size: 22, color: Colors.white)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(children: [
                    ActionChip(
                      elevation: 4,
                      avatar: Icon(
                          _here == null
                              ? Icons.wb_cloudy
                              : weatherStyle(_here!.code).$1,
                          size: 18,
                          color: _here == null
                              ? ocean
                              : weatherStyle(_here!.code).$2),
                      label: Text(_here == null
                          ? s.weatherTitle
                          : '${_here!.celsius.round()}°'),
                      onPressed: _openWeather,
                    ),
                    const SizedBox(width: 8),
                    if (_share != null)
                      Flexible(
                        child: InputChip(
                          elevation: 4,
                          avatar: const Icon(Icons.sensors,
                              size: 18, color: Colors.red),
                          label: Text(s.liveOn,
                              overflow: TextOverflow.ellipsis),
                          onPressed: _sendLiveLink,
                          onDeleted: _endShare,
                        ),
                      ),
                  ]),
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
                        child: Row(children: [
                          Expanded(
                              child: Text(satelliteCredit,
                                  style: text.labelSmall)),
                          IconButton(
                            tooltip: 'Google Satellite',
                            icon: const Icon(Icons.hd),
                            onPressed: () {
                              final at =
                                  _map?.cameraPosition?.target ?? _dhaka;
                              _open(googleSatelliteUrl(
                                  at.latitude, at.longitude));
                            },
                          ),
                        ]),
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
                            _roundButton(Icons.layers, s.layers, _openLayers),
                            _roundButton(Icons.view_in_ar, s.view3d, () {
                              _orbit++;
                              _setTilt(!_tilted);
                            }, active: _tilted),
                            _roundButton(Icons.threed_rotation, 'Street 3D', () {
                              final at = _target ??
                                  _meAt ??
                                  _map?.cameraPosition?.target ??
                                  _dhaka;
                              _orbitAt(at);
                            }),
                            _roundButton(Icons.navigation, s.live,
                                () => _setFollow(true),
                                active: _follow),
                            _roundButton(Icons.share_location, s.share,
                                _openShare,
                                active: _share != null),
                          ]),
                        ),
                        const SizedBox(height: 8),
                        if (reportsEnabled) ...[
                          FloatingActionButton.small(
                            heroTag: 'report',
                            tooltip: s.report,
                            backgroundColor: amber,
                            foregroundColor: navy,
                            onPressed: _report,
                            child: const Icon(Icons.add_alert),
                          ),
                          const SizedBox(height: 8),
                        ],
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
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  child: !_live
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: LiveHud(
                    strings: s,
                    kind: _kind,
                            onKind: _setKind,
                            left: _routeLeft,
                            eta: _routeLeft == null ||
                                    _route == null ||
                                    _route!.metres <= 0
                                ? null
                                : _route!.seconds *
                                    _routeLeft! /
                                    _route!.metres,
                    speed: _speed,
                    travelled: _travelled,
                    onSave: _trail.length < 2 ? null : _saveTrack,
                    onStop: _stopLive,
                  ),
                        ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.bottomCenter,
                  child: TripPanel(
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
                  onStreet: () => _open(
                      streetViewUrl(_target!.latitude, _target!.longitude)),
                  onTransit: () => _open(
                      'https://www.google.com/maps/dir/?api=1&travelmode=transit'
                      '&destination=${_target!.latitude},${_target!.longitude}'),
                  onShare: () => shareText(
                      'https://www.openstreetmap.org/?mlat=${_target!.latitude}'
                      '&mlon=${_target!.longitude}#map=16/'
                      '${_target!.latitude}/${_target!.longitude}'),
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
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
