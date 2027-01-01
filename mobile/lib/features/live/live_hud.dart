import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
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
      required this.travelled});

  final Strings strings;
  final double speed, travelled;

  @override
  Widget build(BuildContext context) {
    final mode = travelMode(speed);
    return Card(
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Icon(
                key: ValueKey(mode),
                switch (mode) {
                  'walk' => Icons.directions_walk,
                  'cycle' => Icons.pedal_bike,
                  'vehicle' => Icons.directions_car,
                  _ => Icons.accessibility_new,
                },
                size: 32,
                color: teal),
          ),
          const SizedBox(width: 12),
          Text('${(speed * 3.6).round()} ${strings.kmh}',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(width: 16),
          Text(formatDistance(travelled)),
        ]),
      ),
    );
  }
}
