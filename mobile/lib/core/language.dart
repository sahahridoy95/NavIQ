import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'strings.dart';

Future<File> _file() async =>
    File('${(await getApplicationSupportDirectory()).path}/language');

/// Restores the last chosen language; Bangla when nothing is saved.
Future<void> loadLanguage() async {
  try {
    appStrings.value = Strings(await (await _file()).readAsString() != 'en');
  } catch (_) {}
}

Future<void> setLanguage(bool bn) async {
  appStrings.value = Strings(bn);
  try {
    await (await _file()).writeAsString(bn ? 'bn' : 'en');
  } catch (_) {} // Only the saved choice is lost.
}
