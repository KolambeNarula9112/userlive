import 'package:flutter/services.dart';

class ForegroundService {
  static const MethodChannel _channel =
      const MethodChannel('com.example.userlive/foreground_service');

  static Future<void> startForegroundService() async {
    try {
      await _channel.invokeMethod('startForegroundService');
    } on PlatformException catch (e) {
      print("Failed to start foreground service: '${e.message}'.");
      throw e; // Rethrow the exception if needed
    }
  }
}