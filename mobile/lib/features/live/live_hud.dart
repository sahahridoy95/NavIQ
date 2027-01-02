import 'package:flutter/material.dart';

import '../../core/fancy.dart';
import '../../core/strings.dart';
import '../alarm/alarm_logic.dart';
import '../markers/vehicles.dart';
import '../route/route_service.dart';

class LiveHud extends StatelessWidget {
  const LiveHud(
      {super.key,
      required this.strings,
      required this.kind,
      required this.onKind,
      required this.speed,
      required this.travelled,
      required this.onSave,
      required this.onStop,
      this.left,
      this.eta});

  final Strings strings;
  final String kind;
  final ValueChanged<String> onKind;
  final double speed, travelled;
  final double? left, eta; // remaining route: metres, seconds
  final VoidCallback? onSave;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final remaining = left, time = eta;
    return Floating(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final MapEntry(:key, :value) in travelKinds.entries)
                IconButton(
                  tooltip: strings.bn ? value.$3 : value.$4,
                  isSelected: key == kind,
                  style: key == kind
                      ? IconButton.styleFrom(
                          backgroundColor: value.$2,
                          foregroundColor: Colors.white)
                      : null,
                  onPressed: () => onKind(key),
                  icon: key == 'rickshaw'
                      ? const Text('🛺', style: TextStyle(fontSize: 18))
                      : Icon(value.$1, size: 20),
                ),
            ]),
          ),
          Row(children: [
            IconBadge(travelKinds[kind]!.$1),
            const SizedBox(width: 10),
            Text('${(speed * 3.6).round()} ${strings.kmh}',
                style: text.titleMedium),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  remaining != null && time != null
                      ? '${formatDistance(remaining)} · '
                          '${formatDuration(time, strings.bn)}'
                      : formatDistance(travelled),
                  overflow: TextOverflow.ellipsis),
            ),
            IconButton(
                tooltip: strings.saveTrack,
                onPressed: onSave,
                icon: const Icon(Icons.save_alt)),
            IconButton(
                tooltip: strings.stop,
                onPressed: onStop,
                icon: const Icon(Icons.close)),
          ]),
        ]),
      ),
    );
  }
}
