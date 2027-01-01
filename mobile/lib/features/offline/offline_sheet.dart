import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../core/strings.dart';
import 'offline_rules.dart';

class OfflineSheet extends StatefulWidget {
  const OfflineSheet(
      {super.key,
      required this.strings,
      required this.bounds,
      required this.styleUrl});

  final Strings strings;
  final LatLngBounds bounds;
  final String styleUrl;

  @override
  State<OfflineSheet> createState() => _OfflineSheetState();
}

class _OfflineSheetState extends State<OfflineSheet> {
  List<OfflineRegion> _regions = const [];
  double? _progress; // 0..100 while downloading
  String _note = '';

  Strings get s => widget.strings;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final regions = await getListOfRegions();
      if (mounted) setState(() => _regions = regions);
    } catch (_) {
      if (mounted) setState(() => _note = s.downloadFailed);
    }
  }

  void _finish(String note) {
    if (!mounted) return;
    setState(() {
      _progress = null;
      _note = note;
    });
    _refresh();
  }

  Future<void> _download() async {
    final b = widget.bounds;
    if (!areaSmallEnough(b.northeast.latitude - b.southwest.latitude,
        b.northeast.longitude - b.southwest.longitude)) {
      setState(() => _note = s.zoomIn);
      return;
    }
    setState(() {
      _progress = 0;
      _note = '';
    });
    final now = DateTime.now();
    try {
      await downloadOfflineRegion(
        OfflineRegionDefinition(
          bounds: b,
          mapStyleUrl: widget.styleUrl,
          minZoom: 5,
          maxZoom: 14,
        ),
        metadata: {'name': '${now.day}/${now.month}/${now.year}'},
        onEvent: (status) {
          if (status is Success) {
            _finish(s.downloaded);
          } else if (status is InProgress) {
            if (mounted && _progress != null) {
              setState(() => _progress = status.progress);
            }
          } else {
            _finish(s.downloadFailed);
          }
        },
      );
    } catch (_) {
      _finish(s.downloadFailed);
    }
  }

  Future<void> _delete(int id) async {
    try {
      await deleteOfflineRegion(id);
    } catch (_) {
      if (mounted) setState(() => _note = s.downloadFailed);
    }
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.offline, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (progress == null)
              FilledButton.icon(
                onPressed: _download,
                icon: const Icon(Icons.download),
                label: Text(s.downloadArea),
              )
            else ...[
              LinearProgressIndicator(value: progress / 100),
              Text('${progress.round()}%', textAlign: TextAlign.center),
            ],
            if (_note.isNotEmpty)
              Padding(padding: const EdgeInsets.all(8), child: Text(_note)),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final r in _regions)
                  ListTile(
                    leading: const Icon(Icons.map),
                    title: Text('${r.metadata['name'] ?? r.id}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(r.id),
                    ),
                  ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
