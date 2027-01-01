import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../alarm/alarm_bridge.dart';

/// Bangladesh helplines: number, Bangla name, English name.
const emergencyNumbers = [
  ('999', 'জাতীয় জরুরি সেবা (পুলিশ, ফায়ার, অ্যাম্বুলেন্স)',
      'National emergency (police, fire, ambulance)'),
  ('102', 'ফায়ার সার্ভিস', 'Fire service'),
  ('16263', 'স্বাস্থ্য বাতায়ন', 'Health helpline'),
  ('333', 'জাতীয় তথ্য সেবা', 'National information'),
  ('109', 'নারী ও শিশু নির্যাতন প্রতিরোধ', 'Violence against women and children'),
  ('1098', 'শিশু সহায়তা', 'Child helpline'),
];

class EmergencySheet extends StatelessWidget {
  const EmergencySheet({super.key, required this.strings});

  final Strings strings;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final (number, bn, en) in emergencyNumbers)
            ListTile(
              leading: const Icon(Icons.call, color: Colors.red),
              title: Text(number,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(strings.bn ? bn : en),
              onTap: () async {
                try {
                  await dial(number);
                } catch (_) {} // No dialer: the number stays on screen.
              },
            ),
        ],
      ),
    );
  }
}
