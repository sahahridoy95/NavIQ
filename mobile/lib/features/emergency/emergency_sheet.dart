import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../alarm/alarm_bridge.dart';
import '../places/category_style.dart';
import 'sos_contacts.dart';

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

/// SOS to saved contacts, nearby help and helplines. Pops a place category.
class EmergencySheet extends StatefulWidget {
  const EmergencySheet(
      {super.key, required this.strings, required this.onSos});

  final Strings strings;

  /// Sends the SOS: by SMS to [numbers], or by the share sheet when empty.
  final Future<void> Function(List<String> numbers) onSos;

  @override
  State<EmergencySheet> createState() => _EmergencySheetState();
}

class _EmergencySheetState extends State<EmergencySheet>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..repeat();
  final _input = TextEditingController();
  List<String> _contacts = [];
  bool _busy = false;

  Strings get s => widget.strings;

  @override
  void initState() {
    super.initState();
    loadContacts().then((c) {
      if (mounted) setState(() => _contacts = c);
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _input.dispose();
    super.dispose();
  }

  void _add() {
    final number = cleanNumber(_input.text);
    if (number == null || _contacts.contains(number)) return;
    _input.clear();
    setState(() => _contacts = [..._contacts, number]);
    saveContacts(_contacts);
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onSos(_contacts);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            SizedBox(
              height: 140,
              child: Center(
                child: Stack(alignment: Alignment.center, children: [
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) => Container(
                      width: 92 + 46 * _pulse.value,
                      height: 92 + 46 * _pulse.value,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red
                              .withValues(alpha: 0.35 * (1 - _pulse.value))),
                    ),
                  ),
                  SizedBox(
                    width: 92,
                    height: 92,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.red.shade700,
                          foregroundColor: Colors.white,
                          shape: const CircleBorder(),
                          elevation: 8,
                          padding: EdgeInsets.zero),
                      onPressed: _send,
                      child: _busy
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Icon(Icons.sos, size: 44),
                    ),
                  ),
                ]),
              ),
            ),
            Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
              for (final number in _contacts)
                InputChip(
                  avatar: const Icon(Icons.person, size: 18),
                  label: Text(number),
                  onDeleted: () {
                    setState(() => _contacts =
                        _contacts.where((c) => c != number).toList());
                    saveContacts(_contacts);
                  },
                ),
            ]),
            TextField(
              controller: _input,
              keyboardType: TextInputType.phone,
              onSubmitted: (_) => _add(),
              decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.person_add),
                  hintText: s.sosContact,
                  suffixIcon: IconButton(
                      icon: const Icon(Icons.add), onPressed: _add)),
            ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (final key in const ['police', 'hospital', 'fire'])
                IconButton.filled(
                  tooltip: s.category(key),
                  style: IconButton.styleFrom(
                      backgroundColor: styleOf(key).$2,
                      foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(context, key),
                  icon: Icon(styleOf(key).$1),
                ),
            ]),
            for (final (number, bn, en) in emergencyNumbers)
              ListTile(
                leading: const Icon(Icons.call, color: Colors.red),
                title: Text(number,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(s.bn ? bn : en),
                onTap: () async {
                  try {
                    await dial(number);
                  } catch (_) {} // No dialer: the number stays on screen.
                },
              ),
          ],
        ),
      ),
    );
  }
}
