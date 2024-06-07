import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

void main() => runApp(App());

class App extends StatefulWidget {
  @override
  _AppState createState() => _AppState();
}

class _AppState extends State<App> {
  String _locationMessage = "";
  LatLng? _currentPosition;
  GoogleMapController? _controller;
  StreamSubscription<Position>? positionStream;
  Marker? currentLocationMarker;

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    print('Checking if location services are enabled...');
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location services are disabled.')),
      );
      print('Location services are disabled.');
      return;
    }

    print('Checking location permissions...');
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      print('Location permission denied. Requesting permission...');
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location permissions are denied.')),
        );
        print('Location permissions are denied.');
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Location permissions are permanently denied.')),
      );
      print('Location permissions are permanently denied.');
      return;
    }

    print('Fetching current position...');
    Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
      _locationMessage = 'Current position: $_currentPosition';
      print('Current position: $_currentPosition');
      _updateMarkerAndCamera();
    });
  }

  void getLocation() async {
    print('Initializing location updates...');
    await _determinePosition();
    var locationOptions = const LocationSettings(
        accuracy: LocationAccuracy.high, distanceFilter: 10);

    positionStream =
        Geolocator.getPositionStream(locationSettings: locationOptions)
            .listen((Position position) {
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _locationMessage = position == null
            ? 'Unknown'
            : '${position.latitude}, ${position.longitude}';
        _updateMarkerAndCamera();
        print('Updated position: $_locationMessage');
      });
    });
    print('Location stream started');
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
        print('Camera moved to: $_currentPosition');
      }

      currentLocationMarker = Marker(
        markerId: const MarkerId('currentLocation'),
        position: _currentPosition!,
      );
      print('Marker updated to: $_currentPosition');
    }
  }

  @override
  void dispose() {
    positionStream?.cancel();
    super.dispose();
    print('Disposed and position stream cancelled.');
  }

  @override
  void initState() {
    super.initState();
    getLocation();
    print('Initialization complete');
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
                print('Google Map created');
                if (_currentPosition != null) {
                  _controller?.animateCamera(CameraUpdate.newCameraPosition(
                    CameraPosition(
                      target: _currentPosition!,
                      zoom: 14.0,
                    ),
                  ));
                  print('Initial camera position set to: $_currentPosition');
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
                      getLocation();
                      print("Find Location button tapped");
                    },
                    child: const Text("Find Location"),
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
