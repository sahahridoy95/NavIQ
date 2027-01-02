import 'package:flutter/material.dart';

import '../../core/fancy.dart';
import '../../core/strings.dart';
import '../alarm/alarm_logic.dart';

/// Rough guess from speed in metres per second.
String travelMode(double speed) => speed < 0.5
    ? 'still'
    : speed < 2.5
        ? 'walk'
        : speed < 7
            ? 'cycle'
            : 'vehicle';

class LiveHud extends StatelessWidget {
  const LiveHud(
      {super.key,
      required this.strings,
      required this.speed,
      required this.travelled,
      required this.onSave,
      required this.onStop});

  final Strings strings;
  final double speed, travelled;
  final VoidCallback? onSave;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final mode = travelMode(speed);
    return Floating(
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: IconBadge(
                key: ValueKey(mode),
                switch (mode) {
                  'walk' => Icons.directions_walk,
                  'cycle' => Icons.pedal_bike,
                  'vehicle' => Icons.directions_car,
                  _ => Icons.accessibility_new,
                }),
          ),
          const SizedBox(width: 10),
          Text('${(speed * 3.6).round()} ${strings.kmh}',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(width: 12),
          Text(formatDistance(travelled)),
          IconButton(
              tooltip: strings.saveTrack,
              onPressed: onSave,
              icon: const Icon(Icons.save_alt)),
          IconButton(
              tooltip: strings.stop,
              onPressed: onStop,
              icon: const Icon(Icons.close)),
        ]),
      ),
    );
  }
}
