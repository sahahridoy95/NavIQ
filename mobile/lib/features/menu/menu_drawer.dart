import 'package:flutter/material.dart';

import '../../core/build_info.dart';
import '../../core/fancy.dart';
import '../../core/strings.dart';
import '../../core/theme.dart';

class MenuDrawer extends StatelessWidget {
  const MenuDrawer({
    super.key,
    required this.strings,
    required this.satellite,
    required this.tilted,
    required this.following,
    required this.onSatellite,
    required this.onTilt,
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
  final bool satellite, tilted, following;
  final ValueChanged<bool> onSatellite, onTilt, onFollow, onLanguage;
  final VoidCallback onSearch,
      onOffline,
      onEmergency,
      onHelp,
      onUpdate,
      onAbout;

  Widget _switch(
          IconData icon, String label, bool value, ValueChanged<bool> set) =>
      Card(
        elevation: 2,
        child: SwitchListTile(
          secondary: Icon(icon, color: teal),
          title: Text(label),
          value: value,
          onChanged: set,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = strings;
    VoidCallback close(VoidCallback then) => () {
          Navigator.pop(context);
          then();
        };
    return Drawer(
      child: ListView(padding: EdgeInsets.zero, children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [navy, teal]),
            borderRadius:
                BorderRadius.only(bottomRight: Radius.circular(48)),
          ),
          child: CustomPaint(
            painter: const HalftonePainter(amber),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.public, color: amber, size: 40),
                    const Text('NavIQ',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold)),
                    Text(s.slogan,
                        style: const TextStyle(color: Colors.white)),
                    const Text(buildDate,
                        style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            _switch(Icons.satellite_alt, s.satellite, satellite, onSatellite),
            _switch(Icons.view_in_ar, s.view3d, tilted, onTilt),
            _switch(Icons.navigation, s.live, following, onFollow),
            _switch(Icons.translate, 'English', !s.bn, (v) => onLanguage(!v)),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.25,
              children: [
                PressCard(
                    icon: Icons.search,
                    label: s.search,
                    colors: const [Color(0xFF0FB5A6), Color(0xFF0B6E99)],
                    onTap: close(onSearch)),
                PressCard(
                    icon: Icons.download_for_offline,
                    label: s.offline,
                    colors: const [Color(0xFF6A5AE0), Color(0xFF3B2F8F)],
                    onTap: close(onOffline)),
                PressCard(
                    icon: Icons.sos,
                    label: s.emergency,
                    colors: const [Color(0xFFE5484D), Color(0xFF8E1F2F)],
                    onTap: close(onEmergency)),
                PressCard(
                    icon: Icons.alarm,
                    label: s.help,
                    colors: const [Color(0xFFFFB020), Color(0xFFD9641E)],
                    onTap: close(onHelp)),
                PressCard(
                    icon: Icons.system_update,
                    label: s.checkUpdate,
                    colors: const [Color(0xFF2E9E5B), Color(0xFF11603A)],
                    onTap: close(onUpdate)),
                PressCard(
                    icon: Icons.info,
                    label: s.about,
                    colors: const [Color(0xFF47607A), Color(0xFF0B1B2B)],
                    onTap: close(onAbout)),
              ],
            ),
          ]),
        ),
      ]),
    );
  }
}
