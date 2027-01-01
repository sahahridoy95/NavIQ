import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme.dart';
import '../alarm/alarm_logic.dart';

class TripPanel extends StatelessWidget {
  const TripPanel({
    super.key,
    required this.strings,
    required this.hasTarget,
    required this.tracking,
    required this.ringing,
    required this.radius,
    required this.left,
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
    return [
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
