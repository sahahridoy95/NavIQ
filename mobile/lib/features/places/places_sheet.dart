import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../alarm/alarm_logic.dart';
import '../alarm/alarm_bridge.dart';
import 'category_style.dart';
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

  Widget _grid(BuildContext context) => GridView.extent(
        key: const ValueKey('grid'),
        maxCrossAxisExtent: 90,
        childAspectRatio: 0.92,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          for (final MapEntry(:key, :value) in categoryStyle.entries)
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _load(() => nearby(key, widget.lat, widget.lon)),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(
                    backgroundColor: value.$2,
                    child: Icon(value.$1, color: Colors.white)),
                const SizedBox(height: 4),
                Text(s.category(key),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelSmall),
              ]),
            ),
        ],
      );

  Widget _list() => ListView.builder(
        key: const ValueKey('list'),
        itemCount: _results.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: const Icon(Icons.grid_view),
                onPressed: () => setState(() => _results = const []),
              ),
            );
          }
          final p = _results[i - 1];
          final (icon, color) = styleOf(p.kind);
          final label = p.label(s.bn);
          return ListTile(
            leading: CircleAvatar(
                backgroundColor: color,
                child: Icon(icon, color: Colors.white, size: 20)),
            title: Text(label.isEmpty ? s.category(p.kind) : label,
                maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(formatDistance(_far(p))),
            trailing: p.phone.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.call, color: Colors.green),
                    onPressed: () => dial(p.phone).catchError((_) {}),
                  ),
            onTap: () => Navigator.pop<PlacesPick>(
                context, (all: _results, chosen: p)),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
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
          if (_busy) const LinearProgressIndicator(),
          if (_note.isNotEmpty)
            Padding(padding: const EdgeInsets.all(8), child: Text(_note)),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _results.isEmpty ? _grid(context) : _list(),
            ),
          ),
          const Text('© OpenStreetMap contributors',
              style: TextStyle(fontSize: 11)),
        ]),
      ),
    );
  }
}
