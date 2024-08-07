// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();

//   const androidConfig = FlutterBackgroundAndroidConfig(
//     notificationTitle: "Background Task",
//     notificationText: "Running background task periodically",
//     notificationImportance: AndroidNotificationImportance.Default,
//   );

//   bool initialized = await FlutterBackground.initialize(androidConfig: androidConfig);
//   if (initialized) {
//     await FlutterBackground.enableBackgroundExecution();
//   }

//   runApp(MyApp());
//   startForegroundService();
//   initializeAlarmManager();
// }

// final WebSocketChannel channel = WebSocketChannel.connect(
//   Uri.parse('ws://192.168.29.52:8000/'), // Use the WebSocket server URL
// )..stream.asBroadcastStream();

// void initializeAlarmManager() async {
//   await AndroidAlarmManager.initialize();

//   const int alarmId = 0;
//   await AndroidAlarmManager.periodic(
//     const Duration(seconds: 3),
//     alarmId,
//     backgroundTask,
//     exact: true,
//     wakeup: true,
//   );
// }

// void backgroundTask() {
//   print("Executing background task every 3 seconds");
// }

// void startForegroundService() {
//   const platform = MethodChannel('com.example.userlive/foreground_service');
//   platform.invokeMethod('startForegroundService');
// }

// class MyApp extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       home: BackgroundTaskPage(),
//     );
//   }
// }
// class BackgroundTaskPage extends StatefulWidget {
//   @override
//   _BackgroundTaskPageState createState() => _BackgroundTaskPageState();
// }

// class _BackgroundTaskPageState extends State<BackgroundTaskPage> {
//   Timer? _timer;
//   Timer? _movingPointerTimer;
//   Position? _currentPosition;
//   GoogleMapController? _mapController;
//   String _locationMessage = "";
//   LatLng _movingPosition = LatLng(37.7749, -122.4194); // Initial position for the moving marker
//   Set<Marker> _markers = {}; // Set to hold markers

//   @override
//   void initState() {
//     super.initState();
//     startPeriodicTask();
//     _getCurrentLocation();
//     _startMovingPointer(); // Start moving pointer
//   }

//   @override
//   void dispose() {
//     _timer?.cancel();
//     _movingPointerTimer?.cancel(); // Cancel the moving pointer timer
//     channel.sink.close(); // Close WebSocket connection
//     super.dispose();
//   }

//   void startPeriodicTask() {
//     _timer = Timer.periodic(const Duration(seconds: 5), (timer) async {
//       if (_currentPosition != null) {
//         print(
//             "Background task executed at ${DateTime.now()} with location: Lat: ${_currentPosition!.latitude}, Lng: ${_currentPosition!.longitude}");
//       } else {
//         print(
//             "Background task executed at ${DateTime.now()} but location is not available");
//       }
//     });
//   }

//   Future<void> _getCurrentLocation() async {
//     bool serviceEnabled;
//     LocationPermission permission;

//     serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       print('Location services are disabled.');
//       return;
//     }

//     permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//       if (permission == LocationPermission.denied) {
//         print('Location permissions are denied');
//         return;
//       }
//     }

//     if (permission == LocationPermission.deniedForever) {
//       print(
//           'Location permissions are permanently denied, we cannot request permissions.');
//       return;
//     }

//     Position position = await Geolocator.getCurrentPosition();
//     setState(() {
//       _currentPosition = position;
//       _locationMessage =
//           "Lat: ${position.latitude}, Lng: ${position.longitude}";
//       // Update the initial moving position
//       _movingPosition = LatLng(position.latitude, position.longitude);
//       _markers.add(Marker(
//         markerId: MarkerId('current_location'),
//         position: _movingPosition,
//         infoWindow: InfoWindow(title: 'Current Location'),
//       ));
//     });

//     if (_mapController != null) {
//       _mapController!.animateCamera(CameraUpdate.newLatLng(
//           LatLng(position.latitude, position.longitude)));
//     }
//   }

//   void _onMapCreated(GoogleMapController controller) {
//     _mapController = controller;
//     setState(() {
//       // Add the initial marker when the map is created
//       _markers.add(Marker(
//         markerId: MarkerId('moving_marker'),
//         position: _movingPosition,
//         infoWindow: InfoWindow(title: 'Moving Pointer'),
//       ));
//     });
//   }

//   void _startMovingPointer() {
//     _movingPointerTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
//       setState(() {
//         // Update the moving position (for example, moving it in a circular path)
//         _movingPosition = LatLng(
//           _movingPosition.latitude + 0.0001, // Change latitude slightly
//           _movingPosition.longitude + 0.0001, // Change longitude slightly
//         );

//         // Update the marker position
//         _markers.removeWhere((marker) => marker.markerId.value == 'moving_marker'); // Remove the old marker
//         _markers.add(Marker(
//           markerId: MarkerId('moving_marker'),
//           position: _movingPosition,
//           infoWindow: InfoWindow(title: 'Moving Pointer'),
//         ));
//       });
//     });
//   }

//   void _shareLocation() {
//     if (_currentPosition != null) {
//       String text = 'Check out my current location: Lat: ${_currentPosition!.latitude}, Lng: ${_currentPosition!.longitude}';
//       Share.share(text);
//       _sendLocationToServer(); // Send location to WebSocket
//     } else {
//       print('Current position is not available for sharing.');
//     }
//   }

//   void _sendLocationToServer() {
//     if (_currentPosition != null) {
//       final locationMessage =
//           'Lat: ${_currentPosition!.latitude}, Lng: ${_currentPosition!.longitude}';
//       channel.sink.add(locationMessage);
//     }
//   }
   
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Real-Time Location'),
//       ),
//       body: _currentPosition == null
//           ? const Center(child: CircularProgressIndicator())
//           : Stack(
//               children: [
//                 GoogleMap(
//                   onMapCreated: _onMapCreated,
//                   initialCameraPosition: CameraPosition(
//                     target: LatLng(_currentPosition!.latitude,
//                         _currentPosition!.longitude),
//                     zoom: 14.0,
//                   ),
//                   myLocationEnabled: true,
//                   myLocationButtonEnabled: true,
//                   markers: _markers, // Pass the set of markers to the map
//                 ),
//                 Positioned(
//                   bottom: 20,
//                   right: 20,
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.end,
//                     children: <Widget>[
//                       Text(_locationMessage),
//                       ElevatedButton(
//                         onPressed: _shareLocation,
//                         child: const Text("Share Location"),
//                       ),
//                       // Display WebSocket messages
//                       StreamBuilder(
//                         stream: channel.stream,
//                         builder: (context, snapshot) {
//                           if (snapshot.connectionState ==
//                               ConnectionState.waiting) {
//                             return CircularProgressIndicator();
//                           }
//                           return Text(
//                               snapshot.hasData ? '${snapshot.data}' : '');
//                         },
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//     );
//   }
// }