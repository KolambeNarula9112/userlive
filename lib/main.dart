import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_background/flutter_background.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:userlive/realtime.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;
class CoOrds {
  final double lat;
  final double lon;

  CoOrds(this.lat, this.lon);

  @override
  String toString() {
    // TODO: implement toString
    return "Lat: $lat | Lon : $lon";
  }
}

// Singleton class for WebSocket service
class WebSocketService {
  static final WebSocketService _instance = WebSocketService._internal();
  late final io.Socket _socket;
  static CoOrds currentCoOrds = CoOrds(0, 0);

  factory WebSocketService() {
    return _instance;
  }

  WebSocketService._internal() {
    initializeSocket(); // Initialize the socket when the instance is created
  }

  StreamController<String> coords = StreamController<String>.broadcast();

  void initializeSocket() {
    _socket = io.io('ws://192.168.29.52:8000', io.OptionBuilder().setTransports(["websocket"]).build());
    
    _socket.onConnect((data) {
      print('CONNECTED');
    });

    _socket.on('realtime-location-event-name', (data) {
      currentCoOrds = CoOrds(data['lat'], data['lon']); // Assuming data is a map with lat and lon
      print('Updated coordinates: Lat: ${currentCoOrds.lat}, Lon: ${currentCoOrds.lon}');
      coords.sink.add(currentCoOrds.toString());
    });

    _socket.onDisconnect((_) {
      print('Disconnected');
    });
    
  }

  io.Socket get socket => _socket; // Getter for the socket

  void dispose() {
    _socket.dispose();
    print('WebSocket connection closed');
  }
}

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

  // Initialize WebSocketService singleton
  WebSocketService(); // This initializes the singleton and connects to the WebSocket server

  runApp(MyApp());
  startForegroundService();
  initializeAlarmManager();
}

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