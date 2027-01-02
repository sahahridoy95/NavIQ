import 'package:flutter/material.dart';

import '../../core/build_info.dart';
import '../../core/fancy.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';

class MenuDrawer extends StatelessWidget {
  const MenuDrawer({
    super.key,
    required this.strings,
    required this.following,
    required this.onLayers,
    required this.onFollow,
    required this.onLanguage,
    required this.onSearch,
    required this.onOffline,
    required this.onEmergency,
    required this.onHelp,
    required this.onUpdate,
    required this.onAbout,
  });

  final Strings strings;
  final bool following;
  final ValueChanged<bool> onFollow, onLanguage;
  final VoidCallback onLayers,
      onSearch,
      onOffline,
      onEmergency,
      onHelp,
      onUpdate,
      onAbout;

  Widget _section(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );

  Widget _switch(
          IconData icon, String label, bool value, ValueChanged<bool> set) =>
      SwitchListTile(
        dense: true,
        secondary: IconBadge(icon),
        title: Text(label),
        value: value,
        onChanged: set,
      );

  @override
  Widget build(BuildContext context) {
    final s = strings;
    Widget item(IconData icon, String label, VoidCallback then,
            [List<Color> colors = const [teal, ocean]]) =>
        ListTile(
          dense: true,
          leading: IconBadge(icon, colors: colors),
          title: Text(label),
          onTap: () {
            Navigator.pop(context);
            then();
          },
        );
    return Drawer(
      width: 290,
      child: ListView(padding: EdgeInsets.zero, children: [
        DecoratedBox(
          decoration: const BoxDecoration(gradient: brandGradient),
          child: CustomPaint(
            painter: const HalftonePainter(Colors.white),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(children: [
                  const CircleAvatar(
                      backgroundColor: navy,
                      child: Icon(Icons.public, color: amber)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('NavIQ',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold)),
                        Text(s.slogan,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12)),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
        _section(context, s.mapSection),
        item(Icons.layers, s.layers, onLayers),
        _switch(Icons.navigation, s.live, following, onFollow),
        _section(context, s.toolsSection),
        item(Icons.search, s.search, onSearch),
        item(Icons.download_for_offline, s.offline, onOffline),
        item(Icons.sos, s.emergency, onEmergency,
            const [Color(0xFFE5484D), Color(0xFF8E1F2F)]),
        item(Icons.alarm, s.help, onHelp, const [amber, Color(0xFFD9641E)]),
        const Divider(),
        _switch(Icons.translate, 'English', !s.bn, (v) => onLanguage(!v)),
        item(Icons.system_update, s.checkUpdate, onUpdate),
        item(Icons.info_outline, s.about, onAbout),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(buildDate,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall),
        ),
      ]),
    );
  }
}
