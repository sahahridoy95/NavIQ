import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';

/// What is drawn on the map.
typedef Layers = ({
  bool satellite,
  bool tilted,
  bool rail,
  bool sea,
  bool reports
});

class LayersSheet extends StatefulWidget {
  const LayersSheet(
      {super.key,
      required this.strings,
      required this.layers,
      required this.onChanged});

  final Strings strings;
  final Layers layers;
  final ValueChanged<Layers> onChanged;

  @override
  State<LayersSheet> createState() => _LayersSheetState();
}

class _LayersSheetState extends State<LayersSheet> {
  late Layers l = widget.layers;

  void _set(Layers next) {
    setState(() => l = next);
    widget.onChanged(next);
  }

  Layers _with(
          {bool? satellite,
          bool? tilted,
          bool? rail,
          bool? sea,
          bool? reports}) =>
      (
        satellite: satellite ?? l.satellite,
        tilted: tilted ?? l.tilted,
        rail: rail ?? l.rail,
        sea: sea ?? l.sea,
        reports: reports ?? l.reports,
      );

  Widget _base(IconData icon, bool satellite, List<Color> colors) {
    final on = l.satellite == satellite;
    return GestureDetector(
      onTap: () => _set(_with(satellite: satellite)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 84,
        height: 64,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors),
          border: Border.all(
              width: 3, color: on ? amber : Colors.transparent),
          boxShadow: const [
            BoxShadow(
                color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))
          ],
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }

  Widget _switch(
          IconData icon, String tip, bool value, ValueChanged<bool> set) =>
      Tooltip(
        message: tip,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: value ? teal : null),
          Switch(value: value, onChanged: set),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _base(Icons.map, false, const [teal, ocean]),
            const SizedBox(width: 16),
            _base(Icons.satellite_alt, true,
                const [Color(0xFF2F6B3A), Color(0xFF12261B)]),
          ]),
          const SizedBox(height: 16),
          Wrap(
              alignment: WrapAlignment.center,
              spacing: 20,
              runSpacing: 8,
              children: [
                _switch(Icons.view_in_ar, s.view3d, l.tilted,
                    (v) => _set(_with(tilted: v))),
                _switch(Icons.train, s.railLayer, l.rail,
                    (v) => _set(_with(rail: v))),
                _switch(Icons.sailing, s.seaLayer, l.sea,
                    (v) => _set(_with(sea: v))),
                _switch(Icons.report, s.reportLayer, l.reports,
                    (v) => _set(_with(reports: v))),
              ]),
          const SizedBox(height: 8),
          Text('OpenRailwayMap · OpenSeaMap · Mapzen terrain',
              style: Theme.of(context).textTheme.labelSmall),
        ]),
      ),
    );
  }
}
