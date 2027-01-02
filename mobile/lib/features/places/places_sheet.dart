import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../alarm/alarm_logic.dart';
import 'places.dart';

typedef PlacesPick = ({List<Place> all, Place chosen});

class PlacesSheet extends StatefulWidget {
  const PlacesSheet(
      {super.key,
      required this.strings,
      required this.lat,
      required this.lon,
      this.category});

  /// Category to load as soon as the sheet opens.
  final String? category;

  final Strings strings;
  final double lat, lon;

  @override
  State<PlacesSheet> createState() => _PlacesSheetState();
}

class _PlacesSheetState extends State<PlacesSheet> {
  List<Place> _results = const [];
  String _note = '';
  bool _busy = false;

  Strings get s => widget.strings;

  @override
  void initState() {
    super.initState();
    final key = widget.category;
    if (key != null) _load(() => nearby(key, widget.lat, widget.lon));
  }

  Future<void> _load(Future<(List<Place>, bool)> Function() fetch) async {
    if (_busy) return; // also keeps us within the services' usage limits
    setState(() {
      _busy = true;
      _note = '';
    });
    try {
      final (places, saved) = await fetch();
      if (!mounted) return;
      places.sort((a, b) => _far(a).compareTo(_far(b)));
      setState(() {
        _results = places;
        _note = places.isEmpty ? s.noResults : (saved ? s.savedResults : '');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _results = const [];
        _note = s.networkError;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  double _far(Place p) => distanceM(widget.lat, widget.lon, p.lat, p.lon);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search), hintText: s.search),
              onSubmitted: (text) {
                if (text.trim().isEmpty) return;
                _load(() async =>
                    (await searchPlaces(text.trim(), s.bn), false));
              },
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final key in categories.keys)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(
                      label: Text(s.category(key)),
                      onPressed: () => _load(
                          () => nearby(key, widget.lat, widget.lon)),
                    ),
                  ),
              ],
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_note.isNotEmpty)
            Padding(padding: const EdgeInsets.all(8), child: Text(_note)),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final p = _results[i];
                return ListTile(
                  leading: const Icon(Icons.place),
                  title: Text(p.label(s.bn),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(formatDistance(_far(p))),
                  onTap: () => Navigator.pop<PlacesPick>(
                      context, (all: _results, chosen: p)),
                );
              },
            ),
          ),
          const Text('© OpenStreetMap contributors',
              style: TextStyle(fontSize: 11)),
        ]),
      ),
    );
  }
}
