import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/build_info.dart';
import '../../core/http.dart';

class Update {
  const Update(this.build, this.version, this.url, this.sha256);
  final int build;
  final String version, url, sha256;
}

/// Reads version.json; null when it is not newer than [current].
Update? parseUpdate(String body, int current, {required bool arm64}) {
  final j = jsonDecode(body) as Map<String, dynamic>;
  final build = j['build'] as int;
  if (build <= current) return null;
  final abi = arm64 ? 'arm64' : 'arm32';
  return Update(
      build, '${j['version']}', '${j[abi]}', '${j['${abi}_sha256']}');
}

Future<Update?> checkUpdate() async {
  if (buildNumber == 0) return null; // Local development build.
  final body = await httpText(
      Uri.parse('$repoUrl/releases/latest/download/version.json'));
  return parseUpdate(body, buildNumber,
      arm64: Abi.current() == Abi.androidArm64);
}

/// Downloads the APK, reporting 0..1 (or null when the size is unknown).
Future<File> downloadUpdate(
    Update update, void Function(double?) onProgress) async {
  final dir = Directory(
      '${(await getApplicationCacheDirectory()).path}/updates');
  await dir.create(recursive: true);
  final file = File('${dir.path}/naviq.apk');
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20);
  IOSink? sink;
  try {
    final request = await client.getUrl(Uri.parse(update.url));
    final response = await request.close();
    if (response.statusCode != 200) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    final total = response.contentLength;
    var done = 0;
    sink = file.openWrite();
    await for (final chunk
        in response.timeout(const Duration(seconds: 30))) {
      sink.add(chunk);
      done += chunk.length;
      onProgress(total > 0 ? done / total : null);
    }
    await sink.flush();
    return file;
  } finally {
    await sink?.close();
    client.close(force: true);
  }
}
