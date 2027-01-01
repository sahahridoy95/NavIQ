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
