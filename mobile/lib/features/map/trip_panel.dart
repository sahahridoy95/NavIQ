import 'package:flutter/material.dart';

import '../../core/fancy.dart';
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
    required this.onStreet,
    required this.onTransit,
    required this.onShare,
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
  final VoidCallback onStreet, onTransit, onShare;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // With nothing picked only a small hint covers the map.
    if (!hasTarget && !tracking && !ringing) {
      return Floating(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.touch_app, size: 18, color: teal),
            const SizedBox(width: 6),
            Text(strings.hint, style: text.labelMedium),
          ]),
        ),
      );
    }
    return Floating(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
        Row(children: [
          const IconBadge(Icons.alarm_on, colors: [amber, Color(0xFFD9641E)]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.remaining, style: text.labelMedium),
                  Text(left == null ? '…' : formatDistance(left!),
                      style: text.headlineSmall),
                ]),
          ),
          FilledButton.tonal(onPressed: onStop, child: Text(strings.stop)),
        ]),
      ];
    }
    final r = route, w = weather;
    return [
      Row(children: [
        Expanded(
          child: r == null
              ? Text(strings.destination, style: text.titleMedium)
              : Text(
                  '${formatDuration(r.seconds, strings.bn)} · '
                  '${formatDistance(r.metres)}',
                  style: text.titleMedium),
        ),
        IconButton(
            tooltip: strings.clear,
            onPressed: onClear,
            icon: const Icon(Icons.close)),
      ]),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        for (final mode in routeModes)
          IconButton(
            tooltip: mode,
            onPressed: routing ? null : () => onRoute(mode),
            icon: Icon(switch (mode) {
              'car' => Icons.directions_car,
              'bike' => Icons.directions_bike,
              'air' => Icons.flight,
              _ => Icons.directions_walk,
            }),
          ),
        IconButton(
            tooltip: strings.transit,
            onPressed: onTransit,
            icon: const Icon(Icons.directions_transit)),
        IconButton(
            tooltip: strings.street,
            onPressed: onStreet,
            icon: const Icon(Icons.streetview)),
        IconButton(
            tooltip: strings.share,
            onPressed: onShare,
            icon: const Icon(Icons.share)),
      ]),
      if (routing) const LinearProgressIndicator(),
      if (r != null) ...[
        if (w != null)
          Text('${strings.weather(weatherKind(w.code))} · '
              '${w.celsius.round()}°C'),
        Text('© OpenStreetMap · openstreetmap.org/fixthemap · Open-Meteo',
            style: text.labelSmall),
      ],
      const SizedBox(height: 4),
      Text(strings.radius, style: text.labelMedium),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final r in const [500.0, 1000.0, 2000.0, 5000.0, 10000.0])
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(formatDistance(r)),
                selected: radius == r,
                onSelected: (_) => onRadius(r),
              ),
            ),
        ]),
      ),
      FilledButton.icon(
        onPressed: onStart,
        icon: const Icon(Icons.alarm, size: 18),
        label: Text(strings.start),
      ),
    ];
  }
}
