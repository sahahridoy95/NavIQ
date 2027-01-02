import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<File> _file() async =>
    File('${(await getApplicationSupportDirectory()).path}/sos_contacts.json');

/// Keeps digits and a leading plus; null when it cannot be a phone number.
String? cleanNumber(String input) {
  const bangla = '০১২৩৪৫৬৭৮৯';
  var t = input;
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(bangla[i], '$i');
  }
  t = t.replaceAll(RegExp(r'[^0-9+]'), '');
  return RegExp(r'^\+?[0-9]{3,15}$').hasMatch(t) ? t : null;
}

String sosMessage(bool bn,
    {double? lat, double? lon, bool old = false, String? live}) {
  final lines = [bn ? 'SOS! আমি বিপদে আছি, সাহায্য করুন।' : 'SOS! I need help.'];
  if (lat != null && lon != null) {
    final label = old
        ? (bn ? 'সর্বশেষ অবস্থান' : 'Last known location')
        : (bn ? 'আমার অবস্থান' : 'My location');
    lines.add(
        '$label: https://www.google.com/maps/search/?api=1&query=$lat,$lon');
  }
  if (live != null) lines.add('${bn ? 'লাইভ' : 'Live'}: $live');
  return lines.join('\n');
}

Future<List<String>> loadContacts() async {
  try {
    return (jsonDecode(await (await _file()).readAsString()) as List)
        .cast<String>();
  } catch (_) {
    return [];
  }
}

Future<void> saveContacts(List<String> numbers) async =>
    (await _file()).writeAsString(jsonEncode(numbers));
