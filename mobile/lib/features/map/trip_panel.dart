import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
import '../alarm/alarm_logic.dart';
import '../route/route_service.dart';

class TripPanel extends StatelessWidget {
  const TripPanel({
    super.key,
    required this.strings,
    required this.hasTarget,
    required this.tracking,
    required this.ringing,
    required this.radius,
    required this.left,
    required this.route,
    required this.weather,
    required this.routing,
    required this.onRoute,
    required this.onRadius,
    required this.onStart,
    required this.onStop,
    required this.onSnooze,
    required this.onClear,
  });

  final Strings strings;
  final bool hasTarget, tracking, ringing;
  final double radius;
  final double? left;
  final RouteResult? route;
  final Weather? weather;
  final bool routing;
  final ValueChanged<String> onRoute;
  final ValueChanged<double> onRadius;
  final VoidCallback onStart, onStop, onSnooze, onClear;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _content(text),
        ),
      ),
    );
  }

  List<Widget> _content(TextTheme text) {
    if (ringing) {
      return [
        const Icon(Icons.alarm_on, size: 56, color: amber),
        Text(strings.arrived,
            textAlign: TextAlign.center, style: text.headlineSmall),
        const SizedBox(height: 12),
        FilledButton(onPressed: onStop, child: Text(strings.stop)),
        TextButton(onPressed: onSnooze, child: Text(strings.snooze)),
      ];
    }
    if (tracking) {
      return [
        Text(strings.remaining, textAlign: TextAlign.center),
        Text(left == null ? '…' : formatDistance(left!),
            textAlign: TextAlign.center, style: text.displaySmall),
        const SizedBox(height: 8),
        FilledButton.tonal(onPressed: onStop, child: Text(strings.stop)),
      ];
    }
    if (!hasTarget) {
      return [
        Text(strings.hint,
            textAlign: TextAlign.center, style: text.titleMedium),
      ];
    }
    final r = route, w = weather;
    return [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(strings.route),
        for (final mode in routeModes)
          IconButton(
            tooltip: mode,
            onPressed: routing ? null : () => onRoute(mode),
            icon: Icon(switch (mode) {
              'car' => Icons.directions_car,
              'bike' => Icons.directions_bike,
              _ => Icons.directions_walk,
            }),
          ),
      ]),
      if (routing) const LinearProgressIndicator(),
      if (r != null) ...[
        Text(
            '${formatDistance(r.metres)} · '
            '${formatDuration(r.seconds, strings.bn)}',
            textAlign: TextAlign.center,
            style: text.titleLarge),
        if (w != null)
          Text(
              '${strings.weather(weatherKind(w.code))} · '
              '${w.celsius.round()}°C',
              textAlign: TextAlign.center),
        Text(
            '© OpenStreetMap · openstreetmap.org/fixthemap · Open-Meteo',
            textAlign: TextAlign.center,
            style: text.labelSmall),
      ],
      Text(strings.radius),
      Wrap(
        spacing: 8,
        children: [
          for (final r in const [500.0, 1000.0, 2000.0, 5000.0, 10000.0])
            ChoiceChip(
              label: Text(formatDistance(r)),
              selected: radius == r,
              onSelected: (_) => onRadius(r),
            ),
        ],
      ),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: onStart,
        icon: const Icon(Icons.alarm),
        label: Text(strings.start),
      ),
      TextButton(onPressed: onClear, child: Text(strings.clear)),
    ];
  }
}
