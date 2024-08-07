import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:share/share.dart';
import 'package:userlive/main.dart';

class BackgroundTaskPage extends StatefulWidget {
  @override
  _BackgroundTaskPageState createState() => _BackgroundTaskPageState();
}

class _BackgroundTaskPageState extends State<BackgroundTaskPage> {
  Timer? _timer;
  Position? _currentPosition;
  GoogleMapController? _mapController;
  static const LatLng _center = LatLng(37.7749, -122.4194);
  String _locationMessage = "";

  @override
  void initState() {
    super.initState();
    startPeriodicTask();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _timer?.cancel();
    channel.sink.close(); // Close WebSocket connection
    super.dispose();
  }

  void startPeriodicTask() {
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (_currentPosition != null) {
        print(
            "Background task executed at ${DateTime.now()} with location: Lat: ${_currentPosition!.latitude}, Lng: ${_currentPosition!.longitude}");
      } else {
        print(
            "Background task executed at ${DateTime.now()} but location is not available");
      }
    });
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      print('Location services are disabled.');
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        print('Location permissions are denied');
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      print(
          'Location permissions are permanently denied, we cannot request permissions.');
      return;
    }

    Position position = await Geolocator.getCurrentPosition();
    setState(() {
      _currentPosition = position;
      _locationMessage =
          "Lat: ${position.latitude}, Lng: ${position.longitude}";
    });

    if (_mapController != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLng(
          LatLng(position.latitude, position.longitude)));
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  void _shareLocation() {
    String text = 'Check out my current location: $_currentPosition';
    Share.share(text);
  }

  void _sendLocationToServer() {
    if (_currentPosition != null) {
      final locationMessage =
          'Lat: ${_currentPosition!.latitude}, Lng: ${_currentPosition!.longitude}';
      channel.sink.add(locationMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Real-Time Location'),
      ),
      body: _currentPosition == null
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                GoogleMap(
                  onMapCreated: _onMapCreated,
                  initialCameraPosition: CameraPosition(
                    target: LatLng(_currentPosition!.latitude,
                        _currentPosition!.longitude),
                    zoom: 14.0,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                ),
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      Text(_locationMessage),
                      ElevatedButton(
                        onPressed: _shareLocation,
                        child: const Text("Share Location"),
                      ),
                      // Display WebSocket messages
                      StreamBuilder(
                        stream: channel.stream,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return CircularProgressIndicator();
                          }
                          return Text(
                              snapshot.hasData ? '${snapshot.data}' : '');
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
