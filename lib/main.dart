import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:share/share.dart';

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
      _updateMarkerAndCamera();
    });
  }

  void getLocation() async {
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

  @override
  void dispose() {
    positionStream?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    getLocation();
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
                      getLocation();
                    },
                    child: const Text("Find Location"),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      if (_currentPosition != null) {
                        _shareLocation();
                      } else {
                        print('Location not available.');
                      }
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
