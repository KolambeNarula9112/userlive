import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background/flutter_background.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:userlive/realtime.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'dart:async';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const androidConfig = FlutterBackgroundAndroidConfig(
    notificationTitle: "Background Task",
    notificationText: "Running background task periodically",
    notificationImportance: AndroidNotificationImportance.Default,
  );

  bool initialized = await FlutterBackground.initialize(androidConfig: androidConfig);
  if (initialized) {
    await FlutterBackground.enableBackgroundExecution();
  }

  runApp(MyApp());
  startForegroundService();
  initializeAlarmManager();
}

final WebSocketChannel channel = WebSocketChannel.connect(
  Uri.parse('wss://echo.websocket.org'), // Use the WebSocket server URL
)..stream.asBroadcastStream();

void initializeAlarmManager() async {
  await AndroidAlarmManager.initialize();

  const int alarmId = 0;
  await AndroidAlarmManager.periodic(
    const Duration(seconds: 3),
    alarmId,
    backgroundTask,
    exact: true,
    wakeup: true,
  );
}

void backgroundTask() {
  print("Executing background task every 3 seconds");
}

void startForegroundService() {
  const platform = MethodChannel('com.example.userlive/foreground_service');
  platform.invokeMethod('startForegroundService');
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: BackgroundTaskPage(),
    );
  }
}