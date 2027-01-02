import 'package:flutter/services.dart';

/// Native sound, vibration and full-screen notification (MainActivity.kt).
const _channel = MethodChannel('naviq/alarm');

Future<void> ring(String title) =>
    _channel.invokeMethod('ring', {'title': title});
Future<void> stopRing() => _channel.invokeMethod('stop');
Future<void> askNotifications() => _channel.invokeMethod('askNotifications');
Future<void> moveToBack() => _channel.invokeMethod('moveToBack');
Future<void> dial(String number) =>
    _channel.invokeMethod('dial', {'number': number});

/// Returns 'ok', 'permission' (settings opened) or 'corrupt'.
Future<String> installApk(String path, String sha256) async =>
    await _channel.invokeMethod<String>(
        'install', {'path': path, 'sha256': sha256}) ??
    'corrupt';

Future<bool> saveToDownloads(String name, String content) async =>
    await _channel.invokeMethod<bool>(
        'saveDownload', {'name': name, 'content': content}) ??
    false;

Future<void> openUrl(String url) =>
    _channel.invokeMethod('openUrl', {'url': url});
/// Opens the SMS app with the message ready; the user presses send.
Future<void> composeSms(List<String> numbers, String body) =>
    _channel.invokeMethod('sms', {'to': numbers.join(';'), 'body': body});
Future<void> shareText(String text) =>
    _channel.invokeMethod('share', {'text': text});
