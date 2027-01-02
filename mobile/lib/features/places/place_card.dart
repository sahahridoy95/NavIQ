import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../alarm/alarm_bridge.dart';
import '../alarm/alarm_logic.dart';
import 'category_style.dart';
import 'places.dart';

String streetViewUrl(double lat, double lon) =>
    'https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=$lat,$lon';

String googleSatelliteUrl(double lat, double lon) =>
    'https://www.google.com/maps/@?api=1&map_action=map&center=$lat,$lon'
    '&zoom=18&basemap=satellite';

String mapLink(double lat, double lon) =>
    'https://www.google.com/maps/search/?api=1&query=$lat,$lon';

/// Opened by tapping a marker. Pops 'go' when directions are wanted.
class PlaceCard extends StatelessWidget {
  const PlaceCard(
      {super.key, required this.strings, required this.place, this.metres});

  final Strings strings;
  final Place place;
  final double? metres;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = styleOf(place.kind);
    final label = place.label(strings.bn);
    final m = metres;
    Widget action(IconData i, String tip, VoidCallback onTap) =>
        IconButton.filledTonal(tooltip: tip, onPressed: onTap, icon: Icon(i));
    Future<void> open(String url) => openUrl(url).catchError((_) {});
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
                backgroundColor: color, child: Icon(icon, color: Colors.white)),
            title: Text(
                label.isEmpty ? strings.category(place.kind) : label,
                maxLines: 3,
                overflow: TextOverflow.ellipsis),
            subtitle: m == null ? null : Text(formatDistance(m)),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            action(Icons.directions, strings.route,
                () => Navigator.pop(context, 'go')),
            if (place.phone.isNotEmpty)
              action(Icons.call, place.phone,
                  () => dial(place.phone).catchError((_) {})),
            action(Icons.threed_rotation, strings.view3d,
                () => Navigator.pop(context, 'orbit')),
            action(Icons.streetview, strings.street,
                () => open(streetViewUrl(place.lat, place.lon))),
            action(Icons.satellite_alt, strings.satellite,
                () => open(googleSatelliteUrl(place.lat, place.lon))),
            action(Icons.share, strings.share,
                () => shareText('$label\n${mapLink(place.lat, place.lon)}')),
          ]),
        ]),
      ),
    );
  }
}
