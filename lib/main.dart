import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share/share.dart';
import 'package:flutter_background/flutter_background.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(App());
}

class App extends StatefulWidget {
  @override
  _AppState createState() => _AppState();
}

class _AppState extends State<App> {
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
    _initNotifications();
    _requestPermissions();
    _startLocationUpdates(); // Start location updates automatically
  }

  Future<void> _requestPermissions() async {
    bool isGranted = await Permission.ignoreBatteryOptimizations.isGranted;

    if (!isGranted) {
      isGranted = await Permission.ignoreBatteryOptimizations.request().isGranted;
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
    _timer = Timer.periodic(Duration(seconds: 10), (timer) {
      getLocation();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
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
              markers: currentLocationMarker != null
                  ? {currentLocationMarker!}
                  : {},
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  Text(_locationMessage),
                  ElevatedButton(
                    onPressed: () {
                      _shareLocation();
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
