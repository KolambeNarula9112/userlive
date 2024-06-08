import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share/share.dart';
import 'package:flutter_background/flutter_background.dart';
import 'package:workmanager/workmanager.dart';


void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) {
    debugPrint('Task being executed: $taskName');
    return Future.value(true);
  });
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Workmanager().initialize(callbackDispatcher);
  runApp(App());
}

class App extends StatefulWidget {
  @override
  _AppState createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  String _locationMessage = "";
  LatLng? _currentPosition;
  GoogleMapController? _controller;
  Marker? currentLocationMarker;
  Timer? _timer;
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // Add observer
    _initNotifications();
    _requestPermissions();
    _startLocationUpdates(); // Start location updates automatically
  }

  void didChangeAppLifecycleState(AppLifecycleState state) {
  super.didChangeAppLifecycleState(state);
  switch (state) {
    case AppLifecycleState.resumed:
      // App is in foreground
      print('AppLifecycleState.resumed');
      _startLocationUpdates();
      break;
    case AppLifecycleState.inactive:
      // App is inactive (not receiving user input, not paused)
      print('AppLifecycleState.inactive');
      _startLocationUpdates();
      break;
    case AppLifecycleState.paused:
      // App is in background
      print('AppLifecycleState.paused');
      _stopLocationUpdates();
      _startLocationUpdates();
      _determinePosition(); // Log the location when paused
      break;
    case AppLifecycleState.detached:
      // App is detached (still running in background but detached from any view)
      print('AppLifecycleState.detached');
      _startLocationUpdates();
      break;
    case AppLifecycleState.hidden:
      // App is hidden (on platforms that support it, otherwise it's the same as paused)
      print('AppLifecycleState.hidden');
      _startLocationUpdates();
      _determinePosition(); // Log the location when hidden
      break;
  }
}

  Future<void> _requestPermissions() async {
    bool isGranted = await Permission.ignoreBatteryOptimizations.isGranted;

    if (!isGranted) {
      isGranted =
          await Permission.ignoreBatteryOptimizations.request().isGranted;
    }

    if (!isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Battery optimization permissions are denied.')),
      );
      return;
    }

    bool hasPermissions = await FlutterBackground.hasPermissions;
    if (!hasPermissions) {
      bool success = await FlutterBackground.initialize();
      if (!success) return;
    }

    await FlutterBackground.enableBackgroundExecution();
  }

  Future<void> _initNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location services are disabled.')),
      );
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location permissions are denied.')),
        );
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location permissions are permanently denied.')),
      );
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
      _locationMessage = 'Current position: $_currentPosition';
      print(_locationMessage); // Log the location message
      _updateMarkerAndCamera();
    });
  }

  void getLocation() async {
    await _determinePosition();
    var locationOptions = const LocationSettings(
        accuracy: LocationAccuracy.high, distanceFilter: 10);

    Geolocator.getPositionStream(locationSettings: locationOptions)
        .listen((Position position) {
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _locationMessage = '${position.latitude}, ${position.longitude}';
        print(_locationMessage); // Log the location message
        _updateMarkerAndCamera();
        _showNotification(_locationMessage);
      });
    });
  }

  void _updateMarkerAndCamera() {
    if (_currentPosition != null) {
      if (_controller != null) {
        _controller?.animateCamera(CameraUpdate.newCameraPosition(
          CameraPosition(
            target: _currentPosition!,
            zoom: 14.0,
          ),
        ));
      }

      currentLocationMarker = Marker(
        markerId: const MarkerId('currentLocation'),
        position: _currentPosition!,
      );
    }
  }

  void _shareLocation() {
    String text = 'Check out my current location: $_currentPosition';
    Share.share(text);
  }

  Future<void> _showNotification(String message) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'location_channel_id',
      'Location Updates',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: false,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
    await flutterLocalNotificationsPlugin.show(
      0,
      'Location Update',
      message,
      platformChannelSpecifics,
      payload: 'item x',
    );
  }

  void _startLocationUpdates() {
    getLocation();
    // _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
    //   getLocation();
    // });
  }

  void _stopLocationUpdates() {
    _timer?.cancel();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text("Location Services")),
        body: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _currentPosition ?? const LatLng(0, 0),
                zoom: 14.0,
              ),
              onMapCreated: (GoogleMapController controller) {
                _controller = controller;
                if (_currentPosition != null) {
                  _controller?.animateCamera(CameraUpdate.newCameraPosition(
                    CameraPosition(
                      target: _currentPosition!,
                      zoom: 14.0,
                    ),
                  ));
                }
              },
              markers:
                  currentLocationMarker != null ? {currentLocationMarker!} : {},
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Text(_locationMessage),
                  ElevatedButton(
                    onPressed: () {
                      debugPrint('!@#!@#!@# 1');
                      Workmanager().registerOneOffTask('taskOne', 'BackUp');
                      debugPrint('!@#!@#!@# 2');
                      
                      // _shareLocation();
                    },
                    child: const Text("Share Location"),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
